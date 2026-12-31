class_name Casella
extends Control
## La casella di un oggetto: borsa, equipaggiamento, deposito, scambio, fabbro. Si trascina, si clicca (sinistro sceglie,
## destro usa); passandoci sopra mostra la scheda dell'oggetto (`Oggetti.scheda`).
##   c.imposta(oggetto o null, scelta)      `azione`: funzione che dice che cosa fa il clic destro («Clic destro: indossa»)

signal sinistro(indice: int)
signal destro(indice: int)

const LATO := 52.0

var indice := 0
var voce = null
var scelta := false
var spazio := ""                       # per le caselle dell'equipaggiamento: weapon, head, body, feet
var finestre                           # Finestre: riceve ciò che si lascia cadere qui
var azione := Callable()
var ferma := false                     # solo da guardare (offerte dell'altro, premi): niente trascinamento
var _sopra := false


func _init(lato := LATO) -> void:
	custom_minimum_size = Vector2(lato, lato)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_entered.connect(func() -> void:
		_sopra = true
		if voce != null:
			Suoni.suona("ui_tocco")
		queue_redraw())
	mouse_exited.connect(func() -> void:
		_sopra = false
		queue_redraw())


func piena() -> bool:
	return voce is Dictionary and Dati.ITEMS.has(String(voce.id))


func imposta(v, selezionata := false) -> void:
	if v == voce and selezionata == scelta:
		return
	voce = v
	scelta = selezionata
	queue_redraw()


func _get_drag_data(_p: Vector2) -> Variant:
	if not piena() or ferma:
		return null
	var su := IconeOggetti.Vista.new(String(voce.id), 48.0, Oggetti.rarita(voce), int(voce.get("up", 0)))
	su.position = Vector2(-24, -24)
	var perno := Control.new()
	perno.add_child(su)
	set_drag_preview(perno)
	return {"tipo": "ogg", "i": indice, "id": voce.id, "eq": spazio}


func _can_drop_data(_p: Vector2, d: Variant) -> bool:
	return not ferma and d is Dictionary and String(d.get("tipo", "")) == "ogg"


func _drop_data(_p: Vector2, d: Variant) -> void:
	if finestre != null:
		finestre.rilascia(d, self)


func _get_tooltip(_p: Vector2) -> String:
	return " " if piena() else tooltip_text


func _make_custom_tooltip(cosa: String) -> Object:
	if not piena():
		return Stile.una_riga(cosa, 16, Stile.TESTO) if cosa.strip_edges() != "" else null
	return Oggetti.scheda(voce, String(azione.call()) if azione.is_valid() else "")


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		(sinistro if ev.button_index == MOUSE_BUTTON_LEFT else destro).emit(indice)
		accept_event()


func _draw() -> void:
	var rid := get_canvas_item()
	var r := Rect2(Vector2.ZERO, size)
	var p := Stile.d_smussi(r, 6.0)
	Stile.d_riempi(rid, p, Color(0.012, 0.018, 0.055, 0.94), Color(0.058, 0.074, 0.165, 0.94))
	if not piena():
		if spazio != "":
			_sagoma(r.get_center(), size.x * 0.30)
		Stile.d_linea(rid, Stile.d_smussi(r.grow(-0.5), 6.0), Stile.ORO_CHIARO if _sopra and spazio != "" else Color(0.50, 0.58, 0.85, 0.50 if _sopra else 0.26), 1.2, true)
		return
	var rar := Oggetti.rarita(voce)
	var col := IconeOggetti.colore_rarita(rar)
	if scelta:
		Stile.d_ombra(rid, r.grow(-2.0), 10.0, Color(1.0, 0.84, 0.42, 0.60))
	IconeOggetti.disegna(self, String(voce.id), r.grow(-2.5), false, rar, 0)
	if Oggetti.da_indossare(voce) and spazio == "" and not ferma:
		if Oggetti.impedimento(voce) != "":           # non lo si può indossare: velo rosso
			draw_rect(r.grow(-3.0), Color(0.42, 0.02, 0.05, 0.46))
		elif Oggetti.confronto(voce) > 0:             # meglio di quello che si indossa: una freccia verde
			var c := Vector2(size.x - 9.5, 10.5)
			var f := PackedVector2Array([c + Vector2(0, -6), c + Vector2(5.5, 1), c + Vector2(2, 1), c + Vector2(2, 6), c + Vector2(-2, 6), c + Vector2(-2, 1), c + Vector2(-5.5, 1)])
			var g := PackedVector2Array(f)
			g.append(f[0])
			draw_polyline(g, Color(0.0, 0.05, 0.02, 0.95), 3.0, true)
			Stile.d_riempi(rid, f, Color(0.72, 1.0, 0.70), Color(0.22, 0.78, 0.36))
	Pezzi.cornice_icona(self, r, Stile.ORO_CHIARO if scelta or _sopra else Color(col, 0.42 + 0.14 * rar), 6.0, 2.4 if scelta else (1.4 if rar == 0 else 1.8))
	if int(voce.get("up", 0)) > 0:
		var u := int(voce.up)
		Pezzi.scrivi(self, Vector2(5, 17), "+%d" % u, 15, Color(1.0, 0.90, 0.52) if u < 9 else (Color(1.0, 0.70, 0.38) if u < 15 else Color(1.0, 0.52, 0.42)), -1)
	if int(voce.get("n", 1)) > 1:
		Pezzi.scrivi(self, Vector2(size.x - 5.0, size.y - 5.5), str(int(voce.n)), 15, Color.WHITE, 1)


## Lo spazio vuoto dell'equipaggiamento: la sagoma di quello che ci va.
func _sagoma(c: Vector2, m: float) -> void:
	var col := Color(0.55, 0.62, 0.88, 0.30)
	var linee: Array = {
		"weapon": [[-0.75, 0.85, 0.72, -0.82], [-0.72, 0.30, -0.22, 0.80]],
		"head": [[-0.85, 0.45, -0.80, -0.10, -0.45, -0.62, 0.0, -0.80, 0.45, -0.62, 0.80, -0.10, 0.85, 0.45, 0.35, 0.45, 0.28, 0.10, -0.28, 0.10, -0.35, 0.45, -0.85, 0.45]],
		"body": [[-0.90, -0.62, -0.35, -0.85, 0.0, -0.58, 0.35, -0.85, 0.90, -0.62, 0.62, -0.02, 0.62, 0.85, -0.62, 0.85, -0.62, -0.02, -0.90, -0.62]],
		"feet": [[-0.45, -0.85, 0.18, -0.85, 0.18, 0.22, 0.88, 0.52, 0.88, 0.85, -0.45, 0.85, -0.45, -0.85]],
	}.get(spazio, [])
	for l: Array in linee:
		var pts := PackedVector2Array()
		for i in range(0, l.size(), 2):
			pts.append(c + Vector2(l[i], l[i + 1]) * m)
		draw_polyline(pts, col, 2.2, true)
