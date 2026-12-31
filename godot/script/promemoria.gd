class_name Promemoria
extends Control
## Le missioni aperte, sotto la minimappa: titolo, quanto manca e da che parte, obiettivi col conto. Appena un obiettivo va
## avanti la sua riga si accende. Un clic su una missione apre il diario su quella. Dentro una Prova non c'è.

const LARGA := 292.0
const RIENTRO := 21.0                  # lo spazio dei rombi, sul bordo destro
const TITOLO := 18
const CORPO := 15

var gioco                              # Gioco
var missioni                           # Missioni
var _voci: Array = []                  # [{ id, ti, g, ok, righe: [[testo, conto, fatta]], p: Vector2 | null, y, h, dove, ang }]
var _note: Array = []                  # righe in fondo: [testo, colore]
var _lampi := {}                       # id → quanto resta della luce (1 → 0)
var _sopra := -1
var _t := 0.0
var _larga := 0.0                      # la riga più lunga: l'ombra è larga quanto serve
var _posto := 9999.0                   # quanto spazio c'è fino al menu, o ai danni quando ci sono
var _viste := 0                        # quante missioni ci stanno, e quali righe in fondo
var _sotto: Array = []
var _resto := 0                        # le missioni aperte oltre le cinque che si mostrano


func _init() -> void:
	custom_minimum_size = Vector2(LARGA, 0)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_PASS
	mouse_exited.connect(func() -> void:
		_sopra = -1
		queue_redraw())


## Solo i titoli e gli obiettivi prendono il clic: il resto è mondo.
func _has_point(p: Vector2) -> bool:
	return _quale(p) >= 0


func _quale(p: Vector2) -> int:
	if p.x < 0.0 or p.x > size.x:
		return -1
	for i in range(_viste):
		if p.y >= _voci[i].y and p.y < _voci[i].y + _voci[i].h:
			return i
	return -1


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseMotion:
		var q := _quale(ev.position)
		if q != _sopra:
			_sopra = q
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			queue_redraw()
	elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and _quale(ev.position) >= 0:
		var id: String = _voci[_quale(ev.position)].id
		if id == "segno":
			gioco.mappa.mostra(gioco.mappa.segno)
		else:
			missioni.diario.mostra_missione(id)
		accept_event()


## Il posto occupato davvero dalle scritte (il riquadro è largo quanto la riga più lunga che ci può stare).
func scritto() -> Rect2:
	return Rect2(position + Vector2(LARGA - RIENTRO - _larga, 0.0), Vector2(_larga + RIENTRO, size.y))


## Un obiettivo è andato avanti: la missione si accende per un paio di secondi.
func lampo(id: String) -> void:
	_lampi[id] = 1.0


func aggiorna() -> void:
	_voci.clear()
	_note.clear()
	var f := ThemeDB.fallback_font
	var ampia := LARGA - RIENTRO
	for v in missioni.aperte().slice(0, 5):
		var ok := int(v.get("ok", 0)) == 1
		var righe: Array = []
		if ok:
			for r in _a_capo("Torna " + Missioni.da(String(v.get("a", ""))), ampia, f):
				righe.append([r, "", true])
		else:
			for o in v.get("ob", []):
				var fatta := int(o.p) >= int(o.n)
				var conto := "%d/%d" % [int(o.p), int(o.n)] if int(o.n) > 1 else ""
				var pezzi := _a_capo(String(o.t), ampia - (Pezzi.larga(conto, CORPO) + 8.0 if conto != "" else 0.0) - (18.0 if fatta else 0.0), f)
				for i in range(pezzi.size()):
					righe.append([pezzi[i], conto if i == pezzi.size() - 1 else "", fatta])
		var d = v.get("dove")
		_voci.append({"id": String(v.id), "ti": String(v.ti), "g": int(v.get("g", 0)), "ok": ok, "righe": righe, "p": Vector2(float(d.x), float(d.z)) if d is Dictionary else null,
				"y": 0.0, "h": 0.0, "dove": "", "ang": 0.0})
	if gioco.mappa != null and gioco.mappa.segno != null:
		_voci.append({"id": "segno", "ti": "Il tuo segno", "g": 2, "ok": false, "righe": [], "p": gioco.mappa.segno, "y": 0.0, "h": 0.0, "dove": "", "ang": 0.0})
	var stato: Dictionary = missioni.stato
	_resto = maxi(0, (stato.get("a", []) as Array).size() - 5)
	if _resto > 0:
		_note.append(["…e un'altra nel diario" if _resto == 1 else "…e altre %d nel diario" % _resto, Stile.TESTO_2])
	var pross = stato.get("pross")
	if pross is Dictionary:
		if int(pross.get("ok", 0)) == 1:
			_note.append(["%s ha una missione per te" % Missioni.chi(String(pross.da)), Missioni.ORO])
		else:
			_note.append(["La storia riprende al livello %d" % int(pross.liv), Stile.TESTO_2])
	var gg = stato.get("gg")
	if gg is Dictionary and int(gg.get("libere", 0)) > 0:
		var n := int(gg.libere)
		_note.append(["Un incarico del giorno da prendere" if n == 1 else "%d incarichi del giorno da prendere" % n, Stile.TESTO_2])
	if Cofani.da_aprire(gioco.cofani):
		_note.append(["Un cofano da aprire dal Custode Yun", Missioni.ORO])
	_misura()


static func _a_capo(cosa: String, largo: float, f: Font) -> Array:
	var out: Array = []
	var riga := ""
	for p in cosa.split(" "):
		var prova := p if riga == "" else riga + " " + p
		if riga != "" and f.get_string_size(prova, HORIZONTAL_ALIGNMENT_LEFT, -1, CORPO).x > largo:
			out.append(riga)
			riga = p
		else:
			riga = prova
	out.append(riga)
	return out


## Dove sta ogni riga. Il nome di una mappa lontana prende una riga sua, i metri stanno accanto al titolo.
## Con poco spazio vanno via prima le righe in fondo, poi le missioni dall'ultima: al loro posto una riga dice quante ne restano nel diario.
func _misura() -> void:
	_sotto = _note.duplicate()
	_viste = _voci.size()
	var y := _incolonna()
	while y + _sotto.size() * 20.0 + 4.0 > _posto and (not _sotto.is_empty() or _viste > 1):
		if not _sotto.is_empty() and _viste == _voci.size():
			var k := _sotto.size() - 1                    # quelle d'oro (qualcosa da prendere) restano più a lungo
			while k > 0 and _sotto[k][1] == Missioni.ORO:
				k -= 1
			_sotto.remove_at(k)
			continue
		_viste -= 1
		y = _incolonna()
		var n := _voci.size() - _viste + _resto
		_sotto = [["…e un'altra nel diario" if n == 1 else "…e altre %d nel diario" % n, Stile.TESTO_2]]
		if _viste == 1:
			break
	for n in _sotto:
		_larga = maxf(_larga, Pezzi.larga(n[0], CORPO))
		y += 20.0
	size = Vector2(LARGA, y + 4.0)
	visible = not (_voci.is_empty() and _note.is_empty())
	queue_redraw()


func _incolonna() -> float:
	var y := 0.0
	_larga = 0.0
	for i in range(_viste):
		var v: Dictionary = _voci[i]
		v.y = y
		var h := 24.0
		_larga = maxf(_larga, Pezzi.larga(v.ti, TITOLO, Stile.titoli()) + (62.0 if v.dove != "" else 0.0))
		for r in v.righe:
			_larga = maxf(_larga, Pezzi.larga(r[0], CORPO) + (Pezzi.larga(r[1], CORPO) + 8.0 if r[1] != "" else 0.0))
			h += 19.0
		if v.dove != "" and not String(v.dove).ends_with(" m"):
			_larga = maxf(_larga, Pezzi.larga(v.dove, CORPO))
			h += 19.0
		v.h = h + 8.0
		y += v.h
	return y


func _process(dt: float) -> void:
	if gioco == null or gioco.me == null or gioco.hud == null:
		return
	# nelle Prove e nell'Arena si guarda altro
	var in_prova: bool = gioco._dentro or not (gioco.prova as Dictionary).is_empty() or (gioco.viaggi != null and gioco.viaggi.riquadro_arena.visible)
	modulate.a = 0.0 if in_prova else 1.0
	if in_prova:
		return
	# il suo posto: sotto la minimappa e sotto i riquadri della Prova e dell'arena, se ci sono
	var hud = gioco.hud
	var y: float = hud.minimappa.position.y + hud.minimappa.fondo() + 8.0
	if gioco.viaggi != null and gioco.viaggi.riquadro_arena.visible:
		y += gioco.viaggi.riquadro_arena.size.y + 8.0
	position = Vector2(hud.radice.size.x - LARGA - Hud.BORDO, y)
	var posto: float = hud.menu.position.y - 8.0 - y
	if gioco.contatore != null and gioco.contatore.visible and gioco.contatore.modulate.a > 0.0:
		posto -= Contatore.MINIMO + 16.0
	if absf(posto - _posto) > 1.0:
		_posto = posto
		_misura()
	for id in _lampi.keys():
		_lampi[id] = float(_lampi[id]) - dt / 2.4
		if _lampi[id] <= 0.0:
			_lampi.erase(id)
		queue_redraw()
	# quanto manca e da che parte, cinque volte al secondo
	_t -= dt
	if _t > 0.0:
		return
	_t = 0.2
	var rimisura := false
	for v in _voci:
		if v.p == null:
			continue
		var d: String = missioni.quanto_manca(v.p)
		var verso: Vector2 = missioni.verso(v.p)
		var a := wrapf(PI - (atan2(verso.x, verso.y) - float(gioco.yaw)), -PI, PI)        # 0 = davanti a chi guarda, in senso orario
		if d != v.dove:
			rimisura = rimisura or d.ends_with(" m") != String(v.dove).ends_with(" m") or v.dove == ""
			v.dove = d
			queue_redraw()
		if absf(wrapf(a - float(v.ang), -PI, PI)) > 0.07:
			v.ang = a
			queue_redraw()
	if rimisura:
		_misura()


func _draw() -> void:
	var rid := get_canvas_item()
	# l'ombra dietro alle scritte: piena sul bordo dello schermo, svanisce verso il centro, sopra e sotto
	var x0 := LARGA + Hud.BORDO - _larga - RIENTRO - 74.0
	var x1 := LARGA + Hud.BORDO
	Pezzi.ombra_destra(self, Rect2(x0 + 70.0, 0.0, x1 - x0 - 70.0, size.y))
	var dx := LARGA - RIENTRO
	for i in range(_viste):
		var v: Dictionary = _voci[i]
		var y: float = v.y
		var col: Color = Missioni.VERDE if v.ok else [Missioni.ORO, Color(0.93, 0.86, 0.70), Stile.LUNA][v.g]
		var luce := float(_lampi.get(v.id, 0.0))
		if luce > 0.0:                                    # la luce di un passo avanti
			var a := luce * 0.30
			RenderingServer.canvas_item_add_triangle_array(rid, PackedInt32Array([0, 1, 2, 0, 2, 3]),
					PackedVector2Array([Vector2(x0 + 30.0, y - 2.0), Vector2(x1, y - 2.0), Vector2(x1, y + v.h - 6.0), Vector2(x0 + 30.0, y + v.h - 6.0)]), PackedColorArray([Color(col, 0.0), Color(col, a), Color(col, a), Color(col, 0.0)]))
		if v.g == 2:
			MappaGrande.bandierina(self, Vector2(LARGA - 11.0, y + 20.0), 0.66)
		else:
			Missioni.rombo(self, Vector2(LARGA - 6.0, y + 12.0), 5.4, col, v.g == 0)
		var l := Pezzi.scrivi(self, Vector2(dx, y + 18.0), v.ti, TITOLO, col.lightened(0.45) if i == _sopra else col.lightened(0.10), 1, Stile.titoli(), 6)
		var lontano: String = v.dove
		if lontano.ends_with(" m"):
			var q := Pezzi.scrivi(self, Vector2(dx - l - 12.0, y + 17.0), lontano, CORPO, Stile.TESTO_2.lightened(0.3), 1)
			_punta(Vector2(dx - l - 12.0 - q - 13.0, y + 12.0), float(v.ang))
		y += 24.0
		for r in v.righe:
			var x := dx
			if r[1] != "":
				x -= Pezzi.scrivi(self, Vector2(x, y + 14.0), r[1], CORPO, Missioni.ORO.lightened(0.25) if not r[2] else Missioni.VERDE, 1) + 8.0
			var w := Pezzi.scrivi(self, Vector2(x, y + 14.0), r[0], CORPO, Missioni.VERDE if r[2] else Color(0.95, 0.95, 0.98), 1)
			if r[2] and not v.ok:                         # fatto: la spunta
				var c := Vector2(x - w - 13.0, y + 9.0)
				var s := PackedVector2Array([c + Vector2(-5, 0), c + Vector2(-1.2, 4.0), c + Vector2(5.5, -5.0)])
				draw_polyline(s, Color(0.006, 0.010, 0.036, 0.9), 5.0, true)
				draw_polyline(s, Missioni.VERDE, 2.2, true)
			y += 19.0
		if lontano != "" and not lontano.ends_with(" m"):
			Pezzi.scrivi(self, Vector2(dx, y + 14.0), lontano, CORPO, Stile.TESTO_2.lightened(0.2), 1)
	var yn := size.y - 4.0 - _sotto.size() * 20.0
	for n in _sotto:
		Pezzi.scrivi(self, Vector2(dx, yn + 14.0), n[0], CORPO, n[1], 1)
		yn += 20.0


## La punta che dice da che parte andare, rispetto a dove si guarda.
func _punta(c: Vector2, a: float) -> void:
	var d := Vector2(sin(a), -cos(a))
	var n := Vector2(d.y, -d.x)
	var pts := PackedVector2Array([c + d * 7.0, c - d * 5.0 + n * 5.0, c - d * 2.2, c - d * 5.0 - n * 5.0])
	var giro := PackedVector2Array(pts)
	giro.append(pts[0])
	draw_polyline(giro, Color(0.006, 0.010, 0.036, 0.9), 4.0, true)
	draw_colored_polygon(PackedVector2Array([pts[0], pts[1], pts[2]]), Stile.LUNA)
	draw_colored_polygon(PackedVector2Array([pts[0], pts[2], pts[3]]), Stile.LUNA.lightened(0.4))
