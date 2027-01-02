class_name FinestraGuardaroba
extends Finestra
## Il Guardaroba (note/guardaroba.md): l'aspetto separato dai numeri. A sinistra la figura, che si veste subito di quello che si tocca, anche se non ce l'hai ancora; a destra i pezzi
## dell'armatura uno per uno, l'arma, le tinte, l'aura coi bagliori e i completi salvati. Niente cambia nel mondo finché non si preme «Indossa».
## Lo stato arriva dal server (`gua`, `gua_nuovo`); che cosa si può scegliere e come si trova sta in `GUARDAROBA` (shared/guardaroba.js).

const SCHEDE := ["Armatura", "Arma", "Tinte", "Aura e bagliori", "Completi"]
const LATO := 58.0
const DI_SPALLE := ["d", "m"]                    # questi si guardano da dietro
const NIENTE := "-"

var gioco
var fin
var ap := {}                                     # quello che si porta
var prova := {}                                  # quello che la figura ha addosso adesso, qui
var compl: Array = []
var ho := {}                                     # le chiavi che si hanno
var nuove := {}                                  # quelle appena trovate, finché non si guardano
var scheda := 0
var _posto := "e"
var _materia := "dr"
var _detta := ""                                 # la chiave dell'ultima cosa toccata
var _figura: FiguraViva
var _schede: HBoxContainer
var _dentro: VBoxContainer
var _voce: VBoxContainer
var _stato: Label
var _indossa: Button
var _com_era: Button
var _togli: Button
var _ritratti: Ritratti
var _firma_figura := ""
var _gira: Tween


func _init() -> void:
	super("guardaroba", "Guardaroba", "veste", 906)
	posto = Vector2(0.5, 0.36)


func costruisci() -> void:
	var tutto := Stile.riga(18)
	corpo.add_child(tutto)
	_figura = FiguraViva.new(Vector2(306, 520))
	_figura.tooltip_text = "Trascina per girare la figura, la rotella avvicina"
	tutto.add_child(_figura)
	var dx := Stile.colonna(10)
	dx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dx.custom_minimum_size.x = 578
	tutto.add_child(dx)
	_schede = Stile.segmenti(SCHEDE, 0, vai_a)
	dx.add_child(_schede)
	_dentro = Stile.colonna(8)
	_dentro.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_dentro.custom_minimum_size.y = 420                 # le schede sono alte uguali: cambiandola la finestra non salta
	dx.add_child(_dentro)
	var r := PanelContainer.new()
	r.theme_type_variation = "Riquadro"
	r.custom_minimum_size.y = 84
	dx.add_child(r)
	_voce = Stile.colonna(4)
	_voce.alignment = BoxContainer.ALIGNMENT_CENTER
	r.add_child(_voce)
	_stato = Stile.testo("", 16, Stile.TESTO_2)
	_stato.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stato.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	piede.add_child(_stato)
	_togli = Stile.pulsante("Com'è davvero", "", func() -> void: _metti_tutto({}))
	_togli.tooltip_text = "Quello che hai addosso, senza niente di scelto"
	piede.add_child(_togli)
	_com_era = Stile.pulsante("Annulla", "", func() -> void: _metti_tutto(ap), "ui_indietro")
	piede.add_child(_com_era)
	_indossa = Stile.pulsante("Indossa", "Grande", func() -> void: Rete.manda({"t": "gua", "a": "metti", "ap": prova}))
	piede.add_child(_indossa)
	_ritratti = Ritratti.new()
	add_child(_ritratti)
	Rete.su("gua", _su_gua)
	Rete.su("gua_nuovo", _su_nuovo)
	aperta.connect(func() -> void:
		prova = ap.duplicate(true)
		_firma_figura = ""
		vai_a(scheda))


# ------------------------------------------------------------------ dal server
func _su_gua(m: Dictionary) -> void:
	var prima := ap
	ap = m.get("ap", {}) if m.get("ap") is Dictionary else {}
	compl = m.get("compl", []) if m.get("compl") is Array else []
	ho.clear()
	for k in m.get("ho", []):
		ho[String(k)] = true
	if prova == prima or prova.is_empty():
		prova = ap.duplicate(true)
	if gioco.me != null:
		gioco.me.cambia_guardaroba(ap if not ap.is_empty() else null, ap.get("t", {}).get("dr"))
		DragoFedele.cura(gioco.me)
		fin.aggiorna()
	if visible:
		_mostra()
	elif m.has("apri"):
		apri()


func _su_nuovo(m: Dictionary) -> void:
	var nomi: Array[String] = []
	for k in m.get("k", []):
		nuove[String(k)] = true
		nomi.append(String(voce(String(k)).get("nome", "")))
	if nomi.is_empty():
		return
	var altre := nomi.size() - 4
	gioco.hud.riga_chat("Nuovo nel Guardaroba: %s%s." % [", ".join(nomi.slice(0, 4)), " e altre %d cose" % altre if altre > 1 else (" e un'altra cosa" if altre == 1 else "")], Stile.GIADA_CHIARA)
	fin.aggiorna()
	if visible:
		_mostra()


# ------------------------------------------------------------------ che cosa si ha
static func voce(k: String) -> Dictionary:
	return Guardaroba.dati().get("voci", {}).get(k, {})


func ha(k: String) -> bool:
	return k == "" or ho.has(k) or bool(voce(k).get("libera", false))


## La chiave che serve per una scelta (gli stivali si trovano anche coi calzari: vale l'una o l'altra).
func _chiave(dove: String, che: String, v: String) -> String:
	if v == "" or v == NIENTE:
		return ""
	if Dati.ITEMS.has(v):
		return "u:" + v
	match dove:
		"z":
			if che == "i" and not ha("c:" + v) and ho.has("s:" + v):
				return "s:" + v
			return ("e:" if che == "e" else "c:") + v
		"a": return "a:" + v
		"t": return "t:" + v
		"au": return "n:" + v
		"ba", "bc": return "g:" + v
		"co":
			for g in range(1, 5):
				if ho.has("e:%s%d" % [v, g]):
					return "e:%s%d" % [v, g]
			return "e:%s1" % v
	return ""


## Le chiavi di quello che si sta provando e non si ha.
func _mancano() -> Array[String]:
	var fuori: Array[String] = []
	for dove: String in ["z", "a", "t"]:
		for che: String in prova.get(dove, {}):
			var k := _chiave(dove, che, String(prova[dove][che]))
			if not ha(k) and not k in fuori:
				fuori.append(k)
	for dove: String in ["au", "ba", "bc", "co"]:
		var k := _chiave(dove, "", String(prova.get(dove, "")))
		if not ha(k) and not k in fuori:
			fuori.append(k)
	return fuori


# ------------------------------------------------------------------ scegliere
func _valore(dove: String, che := "") -> String:
	return String(prova.get(dove, "")) if che == "" else String(prova.get(dove, {}).get(che, ""))


## Mette una cosa sulla figura; `v` vuoto = com'è davvero.
func scegli(dove: String, che: String, v: String) -> void:
	if che == "":
		if v == "":
			prova.erase(dove)
		else:
			prova[dove] = v
	else:
		var q: Dictionary = prova.get(dove, {}).duplicate()
		if v == "":
			q.erase(che)
		else:
			q[che] = v
		if q.is_empty():
			prova.erase(dove)
		else:
			prova[dove] = q
	_detta = _chiave(dove, che, v)
	nuove.erase(_detta)
	_mostra()


func _metti_tutto(a: Dictionary) -> void:
	prova = a.duplicate(true)
	_detta = ""
	_mostra()


## Dalla testa ai piedi lo stesso completo.
func _tutto_cosi(v: String) -> void:
	var z := {}
	for l: String in Guardaroba.dati().pezzi:
		z[l] = v
	if v.right(1) == "0":
		z["e"] = NIENTE
	prova["z"] = z
	_detta = "c:" + v
	_mostra()


func vai_a(i: int) -> void:
	scheda = i
	for q in _schede.get_child_count():
		(_schede.get_child(q) as Button).set_pressed_no_signal(q == i)
	_detta = ""
	if i == 0:
		_guarda_posto()
	else:
		_volta(_figura.giro_base, 1.0)
	_mostra()


## La figura si gira verso quello che si sta scegliendo.
func _volta(giro: float, vicino: float) -> void:
	if _gira != null:
		_gira.kill()
	var da := _figura.giro
	var di := wrapf(giro - da, -PI, PI)
	var v0 := _figura.vicino
	_gira = create_tween().set_trans(Tween.TRANS_SINE)
	_gira.tween_method(func(t: float) -> void:
		_figura.giro = wrapf(da + di * t, -PI, PI)
		_figura.vicino = lerpf(v0, vicino, t)
		_figura._guarda(), 0.0, 1.0, 0.45)


func _guarda_posto() -> void:
	_volta(PI - 0.5 if _posto in DI_SPALLE else _figura.giro_base, 1.75 if _posto == "e" else 1.0)


# ------------------------------------------------------------------ la figura
## Le informazioni di chi gioca, vestito come `gr`.
func _info(gr: Dictionary) -> Dictionary:
	var info: Dictionary = (gioco.me.info as Dictionary).duplicate(true)
	for k in ["au", "id", "x", "z", "r", "mt", "ml", "tn", "gr"]:
		info.erase(k)
	var eq: Dictionary = gioco.inv.get("eq", {})
	for c in [["weapon", "w"], ["body", "b"], ["head", "h"], ["feet", "f"]]:
		var s = eq.get(c[0])
		info[c[1]] = s.id if s is Dictionary else null
		if c[1] in ["w", "b", "h"]:
			info[c[1] + "u"] = int(s.get("up", 0)) if s is Dictionary else 0
			info[c[1] + "r"] = int(s.get("r", 0)) if s is Dictionary else 0
	if not gr.is_empty():
		info["gr"] = gr
	return info


## L'effetto che tiene accesa l'aura della propria classe.
func _mia_aura() -> String:
	for sid in Dati.SKILLS:
		var sk: Dictionary = Dati.SKILLS[sid]
		if sk.get("aura", false) and String(sk.get("cls", "")) == String(gioco.classe):
			return String(sk.get("buff", sid))
	return ""


func _rifai_figura() -> void:
	var info := _info(prova.duplicate(true))
	if scheda == 3:                              # qui si scelgono le luci: le si vede come su un pezzo già potenziato, e con l'aura accesa
		for c in ["wu", "bu", "hu"]:
			info[c] = maxi(int(info.get(c, 0)), 12)
		info["au"] = _mia_aura()
	var firma := JSON.stringify(info)
	if firma == _firma_figura:
		return
	_firma_figura = firma
	_figura.colore = Stile.regno(gioco.regno)
	_figura.metti(Entita.figura_giocatore(info, false), 3.9 if scheda == 3 else 3.35, 1.5 if scheda == 3 else 1.40, 2.02)


# ------------------------------------------------------------------ quello che si vede
func aggiorna() -> void:
	if visible and gioco != null and gioco.me != null:
		_mostra()


func _mostra() -> void:
	if not visible or gioco.me == null:
		return
	_rifai_figura()
	Finestre.svuota(_dentro)
	match scheda:
		0: _armatura()
		1: _arma()
		2: _tinte()
		3: _luci()
		4: _completi()
	_di_voce()
	var manca := _mancano()
	var uguale := prova == ap
	_indossa.disabled = uguale or not manca.is_empty()
	_com_era.visible = not uguale
	_togli.visible = not prova.is_empty()
	if not manca.is_empty():
		_stato.text = "Stai provando una cosa che non hai ancora" if manca.size() == 1 else "Stai provando %d cose che non hai ancora" % manca.size()
	else:
		_stato.text = "" if uguale else "Gli altri ti vedranno così quando premi Indossa"
	_sistema.call_deferred()


## Che cos'è l'ultima cosa toccata e, se non la si ha, come si trova.
func _di_voce() -> void:
	Finestre.svuota(_voce)
	var manca := _mancano()
	var k := _detta if _detta != "" else (manca[0] if not manca.is_empty() else "")
	if k == "":
		_voce.add_child(Stile.testo(["Ogni pezzo si sceglie da solo, da qualunque completo tu abbia trovato. L'occhio lo nasconde. I numeri restano quelli di ciò che indossi.",
				"Il tuo tipo d'arma, con l'aspetto che preferisci. I numeri restano i suoi.",
				"Ogni materia ha il suo colore, e vale per tutti i pezzi che porti. Le tinte rare si trovano o si comprano dai Conciatori.",
				"L'aura si vede mentre la tecnica è accesa. I bagliori si accendono dal +7: qui li vedi come a +12.",
				"Sei posti per tenere da parte un aspetto intero: pezzi, tinte, arma, aura."][scheda], 16, Stile.TESTO_2))
		return
	var v := voce(k)
	_voce.add_child(Stile.una_riga(String(v.get("nome", "")), 19, Stile.ORO_CHIARO))
	if ha(k):
		_voce.add_child(Stile.una_riga("È nel tuo guardaroba", 16, Stile.TESTO_3))
		return
	var r := Stile.riga(10)
	_voce.add_child(r)
	var come := Stile.testo(String(v.get("come", "")) + ("" if int(v.get("prezzo", 0)) == 0 else ", o te lo fai fare"), 16, Stile.TESTO_2)
	come.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	come.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(come)
	var costa := int(v.get("prezzo", 0))
	if costa > 0:
		var t := Pezzi.Tael.new(0, 17)
		t.metti(costa, int(gioco.io.get("tael", 0)) >= costa)
		r.add_child(t)
		var b := Stile.pulsante("Compra", "", func() -> void: Rete.manda({"t": "gua", "a": "sblocca", "k": k}))
		b.disabled = int(gioco.io.get("tael", 0)) < costa
		r.add_child(b)


func _quadro(icona: String, nome: String, lato := LATO) -> Quadro:
	var q := Quadro.new(icona, lato)
	q.tooltip_text = nome
	return q


## Una scelta nella griglia: icona, quello che mette, e com'è messa (scelta, chiusa, nuova).
func _scelta(icona: String, dove: String, che: String, v: String, nome := "") -> Quadro:
	var k := _chiave(dove, che, v)
	var q := _quadro(icona, nome if nome != "" else String(voce(k).get("nome", "")))
	q.scelto = _valore(dove, che) == v
	q.chiuso = not ha(k)
	q.nuovo = nuove.has(k)
	if q.chiuso:
		q.tooltip_text += "\n" + String(voce(k).get("come", ""))
	q.premuto.connect(scegli.bind(dove, che, v))
	return q


func _riga_scelte(titolo: String, colore := Stile.TESTO_2) -> HBoxContainer:
	var r := Stile.riga(6)
	var l := Stile.una_riga(titolo, 17, colore)
	l.custom_minimum_size.x = 112
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(l)
	_dentro.add_child(r)
	return r


# ---- i pezzi dell'armatura
func _armatura() -> void:
	var P: Dictionary = Guardaroba.dati().pezzi
	var info := _info(prova)
	var suoi := Guardaroba.pezzi(String(gioco.classe), _grado(), prova)
	var elmo := Guardaroba.elmo(info, prova)
	var fila := Stile.riga(4)
	_dentro.add_child(fila)
	for l: String in P:
		var v := String(suoi.get(l, ""))
		if l == "e":
			v = NIENTE if int(elmo.g) == 0 else (String(elmo.id) if String(elmo.id) != "" else "%s%d" % [elmo.cls, elmo.g])
		var q := _quadro(NIENTE if v == NIENTE else ("o:" + v if Dati.ITEMS.has(v) else "p:%s:%s" % [l, v]), "")
		q.scelto = l == _posto
		q.nome = String(P[l].nome)
		q.cambiato = _valore("z", l) != ""
		if not bool(P[l].get("mai", false)):
			q.occhio = 0 if _valore("z", l) == NIENTE else 1
			q.guarda.connect(func() -> void:
				_posto = l
				scegli("z", l, "" if _valore("z", l) == NIENTE else NIENTE))
		q.premuto.connect(func() -> void:
			_posto = l
			_detta = ""
			_guarda_posto()
			_mostra())
		fila.add_child(q)
	_dentro.add_child(Stile.Fregio.new(7.0, Color(Stile.ORO, 0.5)))
	var r := _riga_scelte(String(P[_posto].nome), Stile.ORO_CHIARO)
	r.add_child(_scelta("=", "z", _posto, "", "Com'è davvero: quello che indossi"))
	if not bool(P[_posto].get("mai", false)):
		r.add_child(_scelta(NIENTE, "z", _posto, NIENTE, "Non si vede"))
	if _posto == "e":
		r.add_child(Stile.spazio(0, 8))
		for id: String in Dati.ITEMS:
			if bool(Dati.ITEMS[id].get("unico", false)) and String(Dati.ITEMS[id].get("type", "")) == "head":
				r.add_child(_scelta("o:" + id, "z", "e", id))
	for cls: String in Dati.CLASSES:
		r = _riga_scelte(String(Dati.CLASSES[cls].name), Stile.classe(cls))
		for g in range(1 if _posto == "e" else 0, 5):
			var v := "%s%d" % [cls, g]
			var icona := "p:%s:%s" % [_posto, v]
			if Quadro.ce(icona):
				r.add_child(_scelta(icona, "z", _posto, v))
			else:
				r.add_child(Stile.spazio(LATO, LATO))         # quel completo non ce l'ha
	var scelta := _valore("z", _posto)
	if not Guardaroba.completo(scelta).is_empty():
		var b := Stile.pulsante("Tutto il completo così", "Piccolo", _tutto_cosi.bind(scelta))
		b.size_flags_horizontal = Control.SIZE_SHRINK_END
		_dentro.add_child(b)


func _grado() -> int:
	var s = gioco.inv.get("eq", {}).get("body")
	return clampi(int(Dati.ITEMS.get(String(s.id), {}).get("tier", 1)), 1, 4) if s is Dictionary else 0


# ---- l'arma
static func _arma_di(wt: String, g: int) -> String:
	for id: String in Dati.ITEMS:
		var it: Dictionary = Dati.ITEMS[id]
		if String(it.get("type", "")) == "weapon" and String(it.get("wt", "")) == wt and int(it.get("tier", 0)) == g and not bool(it.get("unico", false)):
			return id
	return ""


func _arma() -> void:
	for wt: String in Guardaroba.dati().armi[gioco.classe]:
		_dentro.add_child(Pezzi.capitolo(String(Dati.gioco.get("WEAPON_NAMES", {}).get(wt, {"sword": "Spada", "daggers": "Pugnali", "bow": "Arco", "scythe": "Falce", "staff": "Bastone"}.get(wt, wt)))))
		var r := Stile.riga(6)
		_dentro.add_child(r)
		r.add_child(_scelta("=", "a", wt, "", "Com'è davvero: quella che hai in mano"))
		for g in range(1, 5):
			r.add_child(_scelta("o:" + _arma_di(wt, g), "a", wt, "%s%d" % [wt, g]))
		r.add_child(Stile.spazio(0, 8))
		for id: String in Dati.ITEMS:
			if bool(Dati.ITEMS[id].get("unico", false)) and String(Dati.ITEMS[id].get("wt", "")) == wt:
				r.add_child(_scelta("o:" + id, "a", wt, id))
	_dentro.add_child(Stile.spazio(4))
	_dentro.add_child(Pezzi.capitolo("Bagliore dell'arma"))
	_bagliori("ba", "Com'è davvero: quello della tua arma")


func _bagliori(dove: String, com_e: String) -> void:
	var r := Stile.riga(6)
	_dentro.add_child(r)
	r.add_child(_scelta("=", dove, "", "", com_e))
	r.add_child(_scelta(NIENTE, dove, "", NIENTE, "Non si vede"))
	for b: String in Guardaroba.dati().bagliori:
		r.add_child(_scelta("g:" + b, dove, "", b))


# ---- le tinte
func _tinte() -> void:
	var M: Dictionary = Guardaroba.dati().materie
	var fila := Stile.riga(4)
	_dentro.add_child(fila)
	for m: String in M:
		var c := _valore("t", m)
		var q := _quadro("t:" + c if c != "" else "=", "")
		q.nome = String(M[m].nome).get_slice(" ", 0) if m != "ge" else "Occhi"
		q.tooltip_text = String(M[m].nome)
		q.scelto = m == _materia
		q.cambiato = c != ""
		q.largo = 76.0
		q.premuto.connect(func() -> void:
			_materia = m
			_detta = ""
			_mostra())
		fila.add_child(q)
	_dentro.add_child(Stile.Fregio.new(7.0, Color(Stile.ORO, 0.5)))
	_dentro.add_child(Stile.una_riga(String(M[_materia].nome), 19, Stile.ORO_CHIARO))
	var g := GridContainer.new()
	g.columns = 8
	for k in ["h_separation", "v_separation"]:
		g.add_theme_constant_override(k, 8)
	_dentro.add_child(g)
	g.add_child(_scelta("=", "t", _materia, "", "Il colore del pezzo"))
	for c: String in Guardaroba.dati().colori:
		g.add_child(_scelta("t:" + c, "t", _materia, c))
	var x := _valore("t", _materia)
	if x != "":
		var b := Stile.pulsante("Questo colore dappertutto", "Piccolo", func() -> void:
			var t := {}
			for m: String in M:
				if m != "ge":
					t[m] = x
			prova["t"] = t
			_mostra())
		b.size_flags_horizontal = Control.SIZE_SHRINK_END
		_dentro.add_child(b)


# ---- aura, bagliori, drago
func _luci() -> void:
	var g := GridContainer.new()
	g.columns = 6
	for k in ["h_separation", "v_separation"]:
		g.add_theme_constant_override(k, 8)
	_dentro.add_child(g)
	var tutte: Array = ["=", NIENTE] + (Guardaroba.dati().auree as Dictionary).keys()
	for a: String in tutte:
		var q := _scelta("=" if a == "=" else (NIENTE if a == NIENTE else "n:" + a), "au", "", "" if a == "=" else a, "Com'è davvero: quella della tua classe" if a == "=" else ("Non si vede" if a == NIENTE else ""))
		q.largo = 86.0
		q.nome = "La tua" if a == "=" else ("Nessuna" if a == NIENTE else String(Guardaroba.dati().auree[a].nome).trim_prefix("Le ").trim_prefix("I ").trim_prefix("La ").trim_prefix("Il ").get_slice(" ", 0).capitalize())
		g.add_child(q)
	_dentro.add_child(Pezzi.capitolo("Il fuoco dell'aura"))
	var r := Stile.riga(6)
	_dentro.add_child(r)
	r.add_child(_scelta("=", "ac", "", "", "Il colore suo"))
	for f: String in Guardaroba.dati().fuochi:
		r.add_child(_scelta("f:" + f, "ac", "", f, String(Guardaroba.dati().fuochi[f].nome)))
	_dentro.add_child(Pezzi.capitolo("Bagliore dell'armatura"))
	_bagliori("bc", "Com'è davvero: quello della tua armatura")
	_dentro.add_child(Pezzi.capitolo("Corona del copricapo"))
	r = Stile.riga(6)
	_dentro.add_child(r)
	r.add_child(_scelta("=", "co", "", "", "Com'è davvero: quella del tuo copricapo"))
	r.add_child(_scelta(NIENTE, "co", "", NIENTE, "Non si vede"))
	for c: String in Guardaroba.dati().corone:
		r.add_child(_scelta("k:" + c, "co", "", c, String(Guardaroba.dati().corone[c])))
	if int(gioco.io.get("lvl", 1)) >= int(Dati.gioco.ULTIMO.lvl):
		var s := Stile.segmenti(["Col drago", "Senza"], 1 if prova.has("dr") else 0, func(i: int) -> void:
			if i == 1:
				prova["dr"] = 0
			else:
				prova.erase("dr")
			_mostra())
		s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		s.tooltip_text = "Il drago del livello 65 che ti segue"
		r.add_child(s)


# ---- i completi salvati
func _completi() -> void:
	var g := GridContainer.new()
	g.columns = 3
	for k in ["h_separation", "v_separation"]:
		g.add_theme_constant_override(k, 10)
	_dentro.add_child(g)
	for i in int(Guardaroba.dati().posti):
		var c = compl[i] if i < compl.size() else null
		var p := PanelContainer.new()
		p.theme_type_variation = "Riquadro"
		p.custom_minimum_size.x = 181
		g.add_child(p)
		var v := Stile.colonna(5)
		p.add_child(v)
		var t := TextureRect.new()
		t.custom_minimum_size = Vector2(0, 118)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		v.add_child(t)
		var nome := LineEdit.new()
		nome.max_length = int(Guardaroba.dati().nome)
		nome.add_theme_constant_override("minimum_character_width", 4)
		nome.placeholder_text = "Completo %d" % (i + 1)
		nome.text = String(c.n) if c is Dictionary else ""
		v.add_child(nome)
		if c is Dictionary:                      # la ✕ sta nell'angolo del ritratto: accanto al nome gli mangiava metà del posto
			var via := Stile.pulsante("✕", "Piccolo", func() -> void: Rete.manda({"t": "gua", "a": "scorda", "i": i}), "ui_indietro")
			via.tooltip_text = "Libera il posto"
			t.add_child(via)
			via.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		var r := Stile.riga(4)
		v.add_child(r)
		var salva := Stile.pulsante("Salva qui", "Piccolo", func() -> void: Rete.manda({"t": "gua", "a": "salva", "i": i, "n": nome.text}))
		salva.disabled = prova != ap
		salva.tooltip_text = "Quello che porti adesso" if prova == ap else "Prima indossa quello che stai provando"
		salva.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if not c is Dictionary:
			t.draw.connect(func() -> void: Emblemi.disegna(t, "veste", Rect2(t.size * 0.5 - Vector2(24, 24), Vector2(48, 48)), Color(0.30, 0.26, 0.22), Color(0.20, 0.17, 0.15), Color(0.12, 0.10, 0.09)))
			r.add_child(salva)
			continue
		_ritratti.chiedi(_info(c.ap), gioco.me.info.get("asp") if gioco.me.info.get("asp") is Dictionary else {}, "intero", func(x: Texture2D) -> void:
			if is_instance_valid(t):
				t.texture = x)
		var metti := Stile.pulsante("Prova", "Piccolo", func() -> void: _metti_tutto(c.ap))
		metti.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(metti)
		salva.text = "Salva"
		salva.tooltip_text = "Al suo posto: quello che porti adesso" if prova == ap else salva.tooltip_text
		r.add_child(salva)


# ====================================================================== una casella
## `icona`: «p:s:lama3» un pezzo d'armatura · «o:id» un oggetto · «t:giada» una tinta · «f:viola» un fuoco · «g:sangue» un bagliore · «n:corvi» un'aura · «k:ombra» una corona · «=» com'è davvero · «-» non si vede
class Quadro:
	extends Control
	signal premuto
	signal guarda
	var icona := ""
	var nome := ""                               # scritto sotto
	var scelto := false
	var chiuso := false
	var nuovo := false
	var cambiato := false                        # non è quello che si indossa davvero
	var occhio := -1                             # 1 si vede, 0 nascosto, -1 non si può nascondere
	var largo := 0.0:
		set(v):
			largo = v
			custom_minimum_size.x = v
	var _lato := 58.0
	var _sopra := false
	var _sull_occhio := false
	static var _foglio: Icone.Foglio

	static func foglio() -> Icone.Foglio:
		if _foglio == null:
			_foglio = Icone.Foglio.new("icone_guardaroba")
		return _foglio

	static func ce(i: String) -> bool:
		return foglio().cella(i.substr(2)).size.x > 0.0

	func _init(i: String, lato := 58.0) -> void:
		icona = i
		_lato = lato
		custom_minimum_size = Vector2(lato, lato)
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		mouse_exited.connect(func() -> void:
			_sopra = false
			_sull_occhio = false
			queue_redraw())
		mouse_entered.connect(func() -> void:
			_sopra = true
			Suoni.suona("ui_tocco")
			queue_redraw())

	func _ready() -> void:
		if nome != "":
			custom_minimum_size.y = _lato + 19.0

	func _cassa() -> Rect2:
		return Rect2((size.x - _lato) * 0.5, 0, _lato, _lato)

	func _posto_occhio() -> Rect2:
		var q := _cassa()
		return Rect2(q.end.x - 25.0, q.position.y + 1.0, 24.0, 18.0)

	func _gui_input(ev: InputEvent) -> void:
		if ev is InputEventMouseMotion and occhio >= 0:
			var su := _posto_occhio().has_point(ev.position)
			if su != _sull_occhio:
				_sull_occhio = su
				queue_redraw()
		elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			Suoni.suona("ui_scelta")
			if occhio >= 0 and _posto_occhio().has_point(ev.position):
				guarda.emit()
			else:
				premuto.emit()

	func _draw() -> void:
		var q := _cassa()
		var ci := get_canvas_item()
		IconeOggetti.vuota(self, q)
		var dentro := q.grow(-4.0)
		var tinta := Color(0.62, 0.62, 0.66, 0.90) if chiuso else Color.WHITE
		match icona.left(2):
			"p:":
				var c := foglio().cella(icona.substr(2))
				if c.size.x > 0.0:
					texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
					draw_texture_rect_region(foglio().immagine, dentro, c.grow(-1.0), tinta)
				else:
					_trattino(q)
			"o:":
				IconeOggetti.disegna(self, icona.substr(2), q, chiuso)
			"t:":
				var c := Guardaroba.colore(icona.substr(2), Color.GRAY)
				Stile.d_riempi(ci, Stile.d_smussi(dentro.grow(-3.0), 5.0), c.lightened(0.13) * tinta, c.darkened(0.30) * tinta)
				Stile.d_linea(ci, Stile.d_smussi(dentro.grow(-3.0), 5.0), Color(0, 0, 0, 0.6), 1.4, true)
			"f:":
				_fiamma(q, Dati.colore(Guardaroba.dati().fuochi[icona.substr(2)].c), tinta)
			"g:":
				var l := Equip.tema(icona.substr(2), 12)
				_fiamma(q, l.c1, tinta, l.c2)
			"n:", "k:":
				_ritratto(q, icona, tinta)
			"=":
				_com_e(q)
			"-":
				_occhio(Rect2(q.position + Vector2(q.size.x * 0.20, q.size.y * 0.30), q.size * Vector2(0.60, 0.40)), false, Stile.TESTO_3, 2.4)
		if chiuso:
			_lucchetto(q.end - Vector2(13, 14))
		if nuovo:
			Stile.d_riempi(ci, Stile.d_rombo(q.position + Vector2(9, 9), 5.5, 5.5), Stile.ORO_CHIARO, Stile.ORO)
		if scelto or _sopra:
			Stile.d_linea(ci, Stile.d_smussi(q.grow(-1.0), 5.0), Stile.ORO_CHIARO if scelto else Color(Stile.ORO, 0.6), 2.6 if scelto else 1.6, true)
		if occhio >= 0 and (occhio == 0 or _sopra or cambiato):
			var o := _posto_occhio()
			Stile.d_riempi(ci, Stile.d_smussi(o, 3.0), Color(0.04, 0.03, 0.03, 0.85), Color(0.02, 0.015, 0.015, 0.85))
			_occhio(o.grow_individual(-4, -4, -4, -4), occhio == 1, Stile.ORO_CHIARO if _sull_occhio else Stile.TESTO_2, 1.6)
		if nome != "":
			Pezzi.scrivi(self, Vector2(size.x * 0.5, _lato + 15.0), nome, 14, Stile.ORO_CHIARO if scelto else (Stile.TESTO if cambiato else Stile.TESTO_3), 0)

	func _trattino(q: Rect2) -> void:
		var c := q.get_center()
		draw_line(c - Vector2(8, 0), c + Vector2(8, 0), Color(Stile.TESTO_3, 0.6), 2.0, true)

	## Com'è davvero: la veste, senza niente di cambiato.
	func _com_e(q: Rect2) -> void:
		Emblemi.disegna(self, "veste", q.grow(-11.0))

	func _occhio(r: Rect2, aperto: bool, c: Color, spesso: float) -> void:
		var m := r.get_center()
		var su := PackedVector2Array()
		var giu := PackedVector2Array()
		for i in 13:
			var t := i / 12.0
			var x := r.position.x + r.size.x * t
			var y := sin(t * PI) * r.size.y * 0.5
			su.append(Vector2(x, m.y - y))
			giu.append(Vector2(x, m.y + y))
		draw_polyline(su, c, spesso, true)
		draw_polyline(giu, c, spesso, true)
		draw_circle(m, r.size.y * 0.24, c, true, -1.0, true)
		if not aperto:
			draw_line(r.position + Vector2(r.size.x * 0.12, r.size.y * 1.12), r.position + Vector2(r.size.x * 0.88, -r.size.y * 0.12), Color(0.03, 0.02, 0.02), spesso * 2.6, true)
			draw_line(r.position + Vector2(r.size.x * 0.12, r.size.y * 1.12), r.position + Vector2(r.size.x * 0.88, -r.size.y * 0.12), Color(0.72, 0.20, 0.13), spesso * 1.2, true)

	func _lucchetto(c: Vector2) -> void:
		draw_arc(c - Vector2(0, 3), 4.2, PI, TAU, 14, Color(0, 0, 0, 0.9), 4.6, true)
		draw_arc(c - Vector2(0, 3), 4.2, PI, TAU, 14, Color(0.72, 0.64, 0.50), 2.0, true)
		draw_rect(Rect2(c.x - 7.0, c.y - 4.0, 14, 11), Color(0, 0, 0, 0.9))
		draw_rect(Rect2(c.x - 6.0, c.y - 3.0, 12, 9), Color(0.62, 0.47, 0.25))
		draw_rect(Rect2(c.x - 1.0, c.y - 0.5, 2, 4), Color(0.10, 0.07, 0.05))

	## Una lingua di fuoco dipinta: dentro il colore chiaro, fuori il suo.
	func _fiamma(q: Rect2, c: Color, tinta: Color, altro := Color(0, 0, 0, 0)) -> void:
		var m := q.get_center() + Vector2(0, q.size.y * 0.33)
		var alto := q.size.y * 0.74
		for s in [[1.0, c.darkened(0.45)], [0.74, c], [0.42, altro if altro.a > 0.0 else c.lerp(Color(1.0, 0.94, 0.80), 0.55)]]:
			var pts := PackedVector2Array()
			var k: float = s[0]
			for i in 25:
				var t := i / 24.0
				var a := t * TAU
				var su := (1.0 - cos(a)) * 0.5                # 0 in fondo, 1 in cima
				var l := sin(a) * alto * 0.34 * k * pow(1.0 - su, 0.55) * (1.0 + 0.5 * su)
				pts.append(m + Vector2(l + sin(su * 5.0) * alto * 0.07 * su, -su * alto * k))
			draw_colored_polygon(pts, (s[1] as Color) * tinta)

	## Auree e corone: il ritratto della cosa che gira, se c'è nel foglio.
	func _ritratto(q: Rect2, quale: String, tinta: Color) -> void:
		var c := foglio().cella(quale)
		if c.size.x > 0.0:
			texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			draw_texture_rect_region(foglio().immagine, q.grow(-4.0), c.grow(-1.0), tinta)
		else:
			_fiamma(q, Stile.ORO, tinta)
