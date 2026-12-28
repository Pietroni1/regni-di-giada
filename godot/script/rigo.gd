class_name Rigo
extends Control
## Il rigo della Cadenza, sopra la barra rapida: la musica che chi gioca sta suonando con l'arma (cadenza.gd, note/cadenza.md).
## La nota vuota che arriva da destra è il colpo in volo: quando tocca il filo d'oro è il momento di premere la prossima tecnica. Premuta, si
## riempie e resta scritta dov'è caduta: si vede se si era in anticipo o in ritardo. Preciso è d'oro, a tempo d'avorio, tardi un'ombra; chi preme
## troppo presto fa cadere tutte le note dal rigo. Il finale a tempo chiude la frase con la doppia stanghetta.
## Si nasconde da sé quando non si combatte, e dalle impostazioni si può togliere: zampe attorno al nemico e suono dicono la stessa cosa.

const FILO := 330.0                       # dove sta il filo d'oro: al centro dello schermo
const LUNGO := 458.0                      # il rigo, da un capo all'altro
const MEZZO := 36.0                       # l'altezza della riga di mezzo
const RIGA := 8.0                         # fra una riga e l'altra
const CORRE := 0.23                       # punti al millisecondo della nota che arriva
const PASSO := 28.0                       # fra una nota scritta e l'altra
const POSTI := 9
## Quanto sta in alto ogni nota, in gradi della scala dal la3.
const GRADI := {"la3": 0, "si3": 1, "do4": 2, "re4": 3, "mi4": 4, "fa4": 5, "sol4": 6, "la4": 7, "si4": 8, "do5": 9, "re5": 10, "mi5": 11, "fa5": 12}
const AVORIO := Color(1.0, 0.96, 0.86)
const PIENO := Color(1.0, 0.82, 0.36)
const TARDI := Color(0.56, 0.63, 0.82)
const ROTTA := Color(1.0, 0.36, 0.30)
const ARGENTO := Color(0.74, 0.91, 1.0)   # le due note del contrattempo

var gioco                                 # Gioco
var _note: Array[Dictionary] = []         # scritte: { x, posto, y, come, fin, eta, vy, gira, via }
var _vista := 0.0                         # quanto si vede il rigo (0 = nascosto)
var _festa := 0.0                         # la frase si è appena chiusa
var _crepa := 0.0                         # si è appena inciampato
var _conta := 0
var _balzo := 0.0                         # il numero che cresce fa un saltello
var _ferma := -1.0                        # x a cui la nota in arrivo è stata presa (−1: sta ancora arrivando)


func _ready() -> void:
	size = Vector2(LUNGO + 110.0, 74.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	gioco.cadenza.nota.connect(_scrivi_nota)
	gioco.cadenza.spezzata.connect(_cadono)
	gioco.cadenza.frase_chiusa.connect(_chiudi)


func _process(dt: float) -> void:
	var c: Cadenza = gioco.cadenza
	var serve: bool = Impostazioni.rigo and (c.viva() or c.conta > 1 or _crepa > 0.05) and int(gioco.io.get("mounted", 0)) != 1
	_vista = move_toward(_vista, 1.0 if serve else 0.0, dt * (5.0 if serve else 1.6))
	visible = _vista > 0.01
	if not visible:
		_note.clear()
		return
	_festa = maxf(0.0, _festa - dt * 1.7)
	_crepa = maxf(0.0, _crepa - dt * 1.8)
	_balzo = maxf(0.0, _balzo - dt * 5.0)
	if c.conta != _conta:
		if c.conta > _conta:
			_balzo = 1.0
		_conta = c.conta
	for i in range(_note.size() - 1, -1, -1):
		var n := _note[i]
		n.eta += dt
		if n.vy != 0.0:                                 # cade dal rigo
			n.vy += 760.0 * dt
			n.y += n.vy * dt
			n.x += n.vx * dt
			n.gira += n.giro * dt
			if n.eta > 0.9:
				_note.remove_at(i)
			continue
		var meta: float = FILO - 66.0 - PASSO * int(n.posto) - (130.0 if n.via else 0.0)
		n.x = lerpf(n.x, meta, 1.0 - exp(-dt * (7.0 if n.eta > 0.10 else 1.5)))      # un attimo ferma dov'è stata presa, poi scorre via
		if n.via and n.eta > 0.8 or int(n.posto) >= POSTI + 1:
			_note.remove_at(i)
	queue_redraw()


## Una premuta: la nota resta scritta nel punto in cui è stata presa.
func _scrivi_nota(che: Dictionary) -> void:
	for n in _note:
		if n.vy == 0.0:
			n.posto += 1
	var x := clampf(FILO + gioco.cadenza.manca() * CORRE, FILO - 60.0, FILO + 126.0) if not String(che.come) in ["", "c"] else FILO
	_note.append({"x": x, "posto": 0, "y": 0.0, "nome": che.nome, "come": che.come, "fin": che.fin, "eta": 0.0, "vy": 0.0, "vx": 0.0, "gira": 0.0, "giro": 0.0, "via": false})
	if String(che.come) == "x":
		_cadono()


func _cadono() -> void:
	_crepa = 1.0
	for n in _note:
		if n.vy == 0.0:
			n.vy = randf_range(-150.0, -40.0)
			n.vx = randf_range(-46.0, 34.0)
			n.giro = randf_range(-7.0, 7.0)
			n.eta = 0.0


func _chiudi(_quante: int) -> void:
	_festa = 1.0
	for n in _note:
		if n.vy == 0.0:
			n.via = true
			n.eta = 0.0


func _alta(nome: String) -> float:
	return MEZZO - (float(GRADI.get(nome, 5)) - 5.0) * RIGA * 0.5


func _draw() -> void:
	var c: Cadenza = gioco.cadenza
	var rid := get_canvas_item()
	var a := _vista
	var trema := Vector2(sin(_crepa * 60.0) * 5.0 * _crepa, 0.0)
	draw_set_transform(trema)
	Stile.d_ombra(rid, Rect2(24, MEZZO - 15, LUNGO - 48, 30), 26.0, Color(0.0, 0.0, 0.03, 0.40 * a))
	# le cinque righe
	var filo := AVORIO.lerp(PIENO, _festa).lerp(ROTTA, _crepa * 0.8)
	for i in range(5):
		var y := MEZZO + (i - 2) * RIGA
		var rotto := _crepa * 3.0 * sin(i * 2.3 + _crepa * 20.0)
		var pts := PackedVector2Array([Vector2(0, y), Vector2(70, y + rotto), Vector2(FILO, y - rotto), Vector2(LUNGO, y)])
		Stile.d_linea_sfumata(rid, pts, PackedColorArray([Color(0, 0, 0.02, 0.0), Color(0, 0, 0.02, 0.5 * a), Color(0, 0, 0.02, 0.5 * a), Color(0, 0, 0.02, 0.0)]), 3.2)
		Stile.d_linea_sfumata(rid, pts, PackedColorArray([Color(filo, 0.0), Color(filo, (0.42 + 0.5 * _festa) * a), Color(filo, (0.50 + 0.5 * _festa) * a), Color(filo, 0.0)]), 1.1)
	# il momento giusto: la fascia d'oro attorno al filo, più accesa dove si è precisi
	var C: Dictionary = c.C
	var arriva: bool = not c.b.is_empty() and c.premuta == "" and c.viva()
	var prima := float(c.b.get("prima", C.prima)) * CORRE
	var dopo := float(C.dopo) * CORRE
	var forte := (0.30 if arriva else 0.12) * a
	var su := MEZZO - 22.0
	var giu := MEZZO + 22.0
	for q in [[FILO - dopo, FILO + prima, forte], [FILO - float(C.precisoDopo) * CORRE, FILO + float(C.precisoPrima) * CORRE, forte * 1.5]]:
		var m: float = (q[0] + q[1]) * 0.5
		RenderingServer.canvas_item_add_polygon(rid, PackedVector2Array([Vector2(q[0], su), Vector2(m, su), Vector2(q[1], su), Vector2(q[1], giu), Vector2(m, giu), Vector2(q[0], giu)]),
				PackedColorArray([Color(PIENO, 0.0), Color(PIENO, q[2]), Color(PIENO, 0.0), Color(PIENO, 0.0), Color(PIENO, q[2]), Color(PIENO, 0.0)]))
	draw_line(Vector2(FILO, su - 3.0), Vector2(FILO, giu + 3.0), Color(0, 0, 0.02, 0.6 * a), 4.0, true)
	draw_line(Vector2(FILO, su - 3.0), Vector2(FILO, giu + 3.0), Color(PIENO.lerp(Color.WHITE, c.colpo), 0.95 * a), 1.8 + c.colpo * 2.0, true)
	for y in [su - 4.0, giu + 4.0]:
		draw_colored_polygon(Stile.d_rombo(Vector2(FILO, y), 4.0 + 2.0 * c.colpo, 4.0 + 2.0 * c.colpo), Color(PIENO.lerp(Color.WHITE, c.colpo), a))
	# la chiave: il segno della classe
	Emblemi.disegna(self, String(gioco.classe), Rect2(6, MEZZO - 17, 34, 34), Color(Emblemi.LUCE, a), Color(Emblemi.MEZZO, a), Color(Emblemi.BUIO, a))
	# la nota che arriva
	if arriva:
		var m: float = c.manca()
		var x := FILO + m * CORRE
		if x < LUNGO - 6.0 and m > -float(C.dopo) * 1.25:
			var vicina := clampf(1.0 - absf(m) / 260.0, 0.0, 1.0)
			var svanisce := clampf((LUNGO - x) / 40.0, 0.0, 1.0) * clampf((m + float(C.dopo) * 1.25) / 90.0, 0.0, 1.0) * a
			_nota(Vector2(x, _alta(c.nome_nota(false))), 1.0 + 0.18 * vicina, AVORIO.lerp(PIENO, vicina), svanisce, false, 0.0, false)
	# le note scritte
	for n in _note:
		var q := String(n.come)
		var col: Color = {"p": PIENO, "t": AVORIO, "x": ROTTA, "c": ARGENTO}.get(q, TARDI)
		var forza := a
		if n.vy != 0.0:
			forza *= clampf(1.0 - n.eta / 0.8, 0.0, 1.0)
			col = col.lerp(ROTTA, 0.6)
		else:
			forza *= clampf((float(n.x) - 26.0) / 60.0, 0.0, 1.0)
			if n.via:
				forza *= clampf(1.0 - (n.eta - 0.25) / 0.5, 0.0, 1.0)
		var grande := (1.25 if n.fin else 1.0) * (1.0 + 0.55 * maxf(0.0, 1.0 - n.eta / 0.16))
		if q in ["p", "t", "c"] and n.vy == 0.0:
			var alone := (0.28 if q == "t" else 0.55) * (0.45 + 0.55 * maxf(0.0, 1.0 - n.eta / 0.5) + 0.6 * (_festa if n.via else 0.0))
			for k in range(3):
				draw_circle(Vector2(n.x, _alta(n.nome) + n.y), 17.0 - k * 4.0, Color(ARGENTO if q == "c" else PIENO, 0.16 * alone * forza), true, -1.0, true)
		_nota(Vector2(n.x, _alta(n.nome) + n.y), grande * (0.8 if q in ["l", "q", ""] else 1.0), col, forza, q in ["p", "t", "x", "c"], n.gira, n.fin)
	# la frase è chiusa: la doppia stanghetta
	if _festa > 0.0:
		var x := FILO - 34.0
		draw_line(Vector2(x, MEZZO - RIGA * 2), Vector2(x, MEZZO + RIGA * 2), Color(PIENO, _festa * a), 1.6, true)
		draw_line(Vector2(x + 6, MEZZO - RIGA * 2), Vector2(x + 6, MEZZO + RIGA * 2), Color(PIENO, _festa * a), 4.0, true)
	# quante di fila
	if _conta > 1:
		var t := clampf(_conta / 40.0, 0.0, 1.0)
		var col := AVORIO.lerp(PIENO, clampf(_conta / 12.0, 0.0, 1.0)).lerp(Color(1.0, 0.52, 0.20), clampf((t - 0.3) / 0.7, 0.0, 1.0))
		var mis := 30 + int(7.0 * _balzo) + int(6.0 * t)
		Pezzi.scrivi(self, Vector2(LUNGO + 14.0, MEZZO + 6.0 + mis * 0.12), "×%d" % _conta, mis, Color(col, a), -1, Stile.titoli(), 7)
		Pezzi.scrivi(self, Vector2(LUNGO + 16.0, MEZZO + 27.0), "Cadenza", 15, Color(Stile.TESTO_2, 0.95 * a), -1)
	draw_set_transform(Vector2.ZERO)


## Una nota: la testa inclinata e il gambo. `piena` falso = solo il contorno.
func _nota(p: Vector2, grande: float, col: Color, forza: float, piena: bool, gira: float, finale: bool) -> void:
	if forza <= 0.01:
		return
	var testa := PackedVector2Array()
	for i in range(18):
		var v := Vector2(cos(TAU * i / 18.0) * 7.2, sin(TAU * i / 18.0) * 5.1).rotated(-0.38 + gira) * grande
		testa.append(p + v)
	var su := Vector2(6.0, -2.0).rotated(gira) * grande
	var cima := su + Vector2(0.0, -23.0).rotated(gira) * grande
	draw_line(p + su, p + cima, Color(0, 0, 0.02, 0.55 * forza), 4.0, true)
	draw_line(p + su, p + cima, Color(col, forza), 1.7 * grande, true)
	if finale:                                       # il colpo finale ha la bandiera
		var b := PackedVector2Array([p + cima, p + cima + Vector2(9.0, 8.0).rotated(gira) * grande, p + cima + Vector2(7.0, 17.0).rotated(gira) * grande, p + cima + Vector2(0.0, 9.0).rotated(gira) * grande])
		draw_colored_polygon(b, Color(col, forza))
	var orlo := PackedVector2Array(testa)
	orlo.append(testa[0])
	draw_polyline(orlo, Color(0, 0, 0.02, 0.6 * forza), 4.4, true)
	if piena:
		draw_colored_polygon(testa, Color(col, forza))
		draw_polyline(orlo, Color(col.lightened(0.5), 0.9 * forza), 1.0, true)
	else:
		draw_colored_polygon(testa, Color(0.03, 0.04, 0.10, 0.65 * forza))
		draw_polyline(orlo, Color(col, forza), 2.0, true)
