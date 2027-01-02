class_name Emblemi
extends RefCounted
## Gli emblemi dell'interfaccia, disegnati da codice in oro a due toni: le classi, i regni, le voci delle schermate
## d'accesso e l'anello di luna (il segno del gioco: un cerchio di giada spezzato in alto con la luna dentro).
##   Emblemi.disegna(self, "lama", Rect2(0, 0, 64, 64))              dentro un _draw(): il segno da solo
##   Emblemi.medaglione(self, "lama", Rect2(0, 0, 64, 64), colore)   su un disco del colore dato, col bordo d'oro
##   Emblemi.Vista.new("drago", 72, colore)                          controllo pronto (colore trasparente = segno da solo)
##   Emblemi.anello(150)                                             l'anello di luna, animato
## Segni: lama ombra mietitore negromante · fenice tigre drago · regno classe volto capelli pelle segni · dado indietro avanti
## piu cestino ingranaggio colpo esci gira uomo donna · borsa diario mappa amici coppa moneta incudine cavallo sigillo
## bussola baratto forziere tastiera voce aiuto fuoco · pietra tiranno furia brace eco (gli affissi delle Prove) · scrigno
## · i luoghi sulla mappa: villaggio ponte giardino torre cimitero neve tempio santuario obelisco.

const LUCE := Color(1.0, 0.93, 0.74)
const MEZZO := Color(0.88, 0.71, 0.40)
const BUIO := Color(0.55, 0.39, 0.20)
const FONDO := Color(0.050, 0.032, 0.025)


static func disegna(ci: CanvasItem, id: String, rett: Rect2, luce := LUCE, mezzo := MEZZO, buio := BUIO) -> void:
	var p := Penna.new(ci, rett, luce, mezzo, buio)
	p.segno(id)


static func medaglione(ci: CanvasItem, id: String, rett: Rect2, colore: Color, acceso := true) -> void:
	var c := rett.get_center()
	var r := minf(rett.size.x, rett.size.y) * 0.5 - 1.0
	ci.draw_circle(c, r, Color(0.020, 0.012, 0.009, 0.85), true, -1.0, true)
	# il disco: più chiaro in alto, scuro in basso
	var n := 40
	var pts := PackedVector2Array()
	var colori := PackedColorArray()
	var alto := colore.lerp(FONDO, 0.14) if acceso else colore.lerp(FONDO, 0.45)
	var basso := colore.lerp(FONDO, 0.78)
	for i in range(n):
		var v := Vector2.from_angle(TAU * i / n) * (r - 3.0)
		pts.append(c + v)
		colori.append(alto.lerp(basso, clampf(0.5 + 0.5 * v.y / (r - 3.0) + 0.12, 0.0, 1.0)))
	ci.draw_polygon(pts, colori)
	ci.draw_arc(c, r - 3.0, 0.0, TAU, 56, Color(0.020, 0.012, 0.009, 0.8), 1.6, true)
	ci.draw_arc(c, r - 0.8, 0.0, TAU, 56, Color(MEZZO, 1.0 if acceso else 0.55), 1.8, true)
	for i in range(4):
		var q := c + Vector2.from_angle(PI * 0.25 + PI * 0.5 * i) * (r - 0.8)
		var rm := PackedVector2Array([q + Vector2(0, -3), q + Vector2(3, 0), q + Vector2(0, 3), q + Vector2(-3, 0), q + Vector2(0, -3)])
		ci.draw_colored_polygon(rm.slice(0, 4), LUCE if acceso else MEZZO)
		ci.draw_polyline(rm, LUCE if acceso else MEZZO, 1.0, true)
	var l := (r - 3.0) * 1.42
	disegna(ci, id, Rect2(c - Vector2(l, l) * 0.5, Vector2(l, l)), LUCE if acceso else LUCE.darkened(0.25), MEZZO if acceso else MEZZO.darkened(0.25))


## Un emblema come controllo.
class Vista:
	extends Control
	var id := ""
	var colore := Color(0, 0, 0, 0)
	var luce := LUCE
	var mezzo := MEZZO
	var buio := BUIO

	func _init(i := "", misura := 48.0, c := Color(0, 0, 0, 0)) -> void:
		id = i
		colore = c
		custom_minimum_size = Vector2(misura, misura)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var l := minf(size.x, size.y)
		var r := Rect2((size - Vector2(l, l)) * 0.5, Vector2(l, l))
		if colore.a > 0.0:
			Emblemi.medaglione(self, id, r, colore)
		else:
			Emblemi.disegna(self, id, r, luce, mezzo, buio)


## Un pulsante col solo emblema (o con l'emblema accanto al testo, se ce n'è).
class Tasto:
	extends Button
	var id := ""

	func _init(i := "", nome := "", scritta := "", tipo := "Piccolo", suono := "ui_scelta") -> void:
		id = i
		text = scritta
		tooltip_text = nome
		theme_type_variation = tipo
		custom_minimum_size = Vector2(42, 42)
		Stile.sonoro(self, suono)

	func _ready() -> void:
		if text != "":
			# il testo si scosta per far posto all'emblema
			for s in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
				var orig := get_theme_stylebox(s)
				var v: StyleBox = Stile._copia(orig) if orig is Stile.Targa else StyleBoxEmpty.new()
				if not (orig is Stile.Targa):
					v.set_content_margin_all(6)
				v.content_margin_left = 47
				add_theme_stylebox_override(s, v)

	func _draw() -> void:
		var l := 24.0
		var c := Vector2(24.0, size.y * 0.5) if text != "" else size * 0.5
		var spento := disabled
		Emblemi.disegna(self, id, Rect2(c - Vector2(l, l) * 0.5, Vector2(l, l)), Color(LUCE, 0.35 if spento else 1.0), Color(MEZZO, 0.35 if spento else 1.0), Color(BUIO, 0.35 if spento else 1.0))


# ------------------------------------------------------------------ penna
## Disegna in uno spazio 0-100 dentro un rettangolo, con l'orlo sfumato (senza, le sagome sarebbero seghettate).
class Penna:
	extends RefCounted
	var ci: CanvasItem
	var o := Vector2.ZERO
	var k := 1.0
	var L: Color                 # luce, mezzo tono e buio dell'oro
	var M: Color
	var B: Color

	func _init(c: CanvasItem, rett: Rect2, luce: Color, mezzo: Color, buio: Color) -> void:
		ci = c
		k = minf(rett.size.x, rett.size.y) / 100.0
		o = rett.get_center() - Vector2(50, 50) * k
		L = luce
		M = mezzo
		B = buio

	func q(x: float, y: float) -> Vector2:
		return o + Vector2(x, y) * k

	func pt(lista: Array) -> PackedVector2Array:
		var r := PackedVector2Array()
		if not lista.is_empty() and lista[0] is Vector2:
			for v: Vector2 in lista:
				r.append(o + v * k)
		else:
			for i in range(0, lista.size() - 1, 2):
				r.append(q(lista[i], lista[i + 1]))
		return r

	func forma(lista: Array, c: Color) -> void:
		var p := pt(lista)
		if p.size() < 3:
			return
		ci.draw_colored_polygon(p, c)
		p.append(p[0])
		ci.draw_polyline(p, c, 1.1, true)

	func linea(lista: Array, spessa: float, c: Color) -> void:
		var p := pt(lista)
		ci.draw_polyline(p, c, maxf(1.0, spessa * k), true)

	func disco(x: float, y: float, r: float, c: Color) -> void:
		ci.draw_circle(q(x, y), r * k, c, true, -1.0, true)

	func arco(x: float, y: float, r: float, da: float, a: float, spesso: float, c: Color) -> void:
		ci.draw_arc(q(x, y), r * k, deg_to_rad(da), deg_to_rad(a), 40, c, maxf(1.0, spesso * k), true)

	## Specchia una lista di coordinate rispetto all'asse verticale.
	func specchio(lista: Array) -> Array:
		var r := []
		for i in range(0, lista.size() - 1, 2):
			r.append(100.0 - lista[i])
			r.append(lista[i + 1])
		return r

	## Una foglia: da (x1,y1) a (x2,y2), larga al massimo `largo`, piegata di `curva` (parte della lunghezza); `pancia` dice
	## dove è più larga (sotto 1 verso l'inizio, sopra 1 verso la fine). Penne, fiamme, petali, strisce, ciocche.
	func foglia(x1: float, y1: float, x2: float, y2: float, largo: float, curva: float, c: Color, pancia := 1.0) -> void:
		var a := Vector2(x1, y1)
		var b := Vector2(x2, y2)
		var d := b - a
		var g := (a + b) * 0.5 + Vector2(-d.y, d.x) * curva
		var su := []
		var giu := []
		var n := 14
		for i in range(n + 1):
			var t := float(i) / n
			var p := a.lerp(g, t).lerp(g.lerp(b, t), t)
			if i == 0 or i == n:
				su.append(p)
				continue
			var tg := (g - a).lerp(b - g, t).normalized()
			var w := largo * 0.5 * pow(sin(PI * pow(t, pancia)), 0.85)
			su.append(p + Vector2(-tg.y, tg.x) * w)
			giu.append(p - Vector2(-tg.y, tg.x) * w)
		giu.reverse()
		su.append_array(giu)
		forma(su, c)

	## Curva morbida per dei punti (Catmull-Rom), `n` passi a tratto.
	func morbida(lista: Array, n := 6, chiusa := false) -> Array:
		var p: Array = []
		for i in range(0, lista.size() - 1, 2):
			p.append(Vector2(lista[i], lista[i + 1]))
		var r := []
		var m := p.size()
		for i in range(m if chiusa else m - 1):
			var p0: Vector2 = p[(i - 1 + m) % m] if chiusa else p[maxi(0, i - 1)]
			var p1: Vector2 = p[i]
			var p2: Vector2 = p[(i + 1) % m]
			var p3: Vector2 = p[(i + 2) % m] if chiusa else p[mini(m - 1, i + 2)]
			for j in range(n):
				r.append(p1.cubic_interpolate(p2, p0, p3, float(j) / n))
		if not chiusa:
			r.append(p[m - 1])
		return r

	## Un corpo che segue una curva, con gli spessori interpolati fra i punti (serpi, code, ciocche).
	func corpo(lista: Array, spessori: Array, c: Color) -> void:
		var linea_c := morbida(lista, 7)
		var su := []
		var giu := []
		var n := linea_c.size()
		for i in range(n):
			var tg: Vector2 = (linea_c[mini(n - 1, i + 1)] - linea_c[maxi(0, i - 1)]).normalized()
			var f := float(i) / (n - 1) * (spessori.size() - 1)
			var w := lerpf(spessori[int(f)], spessori[mini(spessori.size() - 1, int(f) + 1)], f - int(f)) * 0.5
			var u := Vector2(-tg.y, tg.x) * maxf(w, 0.05)
			su.append(linea_c[i] + u)
			giu.append(linea_c[i] - u)
		giu.reverse()
		su.append_array(giu)
		forma(su, c)

	func rombo(x: float, y: float, rx: float, ry: float, c: Color) -> void:
		forma([x, y - ry, x + rx, y, x, y + ry, x - rx, y], c)

	func stella(x: float, y: float, r: float, dentro: float, punte: int, c: Color, giro := -90.0) -> void:
		var p := []
		for i in range(punte * 2):
			var a := deg_to_rad(giro) + PI * i / punte
			p.append(Vector2(x, y) + Vector2.from_angle(a) * (r if i % 2 == 0 else dentro))
		forma(p, c)

	# ---------------------------------------------------------------- segni
	func segno(id: String) -> void:
		match id:
			"lama": _lama()
			"ombra": _ombra()
			"mietitore": _mietitore()
			"negromante": _negromante()
			"fenice": _fenice()
			"tigre": _tigre()
			"drago": _drago()
			"regno": _stendardo()
			"classe": _armi()
			"volto": _volto()
			"capelli": _capelli()
			"pelle": _occhio()
			"segni": _pennello()
			"dado": _dado()
			"indietro": _freccia(-1.0)
			"avanti": _freccia(1.0)
			"piu": _piu()
			"cestino": _cestino()
			"ingranaggio": _ingranaggio()
			"colpo": _colpo()
			"esci": _porta()
			"gira": _gira()
			"uomo": _busto(false)
			"donna": _busto(true)
			"veste": _veste()
			"borsa": _borsa()
			"diario": _diario()
			"mappa": _foglio()
			"amici": _amici()
			"coppa": _coppa()
			"moneta": _moneta()
			"incudine": _incudine()
			"cavallo": _ferro()
			"sigillo": _sigillo()
			"bussola": _bussola()
			"baratto": _baratto()
			"forziere": _forziere()
			"tastiera": _tasto()
			"voce": _voce()
			"aiuto": _domanda()
			"fuoco", "brace": _fuoco()
			"scrigno": _forziere()
			"pietra": _masso()
			"tiranno": _corona()
			"furia": _artigli()
			"eco": _spirito()
			"villaggio": _pagoda()
			"ponte": _ponte()
			"giardino": _fonte()
			"torre": _torre()
			"cimitero": _lapide()
			"neve": _casa()
			"tempio": _colonne()
			"santuario": _portale()
			"obelisco": _obelisco()

	# ------------------------------------------------------------------ i luoghi della mappa: poche forme piene, si leggono a 20 punti
	func _tetto(y: float, mezzo: float, alto: float, c: Color) -> void:
		forma([50, y - alto, 50 + mezzo * 0.52, y - alto * 0.34, 50 + mezzo, y - alto * 0.16, 50 + mezzo * 0.92, y + 4, 50 - mezzo * 0.92, y + 4, 50 - mezzo, y - alto * 0.16, 50 - mezzo * 0.52, y - alto * 0.34], c)

	func _pagoda() -> void:
		forma([32, 54, 68, 54, 68, 88, 32, 88], B)
		forma([43, 66, 57, 66, 57, 88, 43, 88], Color(0.05, 0.06, 0.15))
		forma([38, 28, 62, 28, 62, 46, 38, 46], M)
		_tetto(54, 42, 24, L)
		_tetto(28, 30, 22, L)
		forma([46, 2, 54, 2, 52, 12, 48, 12], M)
		forma([22, 86, 78, 86, 82, 94, 18, 94], M)

	func _ponte() -> void:
		var su := []
		var giu := []
		for i in range(13):
			var t := i / 12.0
			su.append(Vector2(8 + 84 * t, 62 - 26 * sin(PI * t)))
			giu.append(Vector2(8 + 84 * t, 74 - 24 * sin(PI * t)))
		giu.reverse()
		forma(su + giu, L)
		for i in range(5):
			var t := 0.08 + 0.21 * i
			var y := 62.0 - 26.0 * sin(PI * t)
			linea([8 + 84 * t, y, 8 + 84 * t, y - 18], 6, M)
		var c := []
		for i in range(13):
			c.append(Vector2(8 + 84 * i / 12.0, 46 - 26 * sin(PI * i / 12.0)))
		linea(c, 5, M)
		for y: float in [82.0, 92.0]:
			linea([14, y, 26, y - 4, 38, y, 50, y - 4, 62, y, 74, y - 4, 86, y], 4, B)

	func _fonte() -> void:
		forma([14, 62, 86, 62, 76, 82, 24, 82], L)
		forma([34, 82, 66, 82, 70, 92, 30, 92], M)
		linea([10, 62, 90, 62], 7, M)
		foglia(50, 60, 50, 6, 13, 0.0, L, 0.7)
		foglia(46, 58, 22, 26, 9, -0.30, M, 0.8)
		foglia(54, 58, 78, 26, 9, 0.30, M, 0.8)

	func _torre() -> void:
		forma([32, 92, 30, 26, 38, 20, 42, 30, 50, 14, 57, 24, 62, 18, 70, 34, 68, 92], M)
		forma([50, 92, 50, 14, 57, 24, 62, 18, 70, 34, 68, 92], B)
		forma([45, 40, 55, 40, 55, 58, 45, 58], Color(1.0, 0.96, 0.75))
		forma([20, 88, 80, 88, 86, 95, 14, 95], L)

	func _lapide() -> void:
		var g := [Vector2(26, 86), Vector2(26, 40)]
		for i in range(11):
			g.append(Vector2(50, 40) + Vector2.from_angle(PI + PI * i / 10.0) * Vector2(24, 26))
		g.append(Vector2(74, 86))
		forma(g, M)
		linea([38, 44, 62, 44], 5, B)
		linea([38, 56, 62, 56], 5, B)
		linea([38, 68, 54, 68], 5, B)
		forma([14, 84, 86, 84, 90, 94, 10, 94], L)

	func _casa() -> void:
		forma([24, 52, 76, 52, 76, 88, 24, 88], B)
		forma([42, 62, 58, 62, 58, 88, 42, 88], Color(1.0, 0.88, 0.55))
		forma([50, 14, 92, 54, 84, 60, 50, 32, 16, 60, 8, 54], L)
		forma([50, 32, 78, 55, 22, 55], M)
		linea([10, 92, 90, 92], 8, L)

	func _colonne() -> void:
		forma([12, 18, 74, 18, 68, 32, 12, 32], L)
		for x: float in [18.0, 42.0]:
			forma([x, 34, x + 14, 34, x + 13, 84, x + 1, 84], M)
			linea([x + 7, 38, x + 7, 80], 3, B)
		forma([70, 54, 77, 48, 84, 58, 83, 84, 71, 84], M)
		forma([8, 84, 92, 84, 92, 94, 8, 94], L)

	func _portale() -> void:
		forma([4, 18, 50, 24, 96, 18, 92, 34, 50, 38, 8, 34], L)
		forma([16, 48, 84, 48, 84, 57, 16, 57], M)
		for x: float in [24.0, 66.0]:
			forma([x, 36, x + 10, 36, x + 11, 94, x - 1, 94], M)
		forma([46, 36, 54, 36, 54, 48, 46, 48], B)

	func _obelisco() -> void:
		forma([50, 4, 66, 26, 62, 82, 38, 82, 34, 26], M)
		forma([50, 4, 50, 82, 38, 82, 34, 26], L)
		forma([24, 82, 76, 82, 82, 94, 18, 94], B)

	## Una lama dritta: impugnatura in (x1,y1), punta in (x2,y2).
	func _spada(x1: float, y1: float, x2: float, y2: float, larga: float, chiaro: Color, scuro: Color, elsa := 1.0) -> void:
		var a := Vector2(x1, y1)
		var b := Vector2(x2, y2)
		var d := (b - a).normalized()
		var n := Vector2(-d.y, d.x)
		var l := a.distance_to(b)
		var g := a + d * l * 0.24
		var s := b - d * larga * 1.5
		var w := larga * 0.5
		forma([a - n * w * 0.36, a + n * w * 0.36, g + n * w * 0.42, g - n * w * 0.42], B)
		forma([g + n * w, s + n * w, b, s - n * w, g - n * w], scuro)
		forma([g, b, s - n * w, g - n * w], chiaro)
		if elsa > 0.0:
			forma([g + n * larga * 1.45 * elsa - d * larga * 0.10, g + n * larga * 1.6 * elsa + d * larga * 0.45, g + d * larga * 0.30, g - n * larga * 1.6 * elsa + d * larga * 0.45,
					g - n * larga * 1.45 * elsa - d * larga * 0.10, g - d * larga * 0.34], M)
			var pm := a - d * larga * 0.1
			forma([pm + d * larga * 0.5, pm + n * larga * 0.42, pm - d * larga * 0.5, pm - n * larga * 0.42], M)

	func _lama() -> void:
		for s in [1.0, -1.0]:
			# due sciabole dietro: lama curva, guardia piccola, pomo
			foglia(50 - 22 * s, 72, 50 + 41 * s, 8, 10.5, 0.16 * s, B, 0.85)
			foglia(50 - 20 * s, 70, 50 + 41 * s, 8, 5.0, 0.21 * s, M, 0.85)
			linea([50 - 36 * s, 88, 50 - 24 * s, 74], 6.0, B)
			linea([50 - 31 * s, 68, 50 - 17 * s, 80], 4.6, M)
			disco(50 - 37.5 * s, 89.5, 4.6, M)
		_spada(50, 97, 50, 1, 21.0, FONDO, FONDO, 0.0)
		_spada(50, 96, 50, 3, 15.5, L, M, 1.15)

	func _ombra() -> void:
		# due zanne incrociate sotto una falce sottile
		for s in [1.0, -1.0]:
			var f := func(l: Array) -> Array: return l if s > 0.0 else specchio(l)
			var c1: Array = f.call([73, 11, 57, 33])
			linea(c1, 7.5, B)
			linea(f.call([70, 15, 72, 17]), 9.0, M)
			linea(f.call([49, 29, 65, 41]), 5.6, M)
			var bl: Array = f.call([55, 35, 20, 93])
			foglia(bl[0], bl[1], bl[2], bl[3], 16.0, 0.20 * s, M if s > 0.0 else M, 0.62)
			foglia(bl[0], bl[1], bl[2], bl[3], 7.0, 0.245 * s, L, 0.62)
		foglia(9, 46, 91, 46, 8.0, -0.56, M, 1.0)
		foglia(9, 46, 91, 46, 3.4, -0.61, L, 1.0)

	## Un teschio di faccia, largo `r`, col centro in (x, y).
	func _teschio(x: float, y: float, r: float, chiaro: Color, scuro: Color, luce: Color) -> void:
		forma(morbida([x - r * 0.98, y - r * 0.1, x - r * 0.72, y - r * 0.82, x, y - r * 1.08, x + r * 0.72, y - r * 0.82, x + r * 0.98, y - r * 0.1, x + r * 0.70, y + r * 0.46, x + r * 0.44, y + r * 0.56,
				x + r * 0.42, y + r * 1.06, x - r * 0.42, y + r * 1.06, x - r * 0.44, y + r * 0.56, x - r * 0.70, y + r * 0.46], 3, true), chiaro)
		forma(morbida([x - r * 0.62, y - r * 0.52, x - r * 0.1, y - r * 0.92, x + r * 0.30, y - r * 0.80, x - r * 0.10, y - r * 0.52], 3, true), luce)
		for s in [-1.0, 1.0]:
			forma(morbida([x + s * r * 0.14, y + r * 0.14, x + s * r * 0.20, y - r * 0.16, x + s * r * 0.62, y - r * 0.30, x + s * r * 0.68, y + r * 0.04, x + s * r * 0.42, y + r * 0.24], 3, true), scuro)
		forma([x, y + r * 0.14, x + r * 0.13, y + r * 0.44, x - r * 0.13, y + r * 0.44], scuro)
		for i in range(4):
			linea([x + (i - 1.5) * r * 0.21, y + r * 0.62, x + (i - 1.5) * r * 0.21, y + r * 1.02], r * 0.075, scuro)

	func _mietitore() -> void:
		# la falce che attraversa tutto il segno, e il teschio sotto la lama
		linea([72, 6, 66, 40, 54, 96], 6.4, B)
		linea([71, 8, 65, 40, 53.6, 93], 2.4, M)
		for v in [[63.4, 47], [57.6, 74]]:
			linea([v[0] - 5, v[1] - 1.2, v[0] + 5, v[1] + 1.2], 5.0, M)
		foglia(80, 13, 6, 66, 24.0, 0.40, M, 0.55)
		foglia(80, 13, 6, 66, 9.5, 0.475, L, 0.60)
		forma([70, 3, 92, 1, 84, 14, 76, 21, 66, 18], B)
		disco(75, 12, 3.4, L)
		_teschio(34, 66, 20.0, M, FONDO, L)

	func _negromante() -> void:
		# il teschio con la corona di costole, e la fiamma che gli esce dalle orbite
		for i in range(7):
			var a := deg_to_rad(-90.0 + (i - 3) * 24.0)
			var piede := Vector2(50, 46) + Vector2.from_angle(a) * 23.0
			var cima := Vector2(50, 46) + Vector2.from_angle(a + 0.10 * (i - 3)) * (45.0 - 3.2 * absf(i - 3))
			foglia(piede.x, piede.y, cima.x, cima.y, 6.2, 0.10 * (i - 3), B if i % 2 == 0 else M, 0.9)
		_teschio(50, 58, 28.0, M, FONDO, L)
		for s in [-1.0, 1.0]:
			disco(50 + s * 12.0, 57.0, 3.6, L)
			foglia(50 + s * 12.0, 57.0, 50 + s * 17.0, 38.0, 4.4, 0.25 * s, L, 0.8)

	func _fenice() -> void:
		# coda: tre penne lunghe che si arricciano, con l'occhio in punta
		for s in [1.0, -1.0]:
			corpo([50, 60, 50 + 5 * s, 76, 50 + 17 * s, 90, 50 + 33 * s, 94, 50 + 39 * s, 85, 50 + 32 * s, 79], [7.0, 7.5, 6.5, 5.0, 3.4, 1.0], M)
			disco(50 + 33.0 * s, 84.5, 3.6, L)
			# ali: sei penne a ventaglio, le più lunghe in alto; sotto una fila di penne corte
			var penne := [[45, 2, 14, B], [49, 14, 13, M], [49, 27, 12, B], [45, 39, 11, M], [37, 49, 9.5, B]]
			for w in penne:
				foglia(50 + 3 * s, 53, 50 + w[0] * s, w[1], w[2], -0.20 * s, w[3], 1.25)
			for w in [[30, 14, 9], [34, 24, 8.5], [33, 34, 8], [28, 42, 7]]:
				foglia(50 + 3 * s, 53, 50 + w[0] * s, w[1], w[2], -0.18 * s, L, 1.2)
		corpo([50, 60, 49, 74, 51, 88, 50, 99], [8.0, 9.0, 6.0, 0.6], L)
		foglia(50, 62, 50, 97, 3.0, 0.0, B, 0.8)
		# corpo, collo piegato e testa di profilo
		corpo([50, 70, 50.5, 58, 51, 47, 46.5, 36, 47.5, 26, 53, 20], [5.0, 16.0, 17.0, 10.0, 6.6, 7.4], L)
		foglia(51, 44, 50, 68, 8.0, 0.0, M, 0.9)
		disco(53.5, 19.5, 5.6, L)
		forma([57, 15.6, 67, 21.5, 57.4, 23.6], M)
		for c in [[40, 3, 0.16], [47, 0, 0.10], [54, 2, 0.02]]:
			foglia(51.5, 16.5, c[0], c[1], 4.0, c[2], M, 1.35)
		disco(55.2, 18.8, 1.35, FONDO)

	func _tigre() -> void:
		for s in [1.0, -1.0]:
			disco(50 + 28 * s, 20, 12, M)
			disco(50 + 28 * s, 21, 6.4, B)
			for b in [[38, 58, 49, 70], [34, 66, 42, 81], [28, 74, 33, 90]]:       # basette
				foglia(50 + (b[0] - 10) * s, b[1] - 8, 50 + b[2] * s, b[3], 13, 0.10 * s, M, 0.8)
		forma(morbida([50, 11, 68, 14, 82, 28, 88, 48, 82, 66, 68, 82, 58, 92, 50, 95, 42, 92, 32, 82, 18, 66, 12, 48, 18, 28, 32, 14], 5, true), M)
		forma(morbida([50, 47, 58, 54, 70, 68, 65, 81, 57, 90, 50, 93, 43, 90, 35, 81, 30, 68, 42, 54], 5, true), L)
		# strisce
		foglia(50, 11, 50, 38, 6.4, 0.0, FONDO, 0.7)
		for s in [1.0, -1.0]:
			foglia(50 + 10 * s, 12, 50 + 7 * s, 32, 5.2, 0.12 * s, FONDO, 0.7)
			foglia(50 + 21 * s, 16, 50 + 15 * s, 31, 4.8, 0.14 * s, FONDO, 0.7)
			foglia(50 + 38 * s, 42, 50 + 24 * s, 49, 5.4, -0.10 * s, FONDO, 0.7)
			foglia(50 + 37 * s, 55, 50 + 22 * s, 59, 5.4, -0.10 * s, FONDO, 0.7)
			foglia(50 + 32 * s, 68, 50 + 20 * s, 69, 5.0, -0.08 * s, FONDO, 0.7)
			# occhio: mandorla scura con l'iride accesa
			foglia(50 + 29 * s, 37, 50 + 9 * s, 47, 9.4, 0.10 * s, FONDO, 0.9)
			foglia(50 + 25.5 * s, 39, 50 + 12 * s, 45.6, 5.4, 0.10 * s, L, 0.9)
			disco(50 + 18.4 * s, 42.6, 1.9, FONDO)
			linea(morbida([50, 70, 50 + 4 * s, 77.5, 50 + 10 * s, 78.5, 50 + 15 * s, 74.5], 5), 2.4, FONDO)
			for b in [[13, 68], [18, 66.5], [16, 71.5]]:
				disco(50 + b[0] * s, b[1], 1.0, B)
		forma(morbida([43, 61, 50, 59.5, 57, 61, 54, 67, 50, 70.5, 46, 67], 3, true), FONDO)

	func _drago() -> void:
		# il corpo si avvolge attorno alla perla e la testa torna a guardarla
		var via := [88, 96, 60, 95, 26, 88, 9, 62, 15, 32, 38, 13, 64, 13, 82, 28]
		corpo(via, [2.0, 6.0, 10.0, 13.0, 14.5, 14.0, 13.0, 12.0], M)
		var cur := morbida(via, 7)
		# cresta lungo il dorso
		for i in range(6, cur.size() - 5, 4):
			var tg: Vector2 = (cur[i + 1] - cur[i - 1]).normalized()
			var nn := Vector2(-tg.y, tg.x) * -1.0
			var f := float(i) / cur.size()
			var w := lerpf(3.0, 7.2, minf(1.0, f * 1.8))
			var b: Vector2 = cur[i] + nn * w * 0.7
			forma([b - tg * 3.4, b + nn * (w * 0.95) - tg * 2.6, b + tg * 3.0], L)
		# ventre: scaglie chiare
		for i in range(8, cur.size() - 6, 3):
			var tg: Vector2 = (cur[i + 1] - cur[i - 1]).normalized()
			var nn := Vector2(-tg.y, tg.x)
			var f := float(i) / cur.size()
			var w := lerpf(1.6, 5.4, minf(1.0, f * 1.6))
			linea([cur[i] + nn * w * 0.15, cur[i] + nn * w * 0.95 + tg * 1.4], 1.7, B)
		foglia(84, 95, 99, 84, 6.5, 0.2, L, 0.8)
		foglia(84, 95, 99, 97, 6.0, -0.1, M, 0.8)
		# criniera e corna
		foglia(80, 24, 97, 12, 7.0, 0.18, B, 0.8)
		foglia(83, 28, 99, 24, 7.0, 0.14, M, 0.8)
		foglia(84, 33, 98, 38, 6.0, 0.10, B, 0.8)
		foglia(76, 22, 82, 1, 5.4, -0.18, L, 0.7)
		foglia(70, 21, 70, 3, 4.6, -0.16, M, 0.7)
		# testa
		forma(morbida([68, 21, 80, 22, 89, 32, 86, 44, 77, 50, 67, 60, 58, 62, 56, 56, 62, 49, 60, 42, 62, 30], 4, true), L)
		forma([56.5, 59, 68, 55, 74, 51, 70, 60, 62, 67, 57, 66], M)
		linea([57, 58.5, 68, 54.5, 76, 47], 1.7, FONDO)
		foglia(67, 38, 78, 33, 5.0, 0.1, FONDO, 0.9)
		disco(71.6, 36.2, 1.5, L)
		disco(60.4, 54.4, 1.3, FONDO)
		linea(morbida([60, 57, 50, 62, 46, 74, 52, 80], 5), 1.9, L)
		# la perla
		disco(44, 48, 10.5, M)
		disco(44, 48, 9.0, L)
		disco(46.4, 50.6, 6.4, Color(M, 0.45))
		disco(41, 45, 2.6, Color(1, 1, 1, 0.9))

	func _stendardo() -> void:
		linea([24, 6, 24, 97], 6.0, B)
		rombo(24, 6, 5.5, 7.5, L)
		linea([16, 17, 86, 17], 5.0, M)
		forma([32, 19, 82, 19, 82, 80, 57, 66, 32, 80], M)
		forma([32, 19, 57, 19, 57, 66, 32, 80], L)
		arco(57, 42, 12, -60, 240, 4.4, B)
		disco(57, 42, 4.6, B)

	func _armi() -> void:
		_spada(14, 88, 88, 12, 13.0, L, M)
		_spada(86, 88, 12, 12, 13.0, L, M)

	func _volto() -> void:
		forma(morbida([50, 6, 70, 10, 81, 28, 80, 50, 73, 70, 60, 88, 50, 94, 40, 88, 27, 70, 20, 50, 19, 28, 30, 10], 5, true), M)
		forma(morbida([50, 6, 30, 10, 19, 28, 20, 50, 27, 70, 40, 88, 50, 94], 5), L)
		for s in [1.0, -1.0]:
			foglia(50 + 25 * s, 45, 50 + 8 * s, 48, 8.0, 0.10 * s, FONDO)
			foglia(50 + 27 * s, 35, 50 + 7 * s, 35, 3.8, 0.16 * s, FONDO, 1.3)
		linea([51.5, 50, 54, 63, 49, 64], 2.6, B)
		foglia(39, 74, 61, 74, 6.4, 0.12, FONDO)

	func _capelli() -> void:
		# un pettine a mezzaluna col suo fiore
		for i in range(13):
			var x := 11.0 + i * 6.5
			var f := (x - 50.0) / 50.0
			linea([x, 48, x, 94.0 - 26.0 * f * f], 3.5 if i in [0, 12] else 2.7, M if i % 2 == 0 else L)
		forma(morbida([5, 54, 8, 38, 20, 21, 36, 12, 50, 9.5, 64, 12, 80, 21, 92, 38, 95, 54], 5), M)
		linea(morbida([12, 47, 18, 34, 32, 22, 50, 18, 68, 22, 82, 34, 88, 47], 5), 2.8, L)
		linea([7, 53, 93, 53], 3.4, L)
		for i in range(5):
			var v := Vector2.from_angle(deg_to_rad(-90 + 72 * i))
			foglia(50, 36, 50 + v.x * 12.5, 36 + v.y * 12.5, 8.6, 0.0, L, 1.2)
		disco(50, 36, 3.2, B)
		for s in [1.0, -1.0]:
			foglia(50 + 14 * s, 41, 50 + 30 * s, 42, 6.0, -0.16 * s, B)

	func _occhio() -> void:
		forma(morbida([3, 52, 20, 33, 50, 23, 80, 33, 97, 52, 80, 69, 50, 77, 20, 69], 5, true), L)
		disco(50, 50, 24, FONDO)
		disco(50, 50, 20, M)
		for i in range(12):
			var v := Vector2.from_angle(TAU * i / 12.0)
			linea([50 + v.x * 11, 50 + v.y * 11, 50 + v.x * 18, 50 + v.y * 18], 2.0, L)
		disco(50, 50, 10, FONDO)
		disco(43, 42, 5.2, Color(1, 1, 1, 0.95))
		linea(morbida([3, 50, 20, 31, 50, 21, 80, 31, 97, 50], 6), 6.0, M)

	func _pennello() -> void:
		linea([92, 8, 56, 44], 9.0, B)
		linea([90, 8, 57, 41], 3.4, M)
		forma([63, 30, 70, 37, 56, 52, 48, 44], M)
		foglia(56, 41, 30, 70, 21, 0.10, L, 0.75)
		linea(morbida([33, 70, 16, 76, 8, 88, 24, 95, 46, 88, 66, 90, 86, 82], 6), 6.4, M)
		linea(morbida([33, 70, 16, 76, 8, 88, 24, 95], 6), 6.4, L)

	func _dado() -> void:
		forma([50, 4, 92, 25, 50, 46, 8, 25], L)
		forma([8, 29, 48, 50, 48, 97, 8, 74], M)
		forma([92, 29, 52, 50, 52, 97, 92, 74], B)
		disco(50, 25, 6.2, FONDO)
		disco(20, 47, 5.0, FONDO)
		disco(36, 78, 5.0, FONDO)
		for p in [[62, 78], [72, 62], [82, 47]]:
			disco(p[0], p[1], 5.0, FONDO)

	func _freccia(s: float) -> void:
		linea([50 + 40 * s, 50, 50 - 34 * s, 50], 9.0, M)
		forma([50 + 44 * s, 50, 50 + 8 * s, 20, 50 + 18 * s, 50, 50 + 8 * s, 80], L)

	func _piu() -> void:
		linea([50, 14, 50, 86], 9.0, L)
		linea([14, 50, 86, 50], 9.0, L)

	func _cestino() -> void:
		forma([22, 30, 78, 30, 72, 95, 28, 95], M)
		linea([14, 24, 86, 24], 8.0, L)
		linea([40, 16, 40, 12, 60, 12, 60, 16], 6.0, L)
		for x in [38, 50, 62]:
			linea([x, 42, x, 84], 4.6, FONDO)

	func _ingranaggio() -> void:
		for i in range(8):
			var v := Vector2.from_angle(TAU * i / 8.0)
			linea([50 + v.x * 28, 50 + v.y * 28, 50 + v.x * 46, 50 + v.y * 46], 15.0, M)
		disco(50, 50, 34, M)
		disco(50, 50, 27, L)
		disco(50, 50, 13, FONDO)

	func _colpo() -> void:
		# la falce di un fendente
		foglia(8, 84, 92, 20, 26, -0.34, M, 1.0)
		foglia(8, 84, 92, 20, 10, -0.44, L, 1.0)
		for p in [[78, 58, 9], [62, 78, 6], [90, 42, 5]]:
			stella(p[0], p[1], p[2], p[2] * 0.3, 4, L)

	func _porta() -> void:
		# un uscio aperto e la freccia che lo passa
		forma([12, 8, 56, 8, 56, 92, 12, 92], M)
		forma([21, 17, 47, 17, 47, 92, 21, 92], FONDO)
		linea([40, 50, 82, 50], 8.0, L)
		forma([98, 50, 70, 30, 77, 50, 70, 70], L)

	func _gira() -> void:
		# una figura di spalle dentro la freccia che gira
		arco(50, 56, 38, -200, 60, 7.0, M)
		forma([12, 58, 30, 44, 4, 38], L)
		disco(50, 34, 11, L)
		forma(morbida([30, 82, 33, 56, 43, 48, 57, 48, 67, 56, 70, 82], 5), L)

	func _busto(donna: bool) -> void:
		if donna:
			forma(morbida([50, 6, 68, 12, 74, 34, 78, 62, 66, 66, 34, 66, 22, 62, 26, 34, 32, 12], 5, true), B)
		forma(morbida([8, 97, 14, 74, 36, 64, 64, 64, 86, 74, 92, 97], 5), M)
		forma([42, 52, 58, 52, 60, 70, 50, 76, 40, 70], L)
		forma(morbida([50, 14, 64, 19, 67, 36, 61, 52, 50, 60, 39, 52, 33, 36, 36, 19], 5, true), L)
		if not donna:
			forma(morbida([32, 34, 32, 16, 46, 6, 62, 8, 69, 20, 68, 34, 62, 24, 46, 22, 36, 26], 4, true), B)
		else:
			forma(morbida([34, 34, 35, 16, 50, 9, 65, 16, 66, 34, 58, 22, 44, 21], 4, true), B)

	# ---- le voci del gioco
	## Un kimono appeso alla sua stanga: il Guardaroba.
	func _veste() -> void:
		linea([5, 15, 95, 15], 6.0, B)
		for x in [7, 93]:
			disco(x, 15, 5.0, B)
		forma([10, 20, 90, 20, 95, 54, 73, 56, 72, 94, 28, 94, 27, 56, 5, 54], M)
		forma([10, 20, 40, 20, 50, 46, 42, 94, 28, 94, 27, 56, 5, 54], L)
		forma([38, 20, 62, 20, 50, 47], FONDO)
		linea([39, 20, 58, 62], 4.6, B)
		linea([61, 20, 42, 62], 4.6, B)
		forma([27, 56, 73, 56, 73, 70, 27, 70], B)
		linea([8, 48, 25, 50], 3.0, B)
		linea([75, 50, 92, 48], 3.0, B)

	func _borsa() -> void:
		forma(morbida([31, 11, 42, 17, 50, 7, 58, 17, 69, 11, 64, 32, 36, 32], 4, true), M)
		forma(morbida([36, 33, 64, 33, 80, 52, 89, 74, 78, 92, 50, 97, 22, 92, 11, 74, 20, 52], 5, true), M)
		forma(morbida([36, 34, 48, 34, 41, 58, 40, 80, 50, 96, 24, 91, 13, 74, 22, 52], 5, true), L)
		linea([32, 33, 68, 33], 7.5, B)
		linea(morbida([60, 34, 72, 44, 71, 58], 5), 3.6, B)
		disco(71, 61, 4.4, B)
		disco(52, 69, 11.0, B)
		rombo(52, 69, 6.0, 6.0, L)

	func _diario() -> void:
		forma([49, 25, 7, 14, 7, 82, 49, 94], L)
		forma([51, 25, 93, 14, 93, 82, 51, 94], M)
		linea([50, 24, 50, 94], 3.6, B)
		for i in range(4):
			linea([16, 30 + i * 13, 41, 36.5 + i * 13], 3.4, B)
			if i > 0:
				linea([59, 36.5 + i * 13, 84, 30 + i * 13], 3.4, B)
		forma([66, 6, 79, 4, 79, 46, 72.5, 39, 66, 48], B)

	func _foglio() -> void:
		forma([5, 21, 34, 10, 34, 80, 5, 91], L)
		forma([36, 10, 64, 20, 64, 90, 36, 80], M)
		forma([66, 20, 95, 10, 95, 80, 66, 91], L)
		var via := morbida([14, 72, 25, 58, 42, 60, 54, 46, 70, 50], 5)
		for i in range(0, via.size(), 3):
			disco(via[i].x, via[i].y, 2.7, B)
		linea([73, 28, 87, 42], 5.6, B)
		linea([87, 28, 73, 42], 5.6, B)

	func _amici() -> void:
		disco(68, 31, 13.0, B)
		forma(morbida([42, 86, 48, 60, 68, 51, 90, 60, 97, 86], 5), B)
		disco(37, 36, 18.6, FONDO)
		forma(morbida([2, 98, 7, 68, 37, 56, 67, 68, 72, 98], 5), FONDO)
		disco(37, 36, 15.5, L)
		forma(morbida([5, 95, 10, 71, 37, 60, 64, 71, 69, 95], 5), M)
		forma(morbida([5, 95, 10, 71, 37, 60, 36, 78, 32, 95], 5), L)

	func _coppa() -> void:
		arco(25, 31, 14, 80, 280, 6.0, B)
		arco(75, 31, 14, -100, 100, 6.0, B)
		forma([22, 9, 78, 9, 75, 38, 62, 57, 38, 57, 25, 38], M)
		forma([22, 9, 49, 9, 48, 57, 38, 57, 25, 38], L)
		forma([45, 56, 55, 56, 58, 78, 42, 78], B)
		forma([27, 77, 73, 77, 78, 93, 22, 93], M)
		linea([27, 78, 73, 78], 3.0, L)
		stella(50, 31, 12, 4.9, 5, B)

	func _moneta() -> void:
		# un lingotto a barchetta
		forma(morbida([3, 34, 14, 60, 30, 80, 70, 80, 86, 60, 97, 34, 76, 48, 50, 52, 24, 48], 4, true), M)
		forma(morbida([28, 48, 32, 28, 50, 20, 68, 28, 72, 48, 50, 55], 4, true), L)
		linea(morbida([15, 55, 32, 70, 50, 73, 68, 70, 85, 55], 5), 3.4, L)
		linea(morbida([28, 48, 50, 55, 72, 48], 5), 2.6, B)

	func _incudine() -> void:
		forma([6, 55, 90, 55, 80, 70, 63, 73, 63, 82, 76, 94, 26, 94, 39, 82, 39, 73, 22, 68], M)
		forma([6, 55, 90, 55, 86, 61, 13, 61], L)
		linea([42, 26, 90, 40], 6.6, B)
		forma([24, 14, 43, 8, 53, 37, 34, 43], L)
		linea([34, 43, 53, 37], 3.0, M)
		for p in [[66, 16, 6], [78, 24, 4], [70, 4, 3.4]]:
			stella(p[0], p[1], p[2], p[2] * 0.3, 4, L)

	func _ferro() -> void:
		# un ferro di cavallo coi suoi chiodi
		arco(50, 45, 31, 128, 412, 19.0, M)
		arco(50, 45, 37, 150, 330, 5.0, L)
		for s in [1.0, -1.0]:
			forma([50 + 13 * s, 66, 50 + 27 * s, 74, 50 + 25 * s, 92, 50 + 8 * s, 84], M)
			for a in [20.0, -18.0, -54.0]:
				var v := Vector2(cos(deg_to_rad(a)) * s, sin(deg_to_rad(a))) * 31.0
				disco(50 + v.x, 45 + v.y, 3.4, FONDO)

	func _sigillo() -> void:
		var o := []
		for i in range(8):
			o.append(Vector2(50, 50) + Vector2.from_angle(PI * 0.125 + PI * 0.25 * i) * 47.0)
		forma(o, M)
		arco(50, 50, 36, 0, 360, 4.4, L)
		disco(50, 41, 12.0, FONDO)
		forma([44, 46, 56, 46, 63, 74, 37, 74], FONDO)
		for i in range(4):
			var v := Vector2.from_angle(PI * 0.25 + PI * 0.5 * i) * 41.0
			disco(50 + v.x, 50 + v.y, 3.0, L)

	func _bussola() -> void:
		disco(50, 50, 46, M)
		disco(50, 50, 38, FONDO)
		arco(50, 50, 42, 190, 350, 3.0, L)
		for i in range(4):
			var v := Vector2.from_angle(PI * 0.5 * i)
			linea([50 + v.x * 29, 50 + v.y * 29, 50 + v.x * 36, 50 + v.y * 36], 4.0, B)
		var d := Vector2.from_angle(deg_to_rad(-62.0))
		var n := Vector2(-d.y, d.x)
		var c := Vector2(50, 50)
		forma([c + d * 34, c + n * 9, c - n * 9], L)
		forma([c - d * 34, c + n * 9, c - n * 9], B)
		disco(50, 50, 4.2, M)

	func _baratto() -> void:
		linea([12, 32, 72, 32], 10.0, L)
		forma([95, 32, 66, 12, 73, 32, 66, 52], L)
		linea([88, 68, 28, 68], 10.0, M)
		forma([5, 68, 34, 48, 27, 68, 34, 88], M)

	func _forziere() -> void:
		forma(morbida([9, 42, 13, 21, 26, 12, 74, 12, 87, 21, 91, 42], 4), L)
		forma([9, 46, 91, 46, 91, 90, 9, 90], M)
		for x in [23, 77]:
			linea([x, 13, x, 90], 6.0, B)
		linea([9, 44, 91, 44], 5.0, B)
		forma([40, 36, 60, 36, 60, 58, 50, 65, 40, 58], L)
		disco(50, 47, 4.0, FONDO)
		linea([50, 47, 50, 57], 3.4, FONDO)

	func _tasto() -> void:
		forma([14, 12, 86, 12, 94, 20, 94, 82, 86, 92, 14, 92, 6, 82, 6, 20], B)
		forma([22, 15, 78, 15, 84, 21, 84, 66, 78, 72, 22, 72, 16, 66, 16, 21], L)
		forma([33, 62, 46, 25, 54, 25, 67, 62, 58, 62, 55, 53, 45, 53, 42, 62], B)
		forma([47.3, 46, 52.7, 46, 50, 36], L)

	func _voce() -> void:
		forma(morbida([50, 9, 82, 15, 95, 40, 82, 65, 54, 72, 34, 94, 35, 71, 14, 62, 5, 40, 18, 15], 4, true), M)
		forma(morbida([50, 13, 24, 19, 11, 40, 20, 58, 40, 66, 38, 40, 56, 22], 5, true), L)
		for i in range(3):
			disco(31 + 19 * i, 41, 5.4, FONDO)

	func _domanda() -> void:
		linea(morbida([31, 32, 34, 16, 50, 10, 67, 17, 69, 33, 57, 46, 50, 56, 50, 68], 5), 11.0, L)
		rombo(50, 87, 8.0, 8.0, M)

	func _masso() -> void:
		forma([30, 12, 66, 8, 92, 34, 94, 70, 68, 93, 26, 90, 6, 62, 10, 30], M)
		forma([30, 12, 66, 8, 58, 36, 24, 42], L)
		forma([24, 42, 58, 36, 52, 70, 26, 90, 6, 62, 10, 30, 30, 12], Color(L, 0.55))
		forma([58, 36, 92, 34, 94, 70, 68, 93, 52, 70], B)
		linea([24, 42, 58, 36, 52, 70, 68, 93], 2.4, FONDO)
		linea([58, 36, 66, 8], 2.0, FONDO)

	func _corona() -> void:
		forma([8, 26, 30, 50, 50, 10, 70, 50, 92, 26, 82, 84, 18, 84], M)
		forma([8, 26, 30, 50, 50, 10, 50, 84, 18, 84], L)
		linea([18, 78, 82, 78], 5.0, B)
		for q in [[8, 24], [50, 9], [92, 24]]:
			disco(q[0], q[1], 5.4, L)
		rombo(50, 60, 7.0, 9.0, FONDO)

	func _artigli() -> void:
		for i in range(3):
			var x := 24.0 + 24.0 * i
			foglia(x + 14, 5 + absf(i - 1) * 6, x - 10, 95 - absf(i - 1) * 6, 13.0, 0.10, M, 0.8)
			foglia(x + 14, 5 + absf(i - 1) * 6, x - 10, 95 - absf(i - 1) * 6, 5.4, 0.13, L, 0.8)

	func _spirito() -> void:
		# una fiammella con gli occhi e la coda che si perde
		forma(morbida([52, 5, 74, 20, 82, 44, 72, 64, 60, 72, 66, 84, 56, 82, 46, 97, 42, 80, 24, 66, 16, 44, 26, 20], 5, true), M)
		forma(morbida([50, 10, 34, 20, 24, 42, 32, 62, 44, 70, 42, 46, 46, 26], 5, true), L)
		for s in [1.0, -1.0]:
			foglia(50 + 21 * s, 36, 50 + 7 * s, 44, 9.0, 0.12 * s, FONDO)

	func _fuoco() -> void:
		forma(morbida([50, 3, 62, 26, 80, 44, 82, 68, 68, 90, 50, 96, 32, 90, 18, 68, 24, 46, 36, 36, 40, 20], 5, true), M)
		forma(morbida([52, 34, 60, 50, 68, 64, 62, 82, 50, 90, 38, 82, 33, 66, 44, 54], 5, true), L)


# ------------------------------------------------------------------ l'anello di luna
## Il segno del gioco come controllo animato: giada con le vene, orlo d'oro, schegge sospese dove l'anello è spezzato, la
## luna coi suoi mari e un filo di nube che passa.
static func anello(misura := 150.0) -> ColorRect:
	var r := ColorRect.new()
	r.custom_minimum_size = Vector2(misura, misura)
	r.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = _ANELLO
	var m := ShaderMaterial.new()
	m.shader = sh
	r.material = m
	return r


const _ANELLO := "
shader_type canvas_item;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { return n(p) * 0.5 + n(p * 2.1 + 7.3) * 0.27 + n(p * 4.3 + 3.1) * 0.15 + n(p * 8.7) * 0.08; }
vec4 sopra(vec4 sotto, vec3 c, float a) { float t = a + sotto.a * (1.0 - a); return vec4(mix(sotto.rgb * sotto.a, c, a) / max(t, 1e-4), t); }
float scheggia(vec2 p, vec2 c, float giro, vec2 m) {
	p -= c;
	float s = sin(giro), k = cos(giro);
	p = vec2(k * p.x + s * p.y, -s * p.x + k * p.y) / m;
	return abs(p.x) + abs(p.y) * 0.8 + 0.25 * abs(p.x + p.y);
}
void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * 1.12;
	float px = fwidth(p.x) * 1.2;
	float r = length(p);
	float ang = atan(p.x, -p.y);                         // 0 in alto
	vec3 luna = vec3(1.0, 0.36, 0.17);
	// ombra morbida dietro, poi il chiarore della luna
	float svanisce = smoothstep(1.12, 0.86, r);
	vec4 col = vec4(0.020, 0.010, 0.008, 0.66 * smoothstep(1.12, 0.66, r));
	col = sopra(col, luna * 0.85, 0.42 * exp(-max(r - 0.45, 0.0) * 5.5) * svanisce);
	// luna: mari larghi e morbidi, qualche cratere, l'ombra che la rode da una parte
	float disco = 1.0 - smoothstep(0.47 - px, 0.47 + px, r);
	float sfera = sqrt(max(0.0, 1.0 - r * r / 0.2209));
	vec2 q = p / (0.62 + 0.38 * sfera);
	float mari = smoothstep(0.43, 0.60, fbm(q * 2.5 + vec2(3.1, 8.4)));
	mari *= smoothstep(0.62, 0.22, length(q - vec2(-0.08, -0.06)));
	vec3 pietra = mix(vec3(1.0, 0.86, 0.72), vec3(0.74, 0.17, 0.085), smoothstep(0.10, 0.75, mari + 0.35 * smoothstep(0.40, 0.62, fbm(q * 5.2 + 4.0))));
	pietra *= 0.90 + 0.18 * fbm(q * 15.0);
	for (int i = 0; i < 5; i++) {
		vec2 c = vec2(h(vec2(float(i), 2.7)), h(vec2(5.1, float(i)))) * 0.62 - 0.31;
		float g = 0.030 + 0.042 * h(vec2(float(i), 9.3));
		float k = length(q - c) / g;
		pietra *= 1.0 - 0.17 * smoothstep(1.0, 0.75, k);
		pietra += 0.13 * smoothstep(0.30, 0.0, abs(k - 1.0)) * smoothstep(0.6, -0.6, dot(normalize(q - c + 1e-4), normalize(vec2(1.0, 0.7))));
	}
	pietra *= 0.70 + 0.34 * pow(sfera, 0.6);
	pietra = mix(pietra, vec3(0.110, 0.030, 0.024), smoothstep(-0.02, 0.50, p.x * 0.80 + p.y * 0.60 + (length(p) - 0.3) * 0.25) * 0.80);
	col = sopra(col, pietra, disco);
	// un filo di nube che passa davanti
	float nube = smoothstep(0.46, 0.80, fbm(vec2(p.x * 1.3 - TIME * 0.045, p.y * 6.0 + 2.0)));
	nube *= smoothstep(0.24, 0.04, abs(p.y - 0.20)) * smoothstep(0.72, 0.30, r);
	col = sopra(col, vec3(0.105, 0.030, 0.024), nube * 0.70);
	// anello di giada, spezzato in alto
	float rotto = 0.40 + 0.075 * n(vec2(r * 26.0, sign(p.x) * 9.0)) + 0.03 * sign(p.x);
	float vivo = smoothstep(rotto, rotto + 0.02, abs(ang));
	float largo = 0.098;
	float d = (r - 0.80) / largo;
	float corpo = (1.0 - smoothstep(1.0 - px / largo, 1.0 + px / largo, abs(d))) * vivo;
	vec2 dir = p / max(r, 1e-3);
	float tondo = clamp(1.0 - d * d, 0.0, 1.0);
	float luce = 0.5 + 0.5 * dot(dir * d, normalize(vec2(-0.5, -0.85)));
	float vene = fbm(vec2(ang * 4.0, r * 9.0) + fbm(p * 5.0) * 2.4);
	vec3 giada = mix(vec3(0.030, 0.150, 0.110), vec3(0.285, 0.560, 0.400), luce * 0.72 + tondo * 0.20);
	giada = mix(giada, vec3(0.560, 0.720, 0.560), smoothstep(0.56, 0.80, vene) * 0.45);
	giada = mix(giada, giada * 0.50, smoothstep(0.46, 0.20, vene) * 0.55);
	// intaglio: un'onda che corre lungo il cerchio, fra due solchi
	float onda = abs(d - 0.34 * sin(ang * 21.0));
	float solco = smoothstep(0.17, 0.05, onda) + 0.8 * smoothstep(0.09, 0.02, abs(abs(d) - 0.66));
	float cresta = smoothstep(0.17, 0.05, abs(d - 0.34 * sin(ang * 21.0) + 0.17));
	giada = mix(giada, giada * 0.45, clamp(solco, 0.0, 1.0) * 0.75);
	giada += vec3(0.40, 0.60, 0.45) * cresta * 0.14;
	giada += vec3(0.80, 0.90, 0.70) * pow(clamp(luce, 0.0, 1.0), 9.0) * 0.30;
	float brill = pow(max(0.0, cos(ang - TIME * 0.35)), 60.0);
	giada += vec3(0.80, 0.85, 0.60) * brill * 0.35;
	col = sopra(col, giada, corpo);
	// orlo d'oro dentro e fuori, e cinque fasce che stringono la giada
	vec3 oro = mix(vec3(0.300, 0.170, 0.075), vec3(0.900, 0.640, 0.340), clamp(0.5 - 0.5 * dir.y - 0.25 * dir.x, 0.0, 1.0));
	float orlo = smoothstep(px / largo + 0.075, 0.075, abs(abs(d) - 0.98)) * vivo;
	col = sopra(col, oro + brill * 0.4, orlo);
	float passo = 1.0053;                                 // cinque fasce fra le due estremità rotte
	float af = abs(ang - floor(ang / passo + 0.5) * passo);
	if (abs(ang) > 2.6) { af = abs(abs(ang) - PI); }
	float lungo = af * 0.80;
	float fascia = smoothstep(0.052 + px, 0.052 - px, lungo) * smoothstep(1.22 + px / largo, 1.22 - px / largo, abs(d)) * step(0.7, abs(ang));
	vec3 metallo = mix(vec3(0.280, 0.160, 0.070), vec3(0.880, 0.620, 0.330), clamp(luce * 0.85 + 0.25 * tondo, 0.0, 1.0));
	metallo *= 1.0 - 0.55 * smoothstep(px * 1.6, 0.0, abs(lungo - 0.036));
	float gemma = length(vec2(lungo, d * largo)) / 0.026;
	metallo = mix(metallo, mix(vec3(0.300, 0.040, 0.020), vec3(1.0, 0.560, 0.300), smoothstep(0.9, 0.0, length(vec2(lungo - 0.0, d * largo + 0.010)) / 0.026)), smoothstep(1.1, 0.9, gemma));
	col = sopra(col, metallo, fascia);
	// le schegge che galleggiano nel vuoto
	float su = sin(TIME * 0.7) * 0.012;
	float s1 = scheggia(p, vec2(-0.13, -0.83 + su), 0.5, vec2(0.055, 0.085));
	float s2 = scheggia(p, vec2(0.05, -0.90 - su), -0.35, vec2(0.040, 0.062));
	float s3 = scheggia(p, vec2(0.17, -0.79 + su * 0.6), 0.9, vec2(0.030, 0.048));
	float s = min(s1, min(s2, s3));
	float dentro = 1.0 - smoothstep(1.0 - px * 14.0, 1.0 + px * 14.0, s);
	vec3 cs = mix(vec3(0.360, 0.620, 0.460), vec3(0.050, 0.200, 0.150), smoothstep(-0.05, 0.05, p.x * 0.6 + p.y + 0.86));
	col = sopra(col, mix(cs, oro, smoothstep(0.62, 0.95, s) * 0.7), dentro);
	COLOR = vec4(col.rgb, col.a * COLOR.a);
}
"
