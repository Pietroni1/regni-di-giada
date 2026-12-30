class_name LibroTecniche
extends Finestra
## Le tecniche (K): la Via (o la sua scelta), le tecniche a piedi e a cavallo, i punti da dare, e i Segreti della Via (pagina_segreti.gd). Una tecnica si
## trascina sulla barra rapida, oppure si sceglie con un clic e si preme il tasto dove metterla.
##   LibroTecniche.scheda(id, livello, gioco, tasto)     la descrizione di una tecnica, uguale nel libro e sulla barra

const GRADI := [5, 10, 15, 20]                # a questi livelli l'effetto si arricchisce

var gioco
var fin                                       # Finestre
var _via: PanelContainer
var _pagine: HBoxContainer
var _pagina := 0                              # 0 a piedi, 1 a cavallo, 2 i Segreti
var _griglia: GridContainer
var _segreti: PaginaSegreti
var _punti: Label
var _dove: HBoxContainer
var _aiuto: Label
var _firma := ""


func _init() -> void:
	super("abilita", "Abilità", "colpo", 836, "abilita")
	posto = Vector2(0.5, 0.35)


func costruisci() -> void:
	_via = PanelContainer.new()
	_via.theme_type_variation = "Riquadro"
	corpo.add_child(_via)
	_pagine = Stile.segmenti(["A piedi", "In sella", "Segreti"], 0, vai_a)
	corpo.add_child(_pagine)
	_griglia = GridContainer.new()
	_griglia.columns = 2
	_griglia.add_theme_constant_override("h_separation", 10)
	_griglia.add_theme_constant_override("v_separation", 8)
	corpo.add_child(_griglia)
	_segreti = PaginaSegreti.new()
	corpo.add_child(_segreti)
	_punti = Stile.scritta("", 19)
	piede.add_child(_punti)
	piede.add_child(Stile.molla())
	_aiuto = Stile.una_riga("Trascina una tecnica sulla barra, oppure sceglila", 16, Stile.TESTO_3)
	piede.add_child(_aiuto)
	_dove = Stile.riga(4)
	piede.add_child(_dove)
	_dove.add_child(Stile.una_riga("Mettila sul tasto:", 16, Stile.TESTO_2))
	for i in range(int(Dati.costanti.QB_SIZE)):
		var n := i
		var b := Stile.pulsante("", "Piccolo", func() -> void:
			if fin.tecnica_scelta != "":
				Rete.manda({"t": "qb", "i": n, "v": {"k": "s", "id": fin.tecnica_scelta}}))
		b.custom_minimum_size = Vector2(36, 32)
		Tasti.registra(b, "{barra_%d}" % (i + 1))
		_dove.add_child(b)
	aperta.connect(func() -> void:
		# c'è un Segreto da scegliere: il libro si apre lì
		vai_a(2 if gioco != null and not Segreti.liberi(gioco.io, gioco.classe).is_empty() else (0 if _pagina == 2 else _pagina)))


func vai_a(pagina: int) -> void:
	_pagina = pagina
	(_pagine.get_child(pagina) as Button).button_pressed = true
	larga = 980.0 if pagina == 2 else 836.0          # tre carte di testo, una accanto all'altra
	_firma = ""
	aggiorna()


func aggiorna() -> void:
	if not visible or gioco == null or gioco.io.is_empty():
		return
	var io: Dictionary = gioco.io
	var destriero := int(io.horse.get("lvl", 0)) if io.get("horse") is Dictionary else 0
	var firma := JSON.stringify([io.get("sk"), io.get("kp"), io.get("via"), io.get("lvl"), io.get("sg"), destriero, fin.tecnica_scelta, _pagina])
	if firma == _firma:
		return
	_firma = firma
	var punti := int(io.get("kp", 0))
	_punti.text = "%d punti abilità da dare" % punti if punti > 1 else ("1 punto abilità da dare" if punti == 1 else "Nessun punto da dare")
	_punti.add_theme_color_override("font_color", Stile.ORO_CHIARO if punti > 0 else Stile.TESTO_3)
	_dove.visible = fin.tecnica_scelta != ""
	_aiuto.visible = not _dove.visible
	_pagine.visible = Dati.gioco.MOUNT_SKILLS.has(gioco.classe)
	var liberi := Segreti.liberi(io, gioco.classe).size()
	(_pagine.get_child(2) as Button).text = "Segreti" if liberi == 0 else "Segreti (%d)" % liberi
	Finestre.svuota(_griglia)
	for c: Control in [_via, _griglia, _punti]:
		c.visible = _pagina != 2
	_segreti.visible = _pagina == 2
	_aiuto.text = "Trascina una tecnica sulla barra, oppure sceglila"
	if _pagina == 2:
		_dove.visible = false
		_aiuto.visible = true
		_aiuto.text = "Uno per gradino. Li cambi quando vuoi, ma non mentre combatti"
		_segreti.riempi(gioco)
		_sistema.call_deferred()
		return
	_riempi_via(io)
	for sid in (tecniche(gioco.classe, io.get("via")) if _pagina == 0 else Dati.gioco.MOUNT_SKILLS.get(gioco.classe, [])):
		var v := Voce.new()
		v.id = String(sid)
		v.libro = self
		_griglia.add_child(v)
		v.prepara(io, destriero, punti)
	_sistema.call_deferred()


## Le tecniche di una classe con la sua Via, nell'ordine in cui si imparano.
static func tecniche(classe: String, via) -> Array:
	var lista: Array = []
	for sid in Dati.SKILLS:
		var sk: Dictionary = Dati.SKILLS[sid]
		if String(sk.get("cls", "")) != classe or sk.get("mount", false):
			continue
		if not Dati.della_via(sk, via):                        # il corredo di base lascia il posto a quello della Via
			continue
		lista.append(sid)
	lista.sort_custom(func(a: String, b: String) -> bool: return int(Dati.SKILLS[a].get("lvl", 1)) < int(Dati.SKILLS[b].get("lvl", 1)))
	return lista


# ------------------------------------------------------------------ la Via
func _riempi_via(io: Dictionary) -> void:
	Finestre.svuota(_via)
	var cls: Dictionary = Dati.CLASSES.get(gioco.classe, {})
	var v := Stile.colonna(6)
	_via.add_child(v)
	var via = io.get("via")
	if via != null:
		var d: Dictionary = Dati.VIE.get(String(via), {})
		var h := Stile.riga(14)
		v.add_child(h)
		h.add_child(Pezzi.Tondo.new(gioco.classe, 50.0, Stile.classe(gioco.classe)))
		var c := Stile.colonna(1)
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(c)
		var t := Stile.riga(10)
		c.add_child(t)
		t.add_child(Stile.scritta(String(d.get("name", "")), 22, Stile.ORO_CHIARO))
		t.add_child(Stile.una_riga(String(d.get("role", "")), 16, Stile.GIADA_CHIARA))
		c.add_child(Stile.testo(String(d.get("desc", "")), 16, Stile.TESTO_2))
		c.add_child(Stile.testo(String(d.get("gioca", "")), 16, Stile.GIADA_CHIARA))
		return
	if int(io.get("lvl", 1)) < int(Dati.costanti.VIA_LEVEL):
		v.add_child(Stile.testo("Al livello %d sceglierai una Via: tecniche sue, e un modo suo di combattere." % int(Dati.costanti.VIA_LEVEL), 16, Stile.TESTO_2, true))
		return
	v.add_child(Stile.testo("È il momento di scegliere la tua Via: cambia i tuoi tasti e il modo di combattere. Se poi cambi idea, il Maestro del villaggio ti fa passare all'altra.", 17, Stile.ORO_CHIARO, true))
	var due := Stile.riga(12)
	v.add_child(due)
	for k in cls.get("vie", []):
		var d: Dictionary = Dati.VIE[k]
		var nome := String(k)
		var p := PanelContainer.new()
		p.theme_type_variation = "Riquadro"
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		due.add_child(p)
		var c := Stile.colonna(5)
		p.add_child(c)
		c.add_child(Stile.scritta(String(d.name), 22, Stile.ORO_CHIARO, true))
		c.add_child(Stile.testo(String(d.role), 16, Stile.GIADA_CHIARA, true, 1))
		var ds := Stile.testo(String(d.desc), 16, Stile.TESTO_2, true)
		ds.size_flags_vertical = Control.SIZE_EXPAND_FILL
		c.add_child(ds)
		c.add_child(Stile.testo(String(d.get("gioca", "")), 16, Stile.GIADA_CHIARA, true))
		var b := Pezzi.sicuro("Segui questa Via", "", "Sicuro? Premi ancora", func() -> void: Rete.manda({"t": "via", "v": nome}))
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		c.add_child(b)


# ------------------------------------------------------------------ la descrizione di una tecnica
static func scheda(sid: String, liv: int, g, tasto := "") -> Control:
	var sk: Dictionary = Segreti.tecnica(sid) if g != null else Dati.SKILLS.get(sid, {})
	if sk.is_empty():
		return null
	var io: Dictionary = g.io if g != null else {}
	var ruolo := Hud.ruolo_di(sk)
	var col: Color = Hud.RUOLI.get(ruolo, Stile.ORO_CHIARO)
	var sotto: Array = ["Tecnica Suprema" if sk.get("sup", false) else ("Tecnica a cavallo" if sk.get("mount", false) else String(Hud.NOMI_RUOLO.get(ruolo, "Tecnica")))]
	if sk.get("mount", false):
		var d := int(io.horse.get("lvl", 0)) if io.get("horse") is Dictionary else 0
		sotto.append("destriero di livello %d%s" % [int(sk.get("hlvl", 1)), "" if d >= int(sk.get("hlvl", 1)) else " (ora %d)" % d])
	elif int(io.get("lvl", 1)) < int(sk.get("lvl", 1)):
		sotto.append("dal livello %d" % int(sk.lvl))
	elif liv > 0:
		sotto.append("livello %d, %s" % [liv, Effetti.nome_grado(liv)])
	if tasto != "":
		sotto.append("tasto " + tasto)
	var righe: Array = []
	# i numeri che contano, su una riga sola
	var R: Dictionary = Dati.RESOURCES.get(String(io.get("rt", "")), {})
	var num: Array = []
	if sk.has("vita"):
		num.append("costa il %s%% della tua vita" % _num(sk.vita))
	if sk.has("cost"):
		num.append("costa %d%s %s" % [int(sk.cost), "%" if String(io.get("rt", "")) == "mana" else "", R.get("name", "")])
	if sk.has("gen") and int(sk.gen) > 0:
		num.append("dà %d %s" % [int(sk.gen), R.get("name", "")])
	if sk.get("sup", false):
		num.append("ricarica %d s" % int(Dati.gioco.SUPREMA.cd))
	elif float(sk.get("cd", 0)) > 2.0:
		num.append("ricarica %s s" % _num(sk.cd))
	if float(sk.get("cast", 0)) > 0.0:
		num.append("lancio %s s" % _num(sk.cast))
	if sk.get("range") is float or sk.get("range") is int:
		num.append("fino a %s m" % _num(sk.range))
	if sk.has("radius"):
		num.append("raggio %s m" % _num(sk.radius))
	if not num.is_empty():
		var u := "  ·  ".join(PackedStringArray(num))
		righe.append([u.left(1).to_upper() + u.substr(1), Stile.ORO])
	righe.append([String(sk.get("desc", "")), Stile.TESTO])
	if sk.get("mult") is Array and String(sk.get("type", "")) != "buff":
		var m := Dati.valore(sk.mult, maxi(liv, 1))
		var base := float(io.get("matk" if String(sk.get("dmg", "")) == "magic" else "atk", 0))
		if String(sk.get("dmg", "")) == "best":
			base = maxf(float(io.get("atk", 0)), float(io.get("matk", 0)))
		var volte := int(sk.get("waves", 1))
		righe.append(["Danni: %d%% dell'attacco%s%s" % [roundi(m * 100.0), " per %d ondate" % volte if volte > 1 else "", ", circa %s" % Pezzi.migliaia(roundi(m * base * volte)) if base > 0.0 else ""], Stile.TESTO_2])
	if sk.get("finale", false) and not sk.has("esplode") and not sk.get("tienePunti", false) and String(sk.get("type", "")) != "richiamo":
		var C: Dictionary = Dati.gioco.COMBAT
		var punto := String((Dati.VIE.get(String(sk.get("via", "")), {}) as Dictionary).get("pts", Dati.CLASSES.get(String(sk.get("cls", "")), {}).get("pts", {})).get("name", "Concentrazione"))
		righe.append("%s: +%d%% per ognuna che spendi%s." % [punto, int(sk.get("perPunto", C.concPct)), "" if sk.has("via") else "; con la Risonanza prende tutti i nemici vicini al %d%%" % int(C.risPct)])
	var via := String(io.get("via", "")) if io.get("via") != null else ""
	if sk.get("finale", false) and Mano.PREPARA.has(via) and String(sk.get("ruolo", "")) == "potente":
		righe.append(["Le cinque tacche sul tasto dicono quanto è pronta: %s. A tacche piene corri di più; con una o nessuna va a vuoto, e fa la metà." % Mano.PREPARA[via], Stile.TESTO_2])
	var la: Dictionary = Dati.gioco.LAMPI.get(via, {})          # il lampo della Via, sotto la tecnica che accende
	var bl: Dictionary = Dati.BUFFS.get(String(la.get("buff", "")), {})
	if (bl.get("consume", []) as Array).has(sid):
		righe.append(["%s: %s" % [bl.name, String(bl.desc)], Stile.ORO])
		righe.append(["Si accende da sé: %s." % String(la.quando), Stile.TESTO_2])
	var an := Anime.impugnata(g)          # l'arma leggendaria che la cambia
	if String(an.get("tec", "")) == sid:
		righe.append(["%s: %s" % [an.nome, an.desc], IconeOggetti.colore_rarita(4).lerp(Color.WHITE, 0.25)])
	if g != null:                         # i Segreti della Via che la cambiano (i numeri qui sopra ne tengono già conto)
		for s: Dictionary in Segreti.di_tecnica(sid):
			righe.append(["%s: %s" % [s.nome, s.desc], (PaginaSegreti.PER[String(s.per)] as Color).lerp(Color.WHITE, 0.45)])
	if sk.get("scatto", false):
		righe.append("Ogni uccisione ne accorcia la ricarica di %d secondi." % int(Dati.gioco.SERIE.scattoS))
	if sk.get("sup", false):
		righe.append("Ogni colpo finale ne accorcia la ricarica di %d secondi." % int(Dati.gioco.SUPREMA.finaleS))
	if liv > 0 and liv < 20 and not sk.get("mount", false) and not sk.get("aura", false):
		for q: int in GRADI:
			if liv < q:
				righe.append(["Al livello %d diventa %s: l'effetto si arricchisce." % [q, Effetti.nome_grado(q)], Stile.TESTO_3])
				break
	return Pezzi.descrizione(String(sk.name), col.lerp(Color.WHITE, 0.38), righe, Icone.Vista.new(sid, 56.0), 350.0, "  ·  ".join(PackedStringArray(sotto)))


## La descrizione senza il tipo davanti («Colpo base: un taglio…» → «Un taglio…»): il tipo ha già la sua pietra colorata.
static func breve(sk: Dictionary) -> String:
	var t := String(sk.get("desc", ""))
	for c in ["TECNICA SUPREMA. "]:
		t = t.trim_prefix(c)
	var i := t.find(": ")
	if i > 0 and i < 44:
		t = t.substr(i + 2)
	return t.left(1).to_upper() + t.substr(1)


static func _num(v) -> String:
	return String.num(float(v), 1).trim_suffix(".0").replace(".", ",")


# ------------------------------------------------------------------ una tecnica nel libro
class Voce:
	extends Button
	var id := ""
	var libro: LibroTecniche
	var _liv := 0
	var _aperta := false

	func _init() -> void:
		custom_minimum_size = Vector2(412, 102)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		focus_mode = Control.FOCUS_NONE
		clip_contents = true

	func prepara(io: Dictionary, destriero: int, punti: int) -> void:
		var sk: Dictionary = Dati.SKILLS[id]
		var cavallo: bool = sk.get("mount", false)
		_aperta = destriero >= int(sk.get("hlvl", 1)) if cavallo else int(io.get("lvl", 1)) >= int(sk.get("lvl", 1))
		_liv = destriero if cavallo else maxi(int(io.get("sk", {}).get(id, 0)), 1 if _aperta else 0)
		var ruolo := Hud.ruolo_di(sk)
		var col: Color = Hud.RUOLI.get(ruolo, Stile.ORO)
		var scelta: bool = libro.fin.tecnica_scelta == id
		var n := Stile.Targa.new(0, 0)
		n.alto = Color(0.085, 0.108, 0.255, 0.80) if _aperta else Color(0.045, 0.058, 0.140, 0.70)
		n.basso = Color(0.042, 0.056, 0.150, 0.86) if _aperta else Color(0.028, 0.036, 0.095, 0.75)
		n.filo = Color(0.60, 0.68, 0.95, 0.30) if not scelta else Stile.ORO_CHIARO
		n.spesso = 1.2 if not scelta else 1.9
		n.riflesso = 0.03
		n.accento = Color(col, 0.17 if _aperta else 0.0)
		var s: Stile.Targa = Stile._copia(n)
		s.filo = Color(Stile.ORO, 0.85) if not scelta else Stile.ORO_CHIARO
		s.riflesso = 0.08
		for k in ["normal", "disabled", "focus"]:
			add_theme_stylebox_override(k, n if k != "focus" else StyleBoxEmpty.new())
		for k in ["hover", "pressed", "hover_pressed"]:
			add_theme_stylebox_override(k, s)
		Stile.sonoro(self)
		pressed.connect(func() -> void:
			if _aperta:
				libro.fin.tecnica_scelta = "" if libro.fin.tecnica_scelta == id else id
				libro.aggiorna())
		var m := MarginContainer.new()
		m.set_anchors_preset(Control.PRESET_FULL_RECT)
		m.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for l in ["left", "right"]:
			m.add_theme_constant_override("margin_" + l, 11)
		for l in ["top", "bottom"]:
			m.add_theme_constant_override("margin_" + l, 6)
		add_child(m)
		var h := Stile.riga(12)
		m.add_child(h)
		var ic := Icone.Vista.new(id, 56.0)
		ic.spento = not _aperta
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(ic)
		var c := Stile.colonna(0)
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.alignment = BoxContainer.ALIGNMENT_CENTER
		h.add_child(c)
		var t := Stile.scritta(String(sk.name), 19, Stile.TESTO if _aperta else Stile.TESTO_3)
		t.clip_text = true
		t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		c.add_child(t)
		var r := Stile.riga(6)
		c.add_child(r)
		var g := Control.new()
		g.custom_minimum_size = Vector2(12, 14)
		g.mouse_filter = Control.MOUSE_FILTER_IGNORE
		g.draw.connect(func() -> void:
			Stile.d_riempi(g.get_canvas_item(), Stile.d_rombo(Vector2(6, 8), 5.5, 5.0), col.lightened(0.4) if _aperta else col.darkened(0.3), col.darkened(0.3) if _aperta else col.darkened(0.6)))
		r.add_child(g)
		var nome_ruolo := "Tecnica Suprema" if sk.get("sup", false) else ("In sella" if cavallo else String(Hud.NOMI_RUOLO.get(ruolo, "Tecnica")))
		r.add_child(Stile.una_riga(nome_ruolo, 15, col.lerp(Color.WHITE, 0.30) if _aperta else Stile.TESTO_3))
		var corta := LibroTecniche.breve(sk)
		var d := Stile.testo_breve(corta if _aperta else ("Si impara col destriero al livello %d." % int(sk.get("hlvl", 1)) if cavallo else "Si impara al livello %d." % int(sk.get("lvl", 1))), 15, Stile.TESTO_2 if _aperta else Stile.TESTO_3, 2, -1)
		c.add_child(d)
		if _aperta and not cavallo:
			var q := Stile.colonna(2)
			q.alignment = BoxContainer.ALIGNMENT_CENTER
			q.custom_minimum_size.x = 58
			h.add_child(q)
			q.add_child(Stile.scritta(str(_liv), 25, Effetti.ORO_PERFETTO if _liv >= 20 else Stile.ORO_CHIARO, true))
			var gr := Control.new()
			gr.custom_minimum_size = Vector2(58, 12)
			gr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			gr.draw.connect(func() -> void:
				for i in range(4):
					var p := Stile.d_rombo(Vector2(8 + i * 14, 6), 5.0, 5.0)
					if _liv >= LibroTecniche.GRADI[i]:
						Stile.d_riempi(gr.get_canvas_item(), p, Stile.ORO_CHIARO, Stile.ORO)
					Stile.d_linea(gr.get_canvas_item(), p, Color(Stile.ORO, 0.85), 1.1, true))
			q.add_child(gr)
			if punti > 0 and _liv < int(Dati.gioco.SKILL_MAX):
				var b := Stile.pulsante("+", "Piccolo", func() -> void: Rete.manda({"t": "skup", "s": id}), "ui_conferma")
				b.custom_minimum_size = Vector2(38, 38)
				b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				b.tooltip_text = "Migliora questa tecnica" if _liv < int(Dati.gioco.SKILL_MAX_POINTS) else "Studia un Tomo della Tecnica (riesce una volta su due)"
				h.add_child(b)

	func _get_tooltip(_p: Vector2) -> String:
		return " "

	func _make_custom_tooltip(_t: String) -> Object:
		return LibroTecniche.scheda(id, _liv, libro.gioco)

	func _get_drag_data(_p: Vector2) -> Variant:
		if not _aperta:
			return null
		var perno := Control.new()
		var v := Icone.Vista.new(id, 48.0)
		v.position = Vector2(-24, -24)
		perno.add_child(v)
		set_drag_preview(perno)
		return {"tipo": "tec", "id": id}
