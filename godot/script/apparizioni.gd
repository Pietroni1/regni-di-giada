class_name Apparizioni
extends CanvasLayer
## I tre Esattori compaiono (messaggio `appare` del server, server/missioni.js): un battito di buio, poi il colosso è lì. La visuale si alza da sola a guardarlo, il resto dell'interfaccia
## si fa da parte, sotto scorrono le sue battute; quando ha finito se ne va. Lo vede solo chi è a quel punto della storia, e nessuno può colpirlo.
## Chi gioca resta padrone: può camminare, girare la visuale trascinando, saltare la scena con Esc. Se qualcuno lo ferisce la visuale torna subito a lui.
## Chi li ha battuti, ma a Tegata non ha ancora risposto, li ritrova ogni tramonto fuori dal villaggio, in piedi, che aspettano (`_al_tramonto`). Dopo il «No» restano le loro cose nel prato
## (relitti.gd); dopo il «Sì» sono in quattro, e il quarto ha la faccia di chi guarda.

const LONTANO := {"omote": 26.0, "nanashi": 37.0, "kotoba": 96.0}       # a quanti metri da chi gioca
const NOMI := {"omote": "Omote, l'Esattore dei Volti", "nanashi": "Nanashi, l'Esattrice dei Nomi", "kotoba": "Kotoba, l'Esattore delle Parole"}
const IGNOTI := {"omote": "Un signore in maschera", "nanashi": "Una dama molto gentile", "kotoba": "Una voce che hai già sentito"}      # prima di sapere come si chiamano
const TINTE := {"omote": Color(1.0, 0.50, 0.30), "nanashi": Color(0.62, 0.92, 0.62), "kotoba": Color(1.0, 0.72, 0.42)}
const SENZA_NOME := 300.0                # secondi: quanto resta via il nome che Nanashi sta copiando

var gioco: Gioco
var in_scena := false
var quanto := 0.0                        # 0…1: quanto la visuale guarda lui invece di chi gioca (la legge gioco.gd, `_visuale`)
var punto := Vector3.ZERO                # … e dove
var figure: Array[Esattori] = []
var _tela: Control
var _bande := 0.0
var _nero := 0.0
var _battuta := ""
var _chi_parla := ""
var _tinta := Color.WHITE
var _scritto := 0.0
var _salta := false
var _pericolo := false
var _vita := -1.0
var _giro := INF                         # dove deve girarsi la visuale
var _coda: Array = []
var _nome_vero := ""
var _senza_nome := 0.0
var _fuori: Array[Esattori] = []         # i tre al tramonto (o i quattro)
var _relitti: Relitti = null             # quello che ne resta per chi ha detto di no
var _conto := 0.0
var _titolo: Font
var _testo: Font


func _ready() -> void:
	layer = 20
	_titolo = load("res://font/titoli.woff2")
	_testo = load("res://font/testo.ttf")
	_tela = Control.new()
	_tela.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tela.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tela.draw.connect(_disegna)
	add_child(_tela)
	Rete.su("appare", _su_appare)


func _su_appare(m: Dictionary) -> void:
	_coda.append(m)
	if not in_scena:
		_prossima()


func _prossima() -> void:
	while not _coda.is_empty() and is_inside_tree():
		await _scena(_coda.pop_front())


# ------------------------------------------------------------------ dove
## Il posto da cui si vede meglio: davanti a chi guarda, se si può; altrimenti dove il terreno non lo copre e non ci sono case. Rende [punto a terra, verso].
func _posto(lontano: float, alta: float, scarto := 0.0) -> Array:
	var me := gioco.me
	var qui := Dati.suolo(me.x, me.z)
	var avanti := atan2(-sin(gioco.yaw), -cos(gioco.yaw)) + scarto
	var meglio := INF
	var scelto := [qui + Vector3(sin(avanti), 0, cos(avanti)) * lontano, avanti]
	for k in range(-9, 9):
		var a := avanti + k * TAU / 18.0
		var v := Vector3(sin(a), 0, cos(a))
		var p := qui + v * lontano
		var suolo := Dati.altezza(p.x, p.z)
		var copre := 0.0                                          # quanto sale il terreno prima di lui, visto da qui
		for i in range(1, 9):
			var q := qui + v * lontano * i / 9.0
			copre = maxf(copre, (Dati.altezza(q.x, q.z) - qui.y - 2.5) / (lontano * i / 9.0))
		var voto := absf(k) * 0.55 + maxf(0.0, copre * lontano - (suolo - qui.y)) / alta * 34.0 + absf(suolo - qui.y) * 0.12
		for kid in Dati.KINGDOMS:
			var c := Dati.nel_villaggio(kid, 0.0, 0.0)
			if Vector2(p.x, p.z).distance_to(c) < 46.0 + alta * 0.15:
				voto += 14.0
		if voto < meglio:
			meglio = voto
			scelto = [Vector3(p.x, clampf(suolo, qui.y - 5.0, qui.y + 4.0), p.z), a]
	return scelto


func _crea(chi: String, posto: Array) -> Esattori:
	var opz := {}
	if chi == "omote":
		var io: Entita = gioco.me
		var modello := io.corpo.modello if io.corpo != null and io.corpo.modello.begins_with("base_") else "base_uomo"
		opz["volto"] = {"modello": modello, "asp": io.info.asp if io.info.get("asp") is Dictionary else {}}
		var i := io.info.duplicate(true)
		i.merge({"id": -77, "n": "", "x": 0.0, "z": 0.0, "r": 0.0, "dead": 0, "sella": 0}, true)
		var c := Entita.da_info(i, false)
		c.process_mode = Node.PROCESS_MODE_DISABLED               # non cammina e non si posa sul terreno: pende dai fili
		opz["copia"] = c
	var e := Esattori.crea(chi, opz)
	e.position = posto[0]
	e.rotation.y = float(posto[1]) + PI
	gioco.add_child(e)
	return e


# ------------------------------------------------------------------ la scena
func _scena(m: Dictionary) -> void:
	if gioco == null or gioco.me == null or gioco._dentro:
		return
	in_scena = true
	_salta = false
	_pericolo = false
	_vita = gioco.me.hp
	var chi := String(m.get("chi", "omote"))
	var tutti := chi == "tutti"
	# il buio: dura mezzo secondo, e intanto il colosso si prepara (la prima volta la scheda video ha da fare)
	_suono("prima", chi)
	var t := create_tween()
	t.tween_property(self, "_nero", 1.0, 0.32)
	t.parallel().tween_property(self, "_bande", 1.0, 0.32)
	await t.finished
	if gioco.me == null:
		return _chiudi()
	var principale := "kotoba" if tutti else chi
	var posto := _posto(float(LONTANO[principale]), float(Esattori.ALTE[principale]))
	figure = [_crea(principale, posto)]
	if tutti:
		for lato: Array in [["omote", -0.50, 40.0], ["nanashi", 0.50, 50.0]]:
			var a := float(posto[1]) - float(lato[1])
			var p := Dati.suolo(gioco.me.x, gioco.me.z) + Vector3(sin(a), 0, cos(a)) * float(lato[2])
			figure.append(_crea(lato[0], [Vector3(p.x, clampf(Dati.altezza(p.x, p.z), posto[0].y - 4.0, posto[0].y + 5.0), p.z), a]))
	for e in figure:
		e.rintocco.connect(func() -> void: gioco.fx.scuoti(0.9))
		e.comparsa = 0.02
	punto = (posto[0] as Vector3) + Vector3(0, float({"omote": 11.0, "nanashi": 14.5, "kotoba": 33.0}[principale]), 0)
	_giro = atan2(-sin(float(posto[1])), -cos(float(posto[1])))
	quanto = 1.0
	gioco.yaw = _giro
	for i in range(4):
		await get_tree().process_frame
	for e in figure:
		e.entra(3.0)
	_suono("entra", chi)
	t = create_tween()
	t.tween_property(self, "_nero", 0.0, 0.7)
	await _aspetta(3.4)
	if chi == "kotoba" or tutti:
		figure[0].batti()
		_suono("rintocco", "kotoba")
		await _aspetta(2.2)
	elif chi == "omote":
		# la mano passa sul volto: due, tre facce, e l'ultima è quella di chi guarda
		for k in range(3):
			if _salta:
				break
			figure[0].cambia_faccia(1 + (k * 2 + randi() % 2) % 5)
			_suono("faccia", "omote")
			await _aspetta(0.55)
		figure[0].cambia_faccia(0)
		_suono("faccia", "omote")
		await _aspetta(1.0)
	if String(m.get("modo", "")) == "nome":
		_togli_nome()
	for b: Array in m.get("b", []):
		if _salta:
			break
		var parla := String(b[2]) if b.size() > 2 else chi
		_chi_parla = String((NOMI if parla in (m.get("noti", NOMI.keys()) as Array) else IGNOTI).get(parla, parla if parla != "tutti" else ""))
		_tinta = TINTE.get(parla, Color(0.80, 0.92, 1.0))
		_battuta = String(b[0])
		_scritto = 0.0
		for e in figure:
			if e.chi == parla or not tutti:
				e.parla(float(b[1]))
		_suono("voce", parla)
		await _aspetta(float(b[1]))
		_battuta = ""
		await _aspetta(0.35)
	if (m.get("b", []) as Array).is_empty():
		await _aspetta(3.6)                                   # non dice niente: basta guardarlo
	_battuta = ""
	if chi == "kotoba" or tutti:
		figure[0].batti()
		_suono("rintocco", "kotoba")
	for e in figure:
		if is_instance_valid(e):
			e.esci(1.2 if _salta else 2.6)
	_suono("via", chi)
	await _aspetta(1.3)
	_chiudi()
	await get_tree().create_timer(1.4).timeout


func _chiudi() -> void:
	figure.clear()
	in_scena = false
	_battuta = ""
	_giro = INF
	var t := create_tween()
	t.tween_property(self, "_bande", 0.0, 0.6)
	t.parallel().tween_property(self, "_nero", 0.0, 0.3)


func _aspetta(secondi: float) -> void:
	var t := 0.0
	while t < secondi and not _salta and is_inside_tree():
		await get_tree().process_frame
		t += get_process_delta_time()


func _unhandled_input(ev: InputEvent) -> void:
	if in_scena and ev is InputEventKey and ev.pressed and (ev as InputEventKey).keycode == KEY_ESCAPE:
		_salta = true
		get_viewport().set_input_as_handled()


func _process(dt: float) -> void:
	if gioco == null or gioco.me == null:
		return
	var guarda := in_scena and not _pericolo and not figure.is_empty()
	quanto = move_toward(quanto, 1.0 if guarda else 0.0, dt * (0.9 if guarda else (2.4 if _pericolo else 0.8)))
	if in_scena:
		var qui := Dati.suolo(gioco.me.x, gioco.me.z) + Vector3(0, 1.6, 0)
		for e in figure:
			if is_instance_valid(e):
				e.guarda = qui
		if gioco.me.hp < _vita - 0.5:
			_pericolo = true                                      # lo stanno colpendo: prima la pelle, poi la storia
		_vita = gioco.me.hp
	gioco.hud.radice.modulate.a = 1.0 if _pericolo else 1.0 - 0.94 * smoothstep(0.0, 0.8, _bande)
	_scritto += dt * 30.0
	if _senza_nome > 0.0:
		_senza_nome -= dt
		if gioco.me.nome != "":
			_nome_vero = gioco.me.nome
			gioco.me.nome = ""
		if _senza_nome <= 0.0:
			gioco.me.nome = _nome_vero
			gioco.hud.riga_chat("Il tuo nome è tornato. Un po' stropicciato, ma è il tuo.", TINTE.nanashi)
	_conto -= dt
	if _conto <= 0.0:
		_conto = 1.5
		_al_tramonto()
	_tela.queue_redraw()


## Nanashi l'ha letto sopra la testa, e se lo tiene il tempo di copiarlo.
func _togli_nome() -> void:
	_senza_nome = SENZA_NOME
	gioco.hud.riga_chat("Sopra la testa non hai più niente. Nanashi sta copiando il tuo nome.", TINTE.nanashi)


# ------------------------------------------------------------------ dopo la fine: chi c'è fuori dalla porta
func _al_tramonto() -> void:
	var stato: Dictionary = gioco.missioni.stato if gioco.missioni != null else {}
	var come := String(stato.get("fuori", ""))          # 'tre' aspettano ancora · 'no' · 'si' · '' non è ancora ora (server/missioni.js)
	var ora := gioco.cielo.ora() if gioco.cielo != null else 12.0
	var kid := ""
	for k in Dati.KINGDOMS:
		if Dati.nel_villaggio(k, 0.0, 0.0).distance_to(Vector2(gioco.me.x, gioco.me.z)) < 95.0:
			kid = k
	var vuole := kid if come == "no" and not gioco._dentro else ""
	if _relitti != null and _relitti.kid != vuole:
		_relitti.queue_free()
		_relitti = null
	if _relitti == null and vuole != "":
		_relitti = Relitti.crea(gioco, vuole)
	var ci_sono := come in ["tre", "si"] and kid != "" and not in_scena and not gioco._dentro and ora >= 18.0 and ora < 20.4
	if ci_sono and _fuori.is_empty():
		var c := Dati.nel_villaggio(kid, 0.0, 0.0)
		var porta := Dati.nel_villaggio(kid, 0.0, 34.0) - c
		var base := atan2(porta.x, porta.y)
		var chi := [["kotoba", 0.0, 205.0], ["omote", -0.26, 128.0], ["nanashi", 0.24, 140.0]]
		if come == "si":
			chi[0][1] = 0.05                                    # fanno posto: sta fra il maggiore e Omote, e abbastanza lontano da vederlo intero dalla porta (è alto trentasei metri)
			chi.append(["tegata", -0.115, 152.0])
		for q: Array in chi:
			var a := base + float(q[1])
			var p := Vector3(c.x + sin(a) * float(q[2]), 0, c.y + cos(a) * float(q[2]))
			p.y = Dati.altezza(p.x, p.z)
			var e: Esattori = _crea(q[0], [p, a]) if q[0] != "tegata" else _il_quarto(p, a)
			e.guarda = Vector3(c.x, p.y + 2.0, c.y)
			e.entra(14.0)
			_fuori.append(e)
	elif not ci_sono and not _fuori.is_empty():
		for e in _fuori:
			if is_instance_valid(e):
				e.esci(10.0)
		_fuori.clear()


## Il garante: la figura di chi gioca, di carta scritta, in piedi con gli altri. Niente luna, niente tempesta di fogli: aspetta e basta.
func _il_quarto(p: Vector3, a: float) -> Esattori:
	var i: Dictionary = gioco.me.info.duplicate(true)
	i.merge({"id": -77, "n": "", "x": 0.0, "z": 0.0, "r": 0.0, "dead": 0, "sella": 0}, true)
	var e := Tegata.fai(i)
	e.opz["quieto"] = true
	e.position = p + Vector3(0, 1.0, 0)
	e.rotation.y = a + PI
	gioco.add_child(e)
	e.fase(2, true)
	e.fuori_del_tutto()
	return e


# ------------------------------------------------------------------ suoni
func _suono(quando: String, chi: String) -> void:
	var di := "kotoba" if chi == "tutti" else chi
	match quando:
		"prima": Suoni.suona("esattore_buio", -3.0)
		"entra": Suoni.suona("esattore_" + di, -1.0)
		"rintocco": Suoni.suona("esattore_rintocco", 0.0)
		"faccia": Suoni.suona("esattore_faccia", -5.0, randf_range(0.92, 1.10))
		"voce": Suoni.suona("esattore_voce", -9.0, {"omote": 1.12, "nanashi": 1.0, "kotoba": 0.62}.get(di, 0.8))
		"via": Suoni.suona("esattore_buio", -8.0, 0.8)


# ------------------------------------------------------------------ bande, buio e battute
func _disegna() -> void:
	var s := _tela.size
	if _bande > 0.0:
		var h := s.y * 0.125 * smoothstep(0.0, 1.0, _bande)
		_tela.draw_rect(Rect2(0, 0, s.x, h), Color.BLACK)
		_tela.draw_rect(Rect2(0, s.y - h, s.x, h), Color.BLACK)
	if _nero > 0.0:
		_tela.draw_rect(Rect2(Vector2.ZERO, s), Color(0, 0, 0, _nero))
	if _battuta == "":
		return
	var u := s.y / 1080.0
	var mis := int(40.0 * u)
	var largo := s.x * 0.66
	var righe := _a_capo(_battuta, mis, largo)
	var y := s.y * 0.962 - (righe.size() - 1) * mis * 1.28          # dentro la banda nera: non copre né lui né chi gioca
	var via := clampf(_scritto / 8.0, 0.0, 1.0)
	if _chi_parla != "":
		_riga(Vector2(s.x * 0.5, y - mis * 1.32), _chi_parla, _titolo, int(23.0 * u), Color(_tinta, 0.85 * via))
	var fatti := int(_scritto)
	for r: String in righe:
		_riga(Vector2(s.x * 0.5, y), r, _testo, mis, Color(1.0, 0.97, 0.92, via), fatti)
		fatti -= r.length()
		y += mis * 1.28


func _a_capo(cosa: String, mis: int, largo: float) -> Array[String]:
	var righe: Array[String] = [""]
	for p in cosa.split(" "):
		var prova := (righe[-1] + " " + p).strip_edges()
		if _testo.get_string_size(prova, HORIZONTAL_ALIGNMENT_LEFT, -1, mis).x > largo:
			righe.append(p)
		else:
			righe[-1] = prova
	return righe


## Una riga centrata, con l'ombra; `fatti` = quante lettere si vedono già.
func _riga(pos: Vector2, cosa: String, f: Font, mis: int, colore: Color, fatti := 9999) -> void:
	var l := f.get_string_size(cosa, HORIZONTAL_ALIGNMENT_LEFT, -1, mis).x
	var p := pos - Vector2(l * 0.5, 0)
	var ora := cosa.left(maxi(fatti, 0))
	_tela.draw_string_outline(f, p, ora, HORIZONTAL_ALIGNMENT_LEFT, -1, mis, maxi(4, int(mis * 0.24)), Color(0, 0, 0, 0.75 * colore.a))
	_tela.draw_string(f, p, ora, HORIZONTAL_ALIGNMENT_LEFT, -1, mis, colore)

