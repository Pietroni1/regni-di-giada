class_name Finale
extends CanvasLayer
## La domanda di Tegata, le due risposte e quello che succede dopo (note/finale.md; testi in shared/finale.js, regole in server/finale.js). Lo apre IncursioneTegata quando il server ferma lo scontro.
##   · `apri`: la musica tace, il gigante si inginocchia, attorno al foglio compaiono gli altri tre. Sotto, due parole: si tiene premuta quella che si vuole dire (o la si scrive in chat). Chi tace acconsente.
##   · `comincia`: hanno risposto tutti. Ognuno vede il suo finale, da solo: «No» (lo ripetono tutti quelli della storia, il foglio brucia), «Sì» (le parole se ne vanno, i tre fanno posto a un quarto),
##     o la fine di chi aveva già risposto. In fondo la carta: il motto del gioco, che cambia. Esc salta alla carta.
## La visuale la tiene la scena (gioco.occhio_libero); chi gioca non si muove.

const TINTE := {"omote": Color(1.0, 0.50, 0.30), "nanashi": Color(0.62, 0.92, 0.62), "kotoba": Color(1.0, 0.72, 0.42)}
const ROSSO := Color(0.86, 0.06, 0.04)
const CARTA := Color(0.80, 0.70, 0.52)
const ISOLA := 2.7                       # il pezzo di foglio che resta sotto i piedi di chi ha detto di no
## Dove si leggono i «No», uno dopo l'altro: ognuno lontano da quello di prima, e mai sulla faccia del gigante.
const POSTI := [Vector2(0.20, 0.27), Vector2(0.77, 0.25), Vector2(0.27, 0.62), Vector2(0.83, 0.55), Vector2(0.12, 0.45), Vector2(0.67, 0.42), Vector2(0.37, 0.30), Vector2(0.74, 0.70), Vector2(0.15, 0.76), Vector2(0.88, 0.38), Vector2(0.30, 0.78), Vector2(0.64, 0.20)]

var scontro: IncursioneTegata
var gioco
var testi: Dictionary
var puo := ""                            # 'ora' la domanda è per noi · 'no' | 'si' abbiamo già risposto · '' non siamo a quel punto
var mia := ""                            # che cosa abbiamo risposto
var _da := 0.0
var _ms := 30000.0
var _tela: Control
var _t := 0.0
var _bande := 0.0
var _bande_a := 1.0
var _nero := 0.0
var _bianco := 0.0
var _scelte: Array = []                  # [{v, t, r: Rect2, tenuto}]
var _premuta := -1
var _mandata := false
var _dette: Array = []                   # chi ha risposto: [nome, parola, da]
var _grande := {}                        # {t, da, ms, col, mis}
var _chiede := true
var _battuta := ""
var _chi_parla := ""
var _tinta := Color.WHITE
var _scritto := 0.0
var _coro: Array = []                    # i «No»: [chi, che cosa, da, posto]
var _tre: Array[Esattori] = []
var _occhio := [Vector3.ZERO, Vector3.ZERO]
var _occhio_a := [Vector3.ZERO, Vector3.ZERO]
var _svelto := 0.6
var _carta := {}                         # la carta finale: {righe, da}
var _chi: Array = []
var _salta := false
var _in_scena := false
var _torna: Button
var _campo: LineEdit                    # per scriverla, invece di tenerla premuta (Invio)
var _strisce: Array[ImageTexture] = []
var _titolo: Font
var _testo: Font


static func apri(s: IncursioneTegata, m: Dictionary) -> Finale:
	var f := Finale.new()
	f.scontro = s
	f.gioco = s.gioco
	f.puo = String(m.get("puo", ""))
	f._ms = float(m.get("ms", 30000))
	f.testi = Dati.gioco.FINALE
	s.add_child(f)
	return f


func _ready() -> void:
	layer = 19
	_titolo = Stile.titoli()
	_testo = load("res://font/testo.ttf")
	_da = _ora()
	_tela = Control.new()
	_tela.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tela.mouse_filter = Control.MOUSE_FILTER_STOP if puo != "" else Control.MOUSE_FILTER_IGNORE
	_tela.gui_input.connect(_clic)
	_tela.draw.connect(_disegna)
	_tela.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_tela)
	if puo == "ora":
		_scelte = [{"v": "no", "t": "No", "tenuto": 0.0}, {"v": "si", "t": "Sì", "tenuto": 0.0}]
	elif puo != "":
		_scelte = [{"v": puo, "t": String(testi.gia.dice), "tenuto": 0.0}]
	if _ms < 100.0:
		return
	for i in range(_scelte.size()):
		_strisce.append(_strappata(i + 3, 96 if _scelte.size() > 1 else 190))
	if puo != "":
		_fai_campo()
	gioco.hud.visible = false
	gioco.regia.zitta = true
	Suoni.musica("", 1.0)
	Suoni.suona("esattore_buio", -2.0, 0.6)
	gioco.intento = {}
	gioco.me.r = 0.0
	gioco.yaw = PI
	_occhio = [gioco.cam.position, gioco.cam.position - gioco.cam.global_basis.z * 20.0]
	_inquadra(_dietro(7.4, 2.5), Vector3(scontro.position.x, 10.5, scontro.position.z + 24.0), 0.55)
	var g := scontro.colosso as Tegata
	if g != null:
		g.fase(3)                                                  # com'era al quarto atto; ma le braccia si chiudono quasi tutte: dietro di lui si devono vedere gli altri due, e la mano sulla luna
		g.chiudi_braccia(0.30)
		g.inginocchia(true)
	_testimoni()
	get_tree().create_timer(2.2).timeout.connect(func() -> void:
		if is_inside_tree() and not _in_scena:
			Suoni.suona("tegata_domanda", 0.0)
			if g != null and is_instance_valid(g):
				g.parla(2.6))


func _exit_tree() -> void:
	if gioco == null or not is_instance_valid(gioco):
		return
	gioco.occhio_libero = []
	gioco.regia.zitta = false
	gioco.stordito_fino = 0.0
	if gioco.hud != null:
		gioco.hud.visible = true
	for e in gioco.ents.values():
		(e as Node3D).visible = true


static func _ora() -> float:
	return float(Gesti.ora())


## Gli altri tre vengono a sentire: Omote e Nanashi dietro al gigante, contro la luna, il maggiore alle spalle di chi risponde.
func _testimoni() -> void:
	for q: Array in [["omote", Vector3(27, -6.0, 50), 1.10], ["nanashi", Vector3(-27, -3.0, 50), 0.84], ["kotoba", Vector3(0, -7.0, -74), 0.62]]:
		var e := Esattori.crea(q[0], {})
		e.position = q[1]
		e.scale = Vector3.ONE * float(q[2])
		_volta(e)
		e.lumi = 1.2
		scontro.add_child(e)
		e.comparsa = 0.02
		for mi in e.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).lod_bias = 0.7                      # sono in quattro: da lontano bastano meno triangoli
		_tre.append(e)
		get_tree().create_timer(1.2 + _tre.size() * 0.9).timeout.connect(func() -> void:
			if is_instance_valid(e):
				e.entra(3.6)
				Suoni.suona("esattore_" + String(q[0]), -9.0))


## Verso il foglio.
func _volta(e: Node3D) -> void:
	e.rotation.y = atan2(-e.position.x, -6.0 - e.position.z)


# ------------------------------------------------------------------ scriverla
func _fai_campo() -> void:
	_campo = LineEdit.new()
	_campo.theme = Stile.tema()
	_campo.placeholder_text = "Scrivi la tua risposta"
	_campo.max_length = 60
	_campo.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_campo.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_campo.offset_left = -220
	_campo.offset_right = 220
	_campo.offset_top = -62
	_campo.offset_bottom = -22
	_campo.visible = false
	_campo.text_submitted.connect(func(t: String) -> void:
		_campo.visible = false
		_campo.release_focus()
		_campo.text = ""
		if t.strip_edges() != "":
			Rete.manda({"t": "chat", "m": t.strip_edges()}))
	add_child(_campo)


# ------------------------------------------------------------------ la visuale
func _me() -> Vector3:
	var va: Array = scontro._spinta                    # l'ultimo fiato lo sta rimettendo al suo posto: la scena si prepara già da lì
	if va.size() == 4:
		return Vector3((va[1] as Vector2).x, 0.0, (va[1] as Vector2).y)
	return Vector3(gioco.me.x, 0.0, gioco.me.z)


## Dietro le spalle di chi gioca, guardando il gigante.
func _dietro(lontano: float, alto: float) -> Vector3:
	var verso := (Vector3(scontro.position.x, 0, scontro.position.z + 26.0) - _me()).normalized()
	return _me() - verso * lontano + verso.cross(Vector3.UP) * 1.5 + Vector3(0, alto, 0)


## Ci si gira: chi ha risposto in primo piano, e dietro di lui la montagna con la campana.
func _verso_il_maggiore() -> void:
	_inquadra(_me() + Vector3(2.6, 1.5, 7.0), Vector3(scontro.position.x, 17.0, scontro.position.z - 74.0), 0.9)


func _inquadra(da: Vector3, a: Vector3, svelto := 0.6) -> void:
	_occhio_a = [da, a]
	_svelto = svelto


# ------------------------------------------------------------------ rispondere
func _rettangoli(s: Vector2, u: float) -> void:
	var l := (330.0 if _scelte.size() > 1 else 640.0) * u
	var h := 146.0 * u
	var passo := l + 90.0 * u
	for i in range(_scelte.size()):
		_scelte[i]["r"] = Rect2(s.x * 0.5 - passo * (_scelte.size() - 1) * 0.5 + i * passo - l * 0.5, s.y * 0.735, l, h)


func _clic(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		_premuta = -1
		if ev.pressed and not _mandata and not _in_scena and _ora() - _da > 2400.0:
			for i in range(_scelte.size()):
				if (_scelte[i].r as Rect2).grow(10.0).has_point(ev.position):
					_premuta = i
					Suoni.suona("ui_scelta", -4.0)
		_tela.accept_event()


func _dillo(v: String) -> void:
	if _mandata:
		return
	_mandata = true
	Rete.manda({"t": "inc", "a": "rispondi", "v": v})


## Qualcuno ha risposto (anche noi, anche tacendo).
func risposta(m: Dictionary) -> void:
	var v := "No." if String(m.v) == "no" else "Sì."
	var io: bool = gioco.me != null and int(m.s) == gioco.me.id
	if int(m.get("gia", 0)) == 1:
		v = String(testi.gia.dice)
	elif int(m.get("tace", 0)) == 1:
		v = "…"
	_dette.append([String(m.n), v, _ora()])
	if io:
		mia = String(m.v)
		_mandata = true
		_chiede = false
		_grande = {"t": v if int(m.get("tace", 0)) == 0 else "Chi tace acconsente", "da": _ora(), "ms": 2600.0, "col": Color(1.0, 0.95, 0.86) if mia == "no" else Color(1.0, 0.30, 0.22), "mis": 210.0 if v.length() < 5 and int(m.get("tace", 0)) == 0 else 84.0}
		Suoni.suona("tegata_colpo", 2.0, 1.0 if mia == "no" else 0.7)
		gioco.fx.scuoti(1.1)
	else:
		Suoni.suona("tegata_colpo", -7.0, 1.2)


## I riquadri del gioco non si vedono: nessun tasto deve aprire qualcosa alle spalle della scena. Restano Invio (scrivere la risposta) ed Esc (saltare).
func _input(ev: InputEvent) -> void:
	if not (ev is InputEventKey) or gioco == null or gioco.hud.visible:
		return
	var tasto := (ev as InputEventKey).keycode
	var scrive := _campo != null and _campo.visible
	if scrive and tasto != KEY_ESCAPE:
		return                                                    # le lettere vanno nel campo
	if ev.pressed and not ev.is_echo():
		if _torna != null and tasto in [KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE]:
			_torna.pressed.emit()
		elif tasto == KEY_ESCAPE:
			if scrive:
				_campo.visible = false
			elif _in_scena:
				_salta = true
		elif tasto in [KEY_ENTER, KEY_KP_ENTER] and _campo != null and not _mandata and not _in_scena:
			_campo.visible = true
			_campo.grab_focus()
	get_viewport().set_input_as_handled()


# ------------------------------------------------------------------ dopo la risposta
func comincia(m: Dictionary) -> void:
	_chi = m.get("chi", [])
	_in_scena = true
	_chiede = false
	gioco.hud.visible = false
	if _campo != null:
		_campo.visible = false
	_tela.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gioco.regia.zitta = true
	Suoni.musica("", 0.6)
	var finali: Dictionary = m.get("finali", {})
	var mio := String(finali.get(str(gioco.me.id), "")) if gioco.me != null else ""
	var come := mio if mio != "" else (String(finali.values()[0]) if not finali.is_empty() else "")          # chi ha solo accompagnato vede il finale di chi ha risposto
	if gioco.bersaglio != null:
		gioco.bersaglio = null
	for e: Entita in gioco.ents.values():                       # la risposta si dà da soli
		if e != scontro._corpo:
			e.visible = false
	if puo in ["no", "si"] and mia != "":
		await _scena_gia()
	elif come == "no":
		await _scena_no()
	elif come == "si":
		await _scena_si()
	else:
		await _scena_gia()
	if not is_inside_tree():
		return
	_battuta = ""
	_coro.clear()
	var t := create_tween()
	t.tween_property(self, "_nero", 1.0, 1.6)
	await t.finished
	for e in _tre:
		if is_instance_valid(e):
			e.queue_free()
	_tre.clear()
	_mostra_carta("gia" if (puo in ["no", "si"] and mia != "") or come == "" else come)


func _aspetta(secondi: float) -> void:
	var t := 0.0
	while t < secondi and not _salta and is_inside_tree():
		await get_tree().process_frame
		t += get_process_delta_time()


func _parla(chi: String, cosa: String, secondi: float) -> void:
	if _salta or not is_inside_tree():
		return
	_chi_parla = String(Apparizioni.NOMI.get(chi, chi))
	_tinta = TINTE.get(chi, Color(0.95, 0.90, 0.80))
	_battuta = cosa
	_scritto = 0.0
	for e in _tre:
		if is_instance_valid(e) and e.chi == chi:
			e.parla(secondi)
			if chi == "kotoba":
				e.batti()
				Suoni.suona("esattore_rintocco", -2.0)
	if cosa != "":
		Suoni.suona("esattore_voce", -9.0, {"omote": 1.12, "nanashi": 1.0, "kotoba": 0.62}.get(chi, 1.05))
	await _aspetta(secondi)
	_battuta = ""
	await _aspetta(0.3)


func _foglio(nome: String, v: Variant) -> void:
	if SaleEsattori.foglio != null:
		SaleEsattori.foglio.set_shader_parameter(nome, v)


## «No». Lo spiega Lu, lo ripetono tutti, il foglio brucia attorno a chi ha risposto e il gigante con lui.
func _scena_no() -> void:
	var g := scontro.colosso as Tegata
	var c := Vector2(gioco.me.x - scontro.position.x, gioco.me.z - scontro.position.z)
	var arde := {"r": 0.0}
	_inquadra(_dietro(8.5, 3.4), Vector3(scontro.position.x, 7.5, scontro.position.z + 22.0), 0.5)
	await _aspetta(1.7)
	Suoni.musica("finale_no", 0.05, 0.0, false, 0.3)
	for b: Array in testi.no.prima:
		await _parla(b[0], b[1], float(b[2]))
	Suoni.suona("tegata_fuoco", -2.0)
	_inquadra(_dietro(12.0, 8.6), Vector3(scontro.position.x, 5.0, scontro.position.z + 18.0), 0.25)
	var quanti: int = (testi.no.coro as Array).size()
	for i in range(quanti):
		if _salta or not is_inside_tree():
			break
		var q: Array = testi.no.coro[i]
		var k := float(i) / (quanti - 1.0)
		if i >= quanti - 2:                                     # Lu e il re: prima si fa silenzio
			await _aspetta(1.5)
			_coro.clear()
			_grande = {"t": String(q[1]), "sotto": String(q[0]), "da": _ora(), "ms": 2600.0, "col": Color(1.0, 0.95, 0.86), "mis": 150.0}
			if i == quanti - 1:
				Suoni.suona("esattore_rintocco", 0.0, 0.8)
		else:
			_coro.append([q[0], q[1], _ora(), POSTI[i % POSTI.size()]])
		Suoni.suona("tegata_colpo", lerpf(-7.0, 1.0, k), lerpf(1.15, 0.85, k))
		gioco.fx.scuoti(0.35 + 0.7 * k)
		var tw := create_tween()
		tw.tween_method(func(v: float) -> void:
			arde.r = v
			_foglio("buco", Vector4(c.x, c.y, v, ISOLA)), float(arde.r), ISOLA + 0.5 + pow(k, 1.3) * 44.0, 0.9)
		if g != null and is_instance_valid(g):
			g.comparsa = lerpf(1.0, 0.18, k)
			g.lascia(k)
		await _aspetta(lerpf(1.15, 0.34, minf(1.0, k * 1.35)) if i < quanti - 2 else 2.7)
	_coro.clear()
	if g != null and is_instance_valid(g):
		g.lascia_la_luna(scontro)
		g.esci(3.0)
	_foglio("buco", Vector4(c.x, c.y, 70.0, ISOLA))
	_libera(c)
	# da dietro, basso: fra Omote e Nanashi non c'è più nessuno, e la luna è pulita
	_inquadra(_dietro(6.2, 1.9), Vector3(scontro.position.x, 11.0, scontro.position.z + 46.0), 0.5)
	await _aspetta(2.6)
	for b: Array in testi.no.dopo:
		if b[0] == "kotoba":                                    # il maggiore era alle spalle: ci si gira
			for e in _tre:
				if is_instance_valid(e) and e.chi != "kotoba":
					e.esci(2.4)
			_verso_il_maggiore()
			await _aspetta(1.6)
		await _parla(b[0], b[1], float(b[2]))
	for e in _tre:
		if is_instance_valid(e):
			e.esci(3.0)
	# dall'alto: un pezzetto di carta, una persona, e sotto le stelle
	_inquadra(_me() + Vector3(0.0, 27.0, -9.0), _me() + Vector3(0, 0, 3.5), 0.42)
	await _aspetta(8.0)


## Nessuno deve più niente: le mani tornano giù, e dove c'era l'inchiostro si apre il cielo, da chi ha risposto verso fuori.
func _libera(c: Vector2) -> void:
	var pm := PlaneMesh.new()
	pm.size = Vector2(220.0, 220.0)
	var cielo := SaleEsattori.materia_esa("esa_stelle", {"raggio": 0.0, "centro": c, "luna": Vector4(c.x - 7.0, c.y + 6.5, 4.4, 1.0)})
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.material_override = cielo
	mi.position = Vector3(0, -1.55, 0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scontro.add_child(mi)
	var tw := create_tween()
	tw.tween_method(func(v: float) -> void: cielo.set_shader_parameter("raggio", v), 0.0, 130.0, 15.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if SaleEsattori.mani != null:
		var m := SaleEsattori.mani
		tw.parallel().tween_method(func(v: float) -> void: m.set_shader_parameter("giu", v), 0.0, 1.0, 11.0)


## «Sì». Le parole se ne vanno dal foglio, resta l'ultima riga, e sotto l'impronta di chi l'ha detto. I tre gli fanno posto.
func _scena_si() -> void:
	var g := scontro.colosso as Tegata
	await _aspetta(1.5)
	Suoni.musica("finale_si", 0.05, 0.0, false, 0.3)
	_verso_il_maggiore()
	await _aspetta(1.8)
	for b: Array in testi.si.prima:
		await _parla(b[0], b[1], float(b[2]))
	_inquadra(Vector3(scontro.position.x + 5.0, 13.0, scontro.position.z - 24.0), Vector3(scontro.position.x, 0.0, scontro.position.z - 9.0), 0.4)
	var tw := create_tween()
	tw.tween_method(func(v: float) -> void: _foglio("lavato", v), 0.0, 1.0, 5.0)
	if g != null and is_instance_valid(g):
		g.restituisce(6.0)
	Suoni.suona("tegata_pagina", -3.0, 0.7)
	# mentre si guarda il foglio i due passano dall'altra parte: nell'inquadratura dopo gli stanno alle spalle
	for e in _tre:
		if is_instance_valid(e) and e.chi != "kotoba":
			e.position = Vector3(26.0 if e.chi == "omote" else -26.0, e.position.y, -48.0)
			_volta(e)
	await _aspetta(4.2)
	Suoni.suona("tegata_timbro", 0.0, 0.8)
	gioco.fx.scuoti(1.0)
	_foglio("firma", Vector4(0.0, -18.4, 0.0, 1.0))
	await _aspetta(2.4)
	if g != null and is_instance_valid(g):
		g.esci(4.0)
	# da davanti: lui, e dietro e ai lati quelli che da adesso gli somigliano
	var qui := _me()
	_inquadra(qui + Vector3(0.6, 2.0, 9.5), qui + Vector3(0, 7.5, -20.0), 0.35)
	if gioco.me != null:
		gioco.me.r = 0.0
	for b: Array in testi.si.dopo:
		await _parla(b[0], b[1], float(b[2]))
	_inquadra(qui + Vector3(0.0, 1.9, 4.2), qui + Vector3(0, 2.1, -20.0), 0.16)
	await _aspetta(4.5)


## Chi aveva già risposto (o ha accompagnato qualcuno): il foglio si arrotola e basta.
func _scena_gia() -> void:
	var g := scontro.colosso as Tegata
	if g != null and is_instance_valid(g):
		g.inginocchia(true)
		g.esci(5.0)
	Suoni.momento("momento_vittoria")
	await _aspetta(4.5)


func _mostra_carta(come: String) -> void:
	_bande_a = 0.0
	var righe: Array = (testi[come] as Dictionary).carta
	_carta = {"righe": righe, "da": _ora(), "come": come}
	if come != "gia":
		Impostazioni.metti_motto(String(testi.motto))
		Suoni.suona("campana", -2.0, 0.85)
	_salta = false
	await get_tree().create_timer(3.4 if come != "gia" else 1.0).timeout
	if not is_inside_tree():
		return
	_torna = Stile.pulsante("Torna al villaggio", "Grande", func() -> void: Rete.manda({"t": "tleave"}))
	_torna.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_torna.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_torna.offset_top = -150
	_torna.offset_bottom = -94
	_torna.theme = Stile.tema()
	add_child(_torna)


# ------------------------------------------------------------------ a ogni fotogramma
func _process(dt: float) -> void:
	if gioco == null or gioco.me == null:
		return
	_t += dt
	_scritto += dt * 30.0
	_bande = move_toward(_bande, _bande_a, dt * 1.4)
	gioco.stordito_fino = gioco.ora() + 400.0
	var k := 1.0 - exp(-dt * _svelto * 2.2)
	for i in range(2):
		_occhio[i] = (_occhio[i] as Vector3).lerp(_occhio_a[i], k)
	if _occhio_a[0] != Vector3.ZERO:
		var tr: float = gioco.fx.tremore * 0.30
		gioco.occhio_libero = [(_occhio[0] as Vector3) + Vector3(randf_range(-tr, tr), randf_range(-tr, tr), 0), _occhio[1]]
	for e in _tre:
		if is_instance_valid(e):
			e.guarda = _me() + Vector3(0, 1.6, 0)
	# tenere premuto: la parola si riempie, e lasciandola si svuota
	for i in range(_scelte.size()):
		var q: Dictionary = _scelte[i]
		q.tenuto = clampf(float(q.tenuto) + (dt / (float(testi.domanda.tieni) / 1000.0) if i == _premuta and not _mandata else -dt * 2.5), 0.0, 1.0)
		if float(q.tenuto) >= 1.0 and not _mandata:
			_dillo(String(q.v))
	_tela.queue_redraw()


# ------------------------------------------------------------------ disegno
func _disegna() -> void:
	var s := _tela.size
	var u := s.y / 1080.0
	if _bande > 0.0:
		var h := s.y * 0.105 * smoothstep(0.0, 1.0, _bande)
		_tela.draw_rect(Rect2(0, 0, s.x, h), Color.BLACK)
		_tela.draw_rect(Rect2(0, s.y - h, s.x, h), Color.BLACK)
	if _bianco > 0.0:
		_tela.draw_rect(Rect2(Vector2.ZERO, s), Color(1.0, 0.96, 0.88, _bianco))
	if _nero > 0.0:
		_tela.draw_rect(Rect2(Vector2.ZERO, s), Color(0.012, 0.009, 0.010, _nero))
	if not _carta.is_empty():
		_disegna_carta(s, u)
		return
	var ora := _ora()
	if _chiede and _ms > 100.0:
		_disegna_domanda(s, u, ora)
	# chi ha già risposto, in alto a sinistra
	if not _in_scena:
		for i in range(_dette.size()):
			var q: Array = _dette[i]
			var a := smoothstep(0.0, 250.0, ora - float(q[2]))
			_riga(Vector2(60.0 * u, s.y * 0.17 + i * 40.0 * u), "%s: «%s»" % [q[0], q[1]], _titolo, int(28 * u), Color(CARTA, a), -1)
	for q: Array in _coro:
		var t := ora - float(q[2])
		var a := smoothstep(0.0, 90.0, t) * (1.0 - smoothstep(2600.0, 3600.0, t))
		var p := Vector2((q[3] as Vector2).x * s.x, (q[3] as Vector2).y * s.y)
		var lungo := String(q[1]).length() > 6
		var mis := int((46.0 if lungo else 84.0 + 60.0 * exp(-t * 0.012)) * u)
		_riga(p, String(q[1]), _titolo, mis, Color(1.0, 0.95, 0.86, a), 0)
		_riga(p + Vector2(0, 34.0 * u), String(q[0]), _titolo, int(27 * u), Color(1.0, 0.84, 0.60, a), 0)
	if not _grande.is_empty():
		var t := ora - float(_grande.da)
		if t > float(_grande.ms):
			_grande = {}
		else:
			var a := smoothstep(0.0, 70.0, t) * (1.0 - smoothstep(float(_grande.ms) - 600.0, float(_grande.ms), t))
			_riga(Vector2(s.x * 0.5, s.y * 0.52), String(_grande.t), _titolo, int((float(_grande.mis) + 90.0 * exp(-t * 0.013)) * u), Color(_grande.col, a), 0)
			if _grande.has("sotto"):
				_riga(Vector2(s.x * 0.5, s.y * 0.52 + 60.0 * u), String(_grande.sotto), _titolo, int(38 * u), Color(1.0, 0.84, 0.60, a), 0)
	if _battuta != "" or _chi_parla != "" and _battuta != "":
		var via := clampf(_scritto / 8.0, 0.0, 1.0)
		_riga(Vector2(s.x * 0.5, s.y * 0.920), _chi_parla, _titolo, int(24.0 * u), Color(_tinta, 0.9 * via), 0)
		_riga(Vector2(s.x * 0.5, s.y * 0.965), _battuta, _testo, int(39.0 * u), Color(1.0, 0.97, 0.92, via), 0, int(_scritto))


func _disegna_domanda(s: Vector2, u: float, ora: float) -> void:
	var t := ora - _da
	var a := smoothstep(2000.0, 2900.0, t)
	if a <= 0.0:
		return
	_riga(Vector2(s.x * 0.5, s.y * 0.235), "«%s»" % String(testi.domanda.dice), _titolo, int((86.0 + 40.0 * exp(-(t - 2000.0) * 0.006)) * u), Color(1.0, 0.93, 0.84, a), 0, int((t - 2000.0) * 0.022))
	if puo == "":
		_riga(Vector2(s.x * 0.5, s.y * 0.80), "La domanda non è per te. Non ancora.", _titolo, int(34 * u), Color(CARTA, a * 0.9), 0)
		return
	# il tempo: una riga d'inchiostro che si consuma
	var resta := clampf(1.0 - t / _ms, 0.0, 1.0)
	var l := 430.0 * u
	var y := s.y * 0.268
	_tela.draw_rect(Rect2(s.x * 0.5 - l, y, l * 2.0, 5.0 * u), Color(0.0, 0.0, 0.0, 0.5 * a))
	_tela.draw_rect(Rect2(s.x * 0.5 - l * resta, y, l * 2.0 * resta, 5.0 * u), Color(ROSSO if resta < 0.35 else CARTA, a))
	_riga(Vector2(s.x * 0.5, y + 48.0 * u), String(testi.domanda.sotto), _titolo, int(32 * u), Color(Color(1.0, 0.36, 0.26).lerp(Color(1.0, 0.93, 0.80), clampf(resta * 2.0, 0.0, 1.0)), a), 0)
	_rettangoli(s, u)
	var topo := _tela.get_local_mouse_position()
	for i in range(_scelte.size()):
		var q: Dictionary = _scelte[i]
		var r: Rect2 = q.r
		var sopra := r.has_point(topo) and not _mandata
		var alza := 6.0 * u if sopra else 0.0
		var rr := Rect2(r.position - Vector2(0, alza), r.size)
		_striscia(rr, a * (1.0 if not _mandata or float(q.tenuto) > 0.0 else 0.35), i)
		var mis := int((104.0 if _scelte.size() > 1 else 62.0) * u)
		var base := Vector2(rr.get_center().x, rr.get_center().y + mis * 0.34)
		_riga_nuda(base, String(q.t), mis, Color(0.05, 0.035, 0.035, a))
		if float(q.tenuto) > 0.0:                                  # l'inchiostro diventa rosso, da sinistra a destra
			var lt := _titolo.get_string_size(String(q.t), HORIZONTAL_ALIGNMENT_LEFT, -1, mis).x
			var n := ceili(String(q.t).length() * float(q.tenuto))
			_tela.draw_string(_titolo, base - Vector2(lt * 0.5, 0), String(q.t).left(n), HORIZONTAL_ALIGNMENT_LEFT, -1, mis, Color(ROSSO, a))
			_tela.draw_rect(Rect2(rr.position.x + 14.0 * u, rr.end.y - 16.0 * u, (rr.size.x - 28.0 * u) * float(q.tenuto), 6.0 * u), Color(ROSSO, a))
	if _campo == null or not _campo.visible:
		_riga(Vector2(s.x * 0.5, s.y * 0.955), "Tieni premuta la parola, o scrivila (Invio). Quello che dici resta." if puo == "ora" else "Tieni premuto: la tua risposta è ancora quella.", _titolo, int(27 * u), Color(CARTA, a), 0)


## Una striscia di carta strappata, fatta di quadretti come tutto il resto: orli mangiati, macchie, sette toni.
static func _strappata(seme: int, largo: int) -> ImageTexture:
	var alto := 44
	var im := Image.create(largo, alto, false, Image.FORMAT_RGBA8)
	var r := FastNoiseLite.new()
	r.seed = seme
	r.frequency = 0.09
	var fine := FastNoiseLite.new()
	fine.seed = seme + 50
	fine.frequency = 0.45
	for y in range(alto):
		for x in range(largo):
			var orlo := minf(minf(x, largo - 1 - x) * 0.8, minf(y, alto - 1 - y)) - 2.2 - 2.6 * r.get_noise_2d(x * 2.0, y * 2.0) - 1.6 * fine.get_noise_2d(x, y)
			if orlo < 0.0:
				continue
			var tono := 0.80 + 0.22 * r.get_noise_2d(x, y) + 0.10 * fine.get_noise_2d(x * 1.7, y) - 0.30 * (1.0 - smoothstep(0.0, 5.0, orlo)) - (0.10 if y % 11 == 0 else 0.0)
			tono = floorf(tono * 7.0 + 0.5 + 0.5 * fine.get_noise_2d(x * 3.0, y * 3.0)) / 7.0
			im.set_pixel(x, y, Color(CARTA.r * tono, CARTA.g * tono, CARTA.b * tono * 0.94, 1.0))
	return ImageTexture.create_from_image(im)


func _striscia(r: Rect2, a: float, quale: int) -> void:
	if quale >= _strisce.size():
		return
	var g := r.grow(8.0)
	_tela.draw_texture_rect(_strisce[quale], Rect2(g.position + Vector2(8, 10), g.size), false, Color(0, 0, 0, 0.55 * a))
	_tela.draw_texture_rect(_strisce[quale], g, false, Color(1, 1, 1, a))


## La carta finale: il motto com'era, la parola che cade, quella che la sostituisce; chi c'era.
func _disegna_carta(s: Vector2, u: float) -> void:
	var t := (_ora() - float(_carta.da)) / 1000.0
	var a := smoothstep(0.0, 1.2, t)
	var y := s.y * 0.40
	if String(_carta.come) == "gia":
		_riga(Vector2(s.x * 0.5, y), String(_carta.righe[0]), _titolo, int(52 * u), Color(1.0, 0.94, 0.84, a), 0)
		_riga(Vector2(s.x * 0.5, y + 70.0 * u), String(_carta.righe[1]), _titolo, int(30 * u), Color(CARTA, a), 0)
	else:
		var mis := int(60 * u)
		var pezzi := ["Tre regni, un giuramento, ", "nessuna", " risposta."]
		var nuova := "una"
		var cambia := smoothstep(2.2, 2.7, t)
		var l0 := _titolo.get_string_size(pezzi[0], HORIZONTAL_ALIGNMENT_LEFT, -1, mis).x
		var l1 := _titolo.get_string_size(pezzi[1], HORIZONTAL_ALIGNMENT_LEFT, -1, mis).x
		var l1b := _titolo.get_string_size(nuova, HORIZONTAL_ALIGNMENT_LEFT, -1, mis).x
		var l2 := _titolo.get_string_size(pezzi[2], HORIZONTAL_ALIGNMENT_LEFT, -1, mis).x
		var stretto := smoothstep(3.0, 3.8, t)
		var largo := lerpf(l1, l1b, stretto)
		var x := s.x * 0.5 - (l0 + largo + l2) * 0.5
		var c := Color(1.0, 0.94, 0.84, a)
		_tela.draw_string(_titolo, Vector2(x, y), pezzi[0], HORIZONTAL_ALIGNMENT_LEFT, -1, mis, c)
		_tela.draw_string(_titolo, Vector2(x + l0, y), pezzi[1], HORIZONTAL_ALIGNMENT_LEFT, -1, mis, Color(c, a * (1.0 - stretto)))
		if cambia > 0.0 and stretto < 1.0:                       # la riga rossa che la cancella
			_tela.draw_line(Vector2(x + l0 - 8.0 * u, y - mis * 0.26), Vector2(x + l0 - 8.0 * u + (l1 + 16.0 * u) * cambia, y - mis * 0.33), Color(ROSSO, 1.0 - stretto), 7.0 * u, true)
		_tela.draw_string(_titolo, Vector2(x + l0, y), nuova, HORIZONTAL_ALIGNMENT_LEFT, -1, mis, Color(1.0, 0.36, 0.26, smoothstep(3.4, 4.2, t)))
		_tela.draw_string(_titolo, Vector2(x + l0 + largo, y), pezzi[2], HORIZONTAL_ALIGNMENT_LEFT, -1, mis, c)
		_riga(Vector2(s.x * 0.5, y + 78.0 * u), String(_carta.righe[1]), _titolo, int(29 * u), Color(CARTA, smoothstep(4.4, 5.4, t)), 0)
	if not _chi.is_empty():
		_riga(Vector2(s.x * 0.5, y + 190.0 * u), ("Hanno risposto" if _chi.size() > 1 else "Ha risposto"), _titolo, int(22 * u), Color(CARTA, 0.7 * smoothstep(5.6, 6.6, t)), 0)
		_riga(Vector2(s.x * 0.5, y + 230.0 * u), ", ".join(_chi), _titolo, int(34 * u), Color(1.0, 0.94, 0.84, smoothstep(5.8, 6.8, t)), 0)


func _riga_nuda(base: Vector2, cosa: String, mis: int, colore: Color) -> void:
	var l := _titolo.get_string_size(cosa, HORIZONTAL_ALIGNMENT_LEFT, -1, mis).x
	_tela.draw_string(_titolo, base - Vector2(l * 0.5, 0), cosa, HORIZONTAL_ALIGNMENT_LEFT, -1, mis, colore)


## Una riga con l'ombra. `verso`: 0 centrata, -1 comincia lì. `fatti`: quante lettere si vedono già.
func _riga(pos: Vector2, cosa: String, f: Font, mis: int, colore: Color, verso := 0, fatti := 9999) -> void:
	if colore.a <= 0.003 or mis < 4:
		return
	var l := f.get_string_size(cosa, HORIZONTAL_ALIGNMENT_LEFT, -1, mis).x
	var p := pos - Vector2(l * 0.5 if verso == 0 else 0.0, 0)
	var ora := cosa.left(maxi(fatti, 0))
	_tela.draw_string_outline(f, p, ora, HORIZONTAL_ALIGNMENT_LEFT, -1, mis, maxi(6, int(mis * 0.16)), Color(0.02, 0.01, 0.01, 0.88 * colore.a))
	_tela.draw_string(f, p, ora, HORIZONTAL_ALIGNMENT_LEFT, -1, mis, colore)
