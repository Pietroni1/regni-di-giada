class_name Pezzi
extends RefCounted
## I pezzi dell'interfaccia in gioco, disegnati da codice con gli strumenti di `Stile`: chi fa un riquadro nuovo parte da qui.
##   Pezzi.scrivi(self, pos, "testo", 15, colore, 0)     scritta con l'orlo scuro (−1 da sinistra, 0 centrata, 1 da destra)
##   Pezzi.Barra.new(Pezzi.VITA, 24)                     vita, risorsa, lanci, Postura: `metti(quota, scritta)`; chi perde vita
##                                                       lascia una scia chiara che lo insegue
##   Pezzi.targa_tasto(self, pos, "M-1")                 il nome di un tasto su una targhetta
##   Pezzi.segno(self, "lama", centro, raggio, acceso)   il segno dei punti di classe
##   Pezzi.Effetto                                       un effetto attivo: icona, cornice, secondi, descrizione
##   Pezzi.descrizione(titolo, colore, righe, icona)     il contenuto di una descrizione al passaggio del mouse
##   Pezzi.Tondo.new("lama", 34)                         medaglione di classe, regno o altro emblema, col bordo del colore dato
##   Pezzi.Etichette.new(rettangolo)                     mette i nomi su una carta senza che si coprano

const VITA := Color(0.82, 0.16, 0.17)
const VITA_AMICA := Color(0.24, 0.66, 0.42)
const SCUDO := Color(0.66, 0.88, 1.0)
const POSTURA := Color(0.96, 0.80, 0.42)
const LANCIO := Color(0.98, 0.55, 0.17)
const LANCIO_MIO := Color(0.42, 0.68, 0.98)
const ESPERIENZA := Color(0.58, 0.43, 0.95)
const BUIO := Color(0.008, 0.012, 0.040, 0.92)

## Il colore dei punti di ogni classe: il segno acceso.
const PUNTI := {"lama": Color(1.0, 0.72, 0.36), "ombra": Color(1.0, 0.30, 0.42), "mietitore": Color(1.0, 0.34, 0.22), "negromante": Color(0.58, 1.0, 0.36),
	"fulmine": Color(0.45, 0.78, 1.0), "pietra": Color(0.92, 0.66, 0.36), "freccia": Color(1.0, 0.84, 0.46), "goccia": Color(1.0, 0.16, 0.20), "osso": Color(0.88, 0.92, 0.66), "anima": Color(0.44, 1.0, 0.70)}


# ------------------------------------------------------------------ scritte
## Una scritta con l'orlo; `pos` è la linea di base. Restituisce la larghezza.
static func scrivi(ci: CanvasItem, pos: Vector2, cosa: String, misura := 15, colore := Stile.TESTO, verso := -1, f: Font = null, orlo := -1) -> float:
	var q: Font = f if f != null else ThemeDB.fallback_font
	var l := q.get_string_size(cosa, HORIZONTAL_ALIGNMENT_LEFT, -1, misura).x
	var p := pos - Vector2(l * 0.5 * (verso + 1), 0.0)
	p = Vector2(roundf(p.x), roundf(p.y))
	ci.draw_string_outline(q, p, cosa, HORIZONTAL_ALIGNMENT_LEFT, -1, misura, orlo if orlo >= 0 else maxi(4, misura / 4), Color(0.006, 0.010, 0.036, 0.92 * colore.a))
	ci.draw_string(q, p, cosa, HORIZONTAL_ALIGNMENT_LEFT, -1, misura, colore)
	return l


static func larga(cosa: String, misura := 15, f: Font = null) -> float:
	return (f if f != null else ThemeDB.fallback_font).get_string_size(cosa, HORIZONTAL_ALIGNMENT_LEFT, -1, misura).x


## Dà a un'etichetta l'orlo scuro che la fa leggere sulla neve come sulla notte (per le scritte senza un riquadro dietro).
static func con_orlo(l: Label, spesso := 5) -> Label:
	l.add_theme_constant_override("outline_size", spesso)
	l.add_theme_color_override("font_outline_color", Color(0.006, 0.010, 0.036, 0.90))
	return l


## 1284 → «1.284»: i numeri lunghi si leggono a gruppi di tre.
static func migliaia(n: int) -> String:
	var s := str(absi(n))
	var o := ""
	for i in range(s.length()):
		if i > 0 and (s.length() - i) % 3 == 0:
			o += "."
		o += s[i]
	return ("-" if n < 0 else "") + o


## I secondi come si leggono in fretta: «8», «1:20», «13 m».
static func durata(s: float) -> String:
	var n := int(ceil(s))
	if n < 60:
		return str(n)
	if n < 600:
		return "%d:%02d" % [n / 60, n % 60]
	return "%d m" % (n / 60) if n < 5400 else "%d h" % roundi(n / 3600.0)


## Una targhetta scura col nome di un tasto. `pos` = angolo in alto a sinistra; restituisce quanto occupa.
static func targa_tasto(ci: CanvasItem, pos: Vector2, nome: String, misura := 14, acceso := false) -> Vector2:
	if nome == "" or nome == "—":
		return Vector2.ZERO
	var l := larga(nome, misura)
	var r := Rect2(pos, Vector2(maxf(l + 9.0, misura + 5.0), misura + 4.0))
	var s := Stile.d_smussi(r, 3.0)
	var rid := ci.get_canvas_item()
	Stile.d_riempi(rid, s, Color(0.055, 0.070, 0.165, 0.96), Color(0.018, 0.026, 0.075, 0.96))
	Stile.d_linea(rid, s, Color(Stile.ORO_CHIARO if acceso else Stile.ORO, 0.95 if acceso else 0.55), 1.0, true)
	ci.draw_string(ThemeDB.fallback_font, Vector2(roundf(r.position.x + (r.size.x - l) * 0.5), roundf(r.position.y + misura * 0.93 + 0.5)), nome, HORIZONTAL_ALIGNMENT_LEFT, -1, misura, Stile.ORO_CHIARO if acceso else Color(0.88, 0.89, 0.96))
	return r.size


## L'ombra dietro le scritte senza finestra che stanno sul bordo destro: piena sul bordo dello schermo, svanisce verso il centro,
## sopra e sotto. `r` = lo spazio delle scritte; `sfuma` = quanto è lunga la parte che svanisce a sinistra.
static func ombra_destra(ci: CanvasItem, r: Rect2, sfuma := 70.0, forza := 0.50) -> void:
	var buio := Color(0.006, 0.010, 0.036, forza)
	var xs := [r.position.x - sfuma, r.position.x, r.end.x]
	var ys := [r.position.y - 12.0, r.position.y + 8.0, r.end.y - 8.0, r.end.y + 14.0]
	var pts := PackedVector2Array()
	var tinte := PackedColorArray()
	for j in range(4):
		for i in range(3):
			pts.append(Vector2(xs[i], ys[j]))
			tinte.append(Color(buio, 0.0) if i == 0 or j == 0 or j == 3 else (Color(buio, forza * 0.8) if i == 1 else buio))
	var idx := PackedInt32Array()
	for j in range(3):
		for i in range(2):
			var k := j * 3 + i
			idx.append_array([k, k + 1, k + 4, k, k + 4, k + 3])
	RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), idx, pts, tinte)


# ------------------------------------------------------------------ forme
## Taglia una sagoma: resta quello che sta a sinistra di `x`.
static func taglia(pts: PackedVector2Array, x: float) -> PackedVector2Array:
	var o := PackedVector2Array()
	var n := pts.size()
	for i in range(n):
		var a := pts[i]
		var b := pts[(i + 1) % n]
		if a.x <= x:
			o.append(a)
		if (a.x < x and b.x > x) or (a.x > x and b.x < x):
			o.append(a.lerp(b, (x - a.x) / (b.x - a.x)))
	return o


## Lo spicchio di quadrato che manca ancora di ricarica (parte da mezzogiorno e si consuma in senso orario).
static func spicchio(r: Rect2, quota: float) -> PackedVector2Array:
	var c := r.get_center()
	var m := r.size * 0.5
	var pts := PackedVector2Array([c])
	var da := TAU * (1.0 - clampf(quota, 0.0, 1.0))
	var angoli: Array = [da]
	for k in [PI * 0.25, PI * 0.75, PI * 1.25, PI * 1.75]:
		if k > da + 0.001:
			angoli.append(k)
	angoli.append(TAU)
	for a: float in angoli:
		var v := Vector2(sin(a), -cos(a))
		pts.append(c + v * (1.0 / maxf(absf(v.x) / m.x, absf(v.y) / m.y)))
	return pts


## La forma dei punti: quella della Via, se ne ha una sua (`pts.forma` in shared/vie.js), sennò quella della classe.
static func forma_punti(cls: String, via) -> String:
	return String((Dati.VIE.get(String(via), {}) as Dictionary).get("pts", {}).get("forma", cls)) if via != null else cls


## Il segno dei punti: lame (Lama), schegge (Ombra), teschi (Mietitore), fiamme (Negromante), e le forme delle Vie. Spento resta la sagoma.
static func segno(ci: CanvasItem, cls: String, c: Vector2, r: float, acceso: bool, forza := 1.0) -> void:
	var col: Color = PUNTI.get(cls, Stile.ORO)
	var pts := PackedVector2Array()
	match cls:
		"fulmine":
			for q in [[0.30, -1.10], [-0.52, 0.12], [-0.06, 0.12], [-0.30, 1.10], [0.56, -0.24], [0.10, -0.24]]:
				pts.append(c + Vector2(q[0], q[1]) * r)
		"pietra":
			for q in [[-0.42, -0.84], [0.30, -0.95], [0.86, -0.30], [0.92, 0.44], [0.30, 0.92], [-0.52, 0.86], [-0.95, 0.24], [-0.86, -0.38]]:
				pts.append(c + Vector2(q[0], q[1]) * r)
		"freccia":
			for q in [[0.0, -1.15], [0.46, -0.42], [0.14, -0.48], [0.14, 0.42], [0.46, 0.70], [0.46, 1.10], [0.0, 0.78], [-0.46, 1.10], [-0.46, 0.70], [-0.14, 0.42], [-0.14, -0.48], [-0.46, -0.42]]:
				pts.append(c + Vector2(q[0], q[1]) * r)
		"goccia":
			for q in [[0.0, -1.15], [0.34, -0.46], [0.66, 0.12], [0.66, 0.56], [0.36, 0.94], [-0.36, 0.94], [-0.66, 0.56], [-0.66, 0.12], [-0.34, -0.46]]:
				pts.append(c + Vector2(q[0], q[1]) * r)
		"osso":
			for q in [[-0.16, -0.52], [-0.52, -0.66], [-0.56, -1.0], [-0.18, -1.08], [0.0, -0.84], [0.18, -1.08], [0.56, -1.0], [0.52, -0.66], [0.16, -0.52], [0.16, 0.52], [0.52, 0.66], [0.56, 1.0], [0.18, 1.08], [0.0, 0.84], [-0.18, 1.08], [-0.56, 1.0], [-0.52, 0.66], [-0.16, 0.52]]:
				pts.append(c + Vector2(q[0], q[1]) * r)
		"lama":
			for q in [[0, -1.05], [0.30, -0.62], [0.30, 0.30], [0.62, 0.42], [0.62, 0.60], [0.16, 0.60], [0.16, 1.0], [-0.16, 1.0], [-0.16, 0.60], [-0.62, 0.60], [-0.62, 0.42], [-0.30, 0.30], [-0.30, -0.62]]:
				pts.append(c + Vector2(q[0], q[1]) * r)
		"ombra":
			for q in [[0.10, -1.08], [0.46, -0.18], [0.16, 1.08], [-0.20, 0.42], [-0.46, -0.10]]:
				pts.append(c + Vector2(q[0], q[1]) * r)
		"mietitore":
			# un teschietto: la calotta, gli zigomi, i denti
			for q in [[-0.30, -1.0], [0.30, -1.0], [0.78, -0.62], [0.90, -0.08], [0.66, 0.36], [0.44, 0.46], [0.42, 1.0], [0.20, 1.0], [0.16, 0.74], [-0.16, 0.74], [-0.20, 1.0], [-0.42, 1.0], [-0.44, 0.46], [-0.66, 0.36], [-0.90, -0.08], [-0.78, -0.62]]:
				pts.append(c + Vector2(q[0], q[1]) * r)
		_:
			# una fiamma d'anima
			for q in [[0.12, -1.12], [0.34, -0.52], [0.72, -0.10], [0.66, 0.52], [0.28, 0.96], [-0.28, 0.96], [-0.66, 0.52], [-0.62, 0.02], [-0.30, -0.36], [-0.22, -0.02], [-0.02, -0.46]]:
				pts.append(c + Vector2(q[0], q[1]) * r)
	var rid := ci.get_canvas_item()
	if acceso:
		for k in range(3):
			ci.draw_circle(c, r * (1.75 - k * 0.32), Color(col, 0.075 * forza), true, -1.0, true)
	var orlo := PackedVector2Array(pts)
	orlo.append(pts[0])
	ci.draw_polyline(orlo, BUIO, 4.0, true)
	if acceso:
		Stile.d_riempi(rid, pts, col.lightened(0.55), col.darkened(0.12))
		ci.draw_polyline(orlo, Color(1.0, 0.97, 0.88, 0.75), 1.0, true)
	else:
		Stile.d_riempi(rid, pts, Color(0.10, 0.125, 0.25, 0.85), Color(0.05, 0.06, 0.14, 0.85))
		ci.draw_polyline(orlo, Color(0.58, 0.64, 0.85, 0.45), 1.0, true)


## Il segno di chi è: 1 = élite (due corna), 2 = boss (corona a tre punte col rombo).
static func rango(ci: CanvasItem, c: Vector2, r: float, quale: int, colore := Stile.ORO) -> void:
	var rid := ci.get_canvas_item()
	var chiaro := colore.lightened(0.45)
	if quale == 1:
		for v: float in [-1.0, 1.0]:
			var pts := PackedVector2Array()
			for q in [[0.12, 0.42], [0.62, 0.20], [0.92, -0.70], [0.98, 0.10], [0.62, 0.66], [0.12, 0.80]]:
				pts.append(c + Vector2(float(q[0]) * v, float(q[1])) * r)
			var giro := PackedVector2Array(pts)
			giro.append(pts[0])
			ci.draw_polyline(giro, BUIO, 3.6, true)
			Stile.d_riempi(rid, pts, chiaro, colore.darkened(0.15))
	else:
		var pts := PackedVector2Array()
		for q in [[-1.0, -0.42], [-0.52, 0.02], [0, -0.95], [0.52, 0.02], [1.0, -0.42], [0.76, 0.72], [-0.76, 0.72]]:
			pts.append(c + Vector2(q[0], q[1]) * r)
		var giro := PackedVector2Array(pts)
		giro.append(pts[0])
		ci.draw_polyline(giro, BUIO, 4.0, true)
		Stile.d_riempi(rid, pts, chiaro, colore.darkened(0.2))
		Stile.d_riempi(rid, Stile.d_rombo(c + Vector2(0, 0.26) * r, r * 0.20, r * 0.26), Color(0.62, 0.08, 0.12), Color(0.35, 0.03, 0.07))


# ------------------------------------------------------------------ barre
## Una barra: fondo d'inchiostro, riempimento a due toni col filo di luce, bordo sottile. Quando cala, la parte persa resta
## chiara un attimo e poi rincorre. Si ridisegna solo se cambia qualcosa.
class Barra:
	extends Control
	var colore := VITA:
		set(v):
			if v != colore:
				colore = v
				queue_redraw()
	var valore := 1.0
	var testo := ""                       # al centro
	var destra := ""
	var misura := 15
	var scosta := 0.0                     # sposta la scritta (quando un capo della barra è coperto da un medaglione)
	var smusso := 5.0
	var tacche := 0                       # righe sottili che la dividono in parti uguali
	var segni: Array = []                 # soglie (0-1) da segnare con un rombo: le fasi di un boss
	var scudo := 0.0:                     # la parte coperta da uno scudo, in coda alla vita
		set(v):
			if absf(v - scudo) > 0.001:
				scudo = v
				queue_redraw()
	var allarme := false:                 # vita bassa: respira
		set(v):
			if v != allarme:
				allarme = v
				set_process(true)
				queue_redraw()
	var bordo := Color(Stile.ORO, 0.55)
	var _scia := 1.0
	var _tregua := 0.0

	func _init(c := VITA, alta := 20.0, mis := 15) -> void:
		colore = c
		misura = mis
		custom_minimum_size = Vector2(0, alta)
		smusso = clampf(alta * 0.24, 2.0, 6.0)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_process(false)

	func metti(v: float, scritta := "", di_colpo := false) -> void:
		v = clampf(v, 0.0, 1.0)
		if v == valore and scritta == testo and not di_colpo:
			return
		if di_colpo or v >= _scia:
			_scia = v
		elif v < valore - 0.002:
			_tregua = 0.32
			set_process(true)
		valore = v
		testo = scritta
		queue_redraw()

	func _process(dt: float) -> void:
		if _tregua > 0.0:
			_tregua -= dt
		elif _scia > valore:
			_scia = maxf(valore, _scia - dt * maxf(0.35, (_scia - valore) * 3.2))
			queue_redraw()
		if allarme:
			queue_redraw()
		elif _scia <= valore:
			set_process(false)

	func _draw() -> void:
		var rid := get_canvas_item()
		var r := Rect2(Vector2.ZERO, size)
		var fuori := Stile.d_smussi(r, smusso)
		Stile.d_riempi(rid, fuori, Color(0.010, 0.014, 0.042, 0.92), Color(0.045, 0.055, 0.125, 0.92))
		var q := r.grow(-2.0)
		var s := Stile.d_smussi(q, clampf(smusso - 1.6, 0.5, q.size.y * 0.4))
		if _scia > valore + 0.001:
			var ps := Pezzi.taglia(s, q.position.x + q.size.x * _scia)
			if ps.size() > 2:
				Stile.d_riempi(rid, ps, Color(1.0, 0.90, 0.72, 0.92), Color(0.92, 0.58, 0.40, 0.92))
		if valore > 0.001:
			var x := q.position.x + q.size.x * valore
			var p := Pezzi.taglia(s, x)
			if p.size() > 2 and x > q.position.x + 0.5:
				var c := colore
				if allarme:
					c = colore.lerp(Color(1.0, 0.42, 0.36), 0.35 + 0.35 * sin(Time.get_ticks_msec() * 0.007))
				Stile.d_riempi(rid, p, c.lightened(0.16), c.darkened(0.42))
				# il lume: più chiaro nella metà alta, un filo acceso in testa e uno sul bordo che avanza
				var meta := q.position.y + q.size.y * 0.46
				var k := minf(smusso - 0.6, (meta - q.position.y) * 0.8)
				var luce := Pezzi.taglia(PackedVector2Array([Vector2(q.position.x + k, q.position.y), Vector2(q.end.x - k, q.position.y), Vector2(q.end.x, q.position.y + k), Vector2(q.end.x, meta), Vector2(q.position.x, meta), Vector2(q.position.x, q.position.y + k)]), x)
				if luce.size() > 2 and x > q.position.x + 0.5:
					Stile.d_riempi(rid, luce, Color(1, 1, 1, 0.26), Color(1, 1, 1, 0.05))
				if valore < 0.985 and size.y > 7.0:
					draw_line(Vector2(x - 0.6, q.position.y + 1.0), Vector2(x - 0.6, q.end.y - 1.0), Color(1.0, 0.95, 0.85, 0.65), 1.4)
		if scudo > 0.0:
			var da := q.position.x + q.size.x * maxf(0.0, minf(valore, 1.0 - scudo))
			var a := minf(q.end.x, da + q.size.x * scudo)
			Stile.d_riempi(rid, PackedVector2Array([Vector2(da, q.position.y), Vector2(a, q.position.y), Vector2(a, q.end.y), Vector2(da, q.end.y)]), Color(SCUDO, 0.62), Color(SCUDO, 0.22))
			draw_line(Vector2(da, q.position.y + 0.7), Vector2(a, q.position.y + 0.7), Color(1, 1, 1, 0.75), 1.4)
		for i in range(1, tacche):
			var xt := q.position.x + q.size.x * i / tacche
			draw_line(Vector2(xt, q.position.y), Vector2(xt, q.end.y), Color(0.0, 0.0, 0.03, 0.45), 1.0)
		Stile.d_linea(rid, fuori, Color(0.0, 0.0, 0.03, 0.85), 2.6, true)
		Stile.d_linea(rid, fuori, bordo, 1.1, true)
		for f in segni:
			var xs := q.position.x + q.size.x * float(f)
			var passata := valore <= float(f) + 0.001
			Stile.d_riempi(rid, Stile.d_rombo(Vector2(xs, r.end.y), 5.0, 6.0), BUIO, BUIO)
			Stile.d_riempi(rid, Stile.d_rombo(Vector2(xs, r.end.y), 3.4, 4.4), Color(0.95, 0.45, 0.30) if passata else Stile.ORO_CHIARO, Color(0.55, 0.14, 0.12) if passata else Stile.ORO)
		var y := size.y * 0.5 + misura * 0.355
		if destra != "":
			Pezzi.scrivi(self, Vector2(size.x - smusso - 5.0, y), destra, misura, Color(1, 1, 1, 0.96), 1)
		if testo != "":
			if destra != "":
				Pezzi.scrivi(self, Vector2(smusso + 5.0, y), testo, misura, Color(1, 1, 1, 0.96), -1)
			else:
				Pezzi.scrivi(self, Vector2(size.x * 0.5 + scosta, y), testo, misura, Color(1, 1, 1, 0.96), 0)


# ------------------------------------------------------------------ effetti attivi
## Un effetto attivo: l'icona in una cornice del suo colore, i secondi sotto, la descrizione passandoci sopra.
class Effetto:
	extends Control
	var icona := ""
	var oggetto := ""                     # invece dell'icona di una tecnica, il ritratto di un oggetto (decotti, fodere, talismani)
	var glifo := "?"
	var nome := ""
	var desc := ""
	var colore := Color.WHITE
	var fine := 0.0                       # orologio del gioco (ms)
	var _scritta := ""
	var _spegne := false

	func _init(lato := 34.0) -> void:
		custom_minimum_size = Vector2(lato, lato + 15.0)
		mouse_filter = Control.MOUSE_FILTER_STOP

	## `ora` in millisecondi; le auree (oltre dieci ore) non hanno conto alla rovescia.
	func tempo(ora: float) -> void:
		var s := maxf(0.0, (fine - ora) / 1000.0)
		var t := Pezzi.durata(s) if s > 0.0 and s < 36000.0 else ""
		var sta := s > 0.0 and s < 4.0
		if t != _scritta or sta or _spegne != sta:
			_scritta = t
			_spegne = sta
			queue_redraw()

	func _draw() -> void:
		var l := size.x
		var r := Rect2(Vector2.ZERO, Vector2(l, l))
		if _spegne:
			modulate.a = 0.62 + 0.38 * sin(Time.get_ticks_msec() * 0.012)
		else:
			modulate.a = 1.0
		draw_rect(r.grow(-1.0), Color(0.02, 0.025, 0.07, 0.95))
		if icona != "":
			Icone.disegna(self, icona, r.grow(-2.0))
		elif oggetto != "":
			IconeOggetti.disegna(self, oggetto, r.grow(-2.0))
		else:
			Pezzi.scrivi(self, Vector2(l * 0.5, l * 0.66), glifo, int(l * 0.55), colore, 0)
		Pezzi.cornice_icona(self, r, colore, 4.0)
		if _scritta != "":
			Pezzi.scrivi(self, Vector2(l * 0.5, l + 12.0), _scritta, 14, Color(0.96, 0.95, 0.90), 0)

	func _get_tooltip(_p: Vector2) -> String:
		return nome

	func _make_custom_tooltip(_t: String) -> Object:
		return Pezzi.descrizione(nome, colore.lerp(Color.WHITE, 0.35), [desc] if desc != "" else [], Icone.Vista.new(icona, 46.0) if icona != "" else (IconeOggetti.Vista.new(oggetto, 46.0) if oggetto != "" else null))


## La cornice di un'icona quadrata: smussa gli angoli (coprendoli) e passa un filo del colore dato.
static func cornice_icona(ci: CanvasItem, r: Rect2, colore: Color, smusso := 5.0, spesso := 1.6) -> void:
	var rid := ci.get_canvas_item()
	for a in [[r.position, 1.0, 1.0], [Vector2(r.end.x, r.position.y), -1.0, 1.0], [r.end, -1.0, -1.0], [Vector2(r.position.x, r.end.y), 1.0, -1.0]]:
		var o: Vector2 = a[0]
		var v := Vector2(a[1], a[2])
		var n := PackedVector2Array([o, o + Vector2(smusso + 1.0, 0) * v, o + Vector2(0, smusso + 1.0) * v])
		Stile.d_riempi(rid, n, Color(0.015, 0.02, 0.06), Color(0.015, 0.02, 0.06))
	var s := Stile.d_smussi(r.grow(-0.5), smusso)
	Stile.d_linea(rid, s, Color(0.0, 0.0, 0.03, 0.9), spesso + 1.8, true)
	Stile.d_linea(rid, s, colore, spesso, true)


# ------------------------------------------------------------------ descrizioni
## Il contenuto di una descrizione: icona, titolo nel carattere dei titoli, righe. Una riga può essere una stringa o
## [stringa, colore]. (Va restituito da `_make_custom_tooltip`: la cornice la mette il tema.)
static func descrizione(titolo: String, colore: Color, righe: Array, icona: Control = null, largo := 330.0, sotto := "") -> Control:
	var h := Stile.riga(12)
	if icona != null:
		icona.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		h.add_child(icona)
	var v := Stile.colonna(4)
	h.add_child(v)
	v.add_child(Stile.scritta(titolo, 21, colore))
	if sotto != "":
		v.add_child(Stile.una_riga(sotto, 15, Stile.TESTO_3))
	for q in righe:
		var cosa := String(q[0] if q is Array else q)
		if cosa.strip_edges() == "":
			continue
		var l := Stile.testo(cosa, 16, q[1] if q is Array else Stile.TESTO_2)
		l.custom_minimum_size = Vector2(minf(largo, larga(cosa, 16) + 4.0), 0)
		v.add_child(l)
	return h


## Un controllo invisibile che mostra una descrizione (per le parti disegnate a mano).
class Zona:
	extends Control
	var fa := Callable()                    # → Control, il contenuto (Pezzi.descrizione)

	func _init(f := Callable()) -> void:
		fa = f
		mouse_filter = Control.MOUSE_FILTER_PASS

	func _get_tooltip(_p: Vector2) -> String:
		return " " if fa.is_valid() else ""

	func _make_custom_tooltip(_t: String) -> Object:
		return fa.call()


# ------------------------------------------------------------------ medaglioni
## Un emblema (classe, regno…) su un disco scuro col bordo del colore dato.
class Tondo:
	extends Control
	var id := ""
	var colore := Stile.ORO
	var spento := false:
		set(v):
			spento = v
			queue_redraw()

	func _init(i := "", lato := 34.0, c := Stile.ORO) -> void:
		id = i
		colore = c
		custom_minimum_size = Vector2(lato, lato)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(c.x, c.y)
		draw_circle(c, r, BUIO, true, -1.0, true)
		draw_circle(c, r - 2.0, colore.darkened(0.62) if not spento else Color(0.10, 0.11, 0.16), true, -1.0, true)
		draw_circle(c + Vector2(0, -r * 0.25), r * 0.62, Color(colore if not spento else Color(0.4, 0.42, 0.5), 0.16), true, -1.0, true)
		var l := r * 1.36
		var a := 0.45 if spento else 1.0
		Emblemi.disegna(self, id, Rect2(c - Vector2(l, l) * 0.5, Vector2(l, l)), Color(Emblemi.LUCE, a), Color(Emblemi.MEZZO, a), Color(Emblemi.BUIO, a))
		draw_arc(c, r - 1.4, 0.0, TAU, 40, colore.lerp(Stile.ORO_CHIARO, 0.25) if not spento else Color(0.45, 0.48, 0.58), 1.7, true)


# ------------------------------------------------------------------ nomi su una carta
## Mette i nomi senza farli finire uno sull'altro: chi viene prima ha la precedenza, chi non trova posto non si scrive.
## Prima si tengono i posti delle icone (`tieni`), poi si scrivono i nomi, dal più importante.
class Etichette:
	extends RefCounted
	var dentro: Rect2
	var presi: Array[Rect2] = []

	func _init(r: Rect2) -> void:
		dentro = r.grow(-5.0)

	func tieni(p: Vector2, r: float) -> void:
		presi.append(Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0))

	func libero(r: Rect2) -> bool:
		if not dentro.encloses(r):
			return false
		for q in presi:
			if q.intersects(r):
				return false
		return true

	## `righe`: [[testo, misura, colore, coi titoli], …]. `raggio` = quanto è grande l'icona sotto il punto (0 = il nome sta sul punto).
	## Prova sotto, sopra, a destra, a sinistra; `sempre` = se è tutto preso si scrive lo stesso sotto. Vero se si è scritto.
	func metti(ci: CanvasItem, p: Vector2, righe: Array, raggio := 0.0, sempre := false) -> bool:
		var l := 0.0
		var h := 0.0
		for r in righe:
			l = maxf(l, Pezzi.larga(r[0], r[1], Stile.titoli() if r[3] else null))
			h += float(r[1]) * 1.17
		var prove := [[Vector2(-l * 0.5, -h * 0.5), 0]]
		if raggio > 0.0:
			prove = [[Vector2(-l * 0.5, raggio + 1.0), 0], [Vector2(-l * 0.5, -raggio - h - 1.0), 0], [Vector2(raggio + 5.0, -h * 0.5), -1], [Vector2(-raggio - 5.0 - l, -h * 0.5), 1]]
		var dove: Array = []
		for q in prove:
			if libero(Rect2(p + q[0], Vector2(l, h)).grow_individual(4.0, 0.0, 4.0, 1.0)):
				dove = q
				break
		if dove.is_empty():
			if not sempre:
				return false
			dove = prove[0]
		var a: Vector2 = p + dove[0]
		presi.append(Rect2(a, Vector2(l, h)).grow_individual(4.0, 0.0, 4.0, 1.0))
		var y := a.y
		for r in righe:
			var m: int = r[1]
			Pezzi.scrivi(ci, Vector2(a.x + l * 0.5 * (int(dove[1]) + 1), y + m * 0.93), r[0], m, r[2], dove[1], Stile.titoli() if r[3] else null, 6 if r[3] else 5)
			y += m * 1.17
		return true


# ------------------------------------------------------------------ nelle finestre
## Il titoletto di una parte: la scritta e un filo che svanisce verso destra.
static func capitolo(cosa: String, colore := Stile.ORO, misura := 19) -> HBoxContainer:
	var h := Stile.riga(10)
	h.add_child(Stile.scritta(cosa, misura, colore))
	var f := Stile.molla()
	f.draw.connect(func() -> void:
		var y := roundf(f.size.y * 0.5) + 0.5
		Stile.d_linea_sfumata(f.get_canvas_item(), PackedVector2Array([Vector2(0, y), Vector2(f.size.x, y)]), PackedColorArray([Color(colore, 0.60), Color(colore, 0.0)]), 1.2))
	h.add_child(f)
	return h


## Più cose su una riga, separate da un puntino: [[testo, colore], …]. Le voci vuote si saltano.
static func puntini(voci: Array, misura := 15) -> HBoxContainer:
	var h := Stile.riga(8)
	for v in voci:
		if String(v[0]) == "":
			continue
		if h.get_child_count() > 0:
			h.add_child(Stile.una_riga("·", misura, Stile.TESTO_3))
		h.add_child(Stile.una_riga(String(v[0]), misura, v[1]))
	return h


## Una riga «nome … valore».
static func dato(nome: String, valore: String, colore := Stile.TESTO, misura := 17) -> HBoxContainer:
	var h := Stile.riga(12)
	var a := Stile.una_riga(nome, misura, Stile.TESTO_2)
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(a)
	h.add_child(Stile.una_riga(valore, misura, colore))
	return h


## Un pulsante che chiede conferma da sé: al primo clic la scritta diventa `domanda`, al secondo (entro 3 secondi) fa `su`.
static func sicuro(cosa: String, tipo: String, domanda: String, su: Callable) -> Button:
	var b := Stile.pulsante(cosa, tipo)
	b.pressed.connect(func() -> void:
		if b.has_meta("sicuro"):
			b.remove_meta("sicuro")
			b.text = String(b.get_meta("cosa", cosa))
			su.call()
			return
		b.set_meta("cosa", b.text)
		b.set_meta("sicuro", Time.get_ticks_msec())
		b.text = domanda
		await b.get_tree().create_timer(3.0).timeout
		if is_instance_valid(b) and b.has_meta("sicuro") and Time.get_ticks_msec() - int(b.get_meta("sicuro")) >= 2900:
			b.remove_meta("sicuro")
			b.text = String(b.get_meta("cosa", cosa)))
	return b


## Tael: la moneta e la cifra. `metti(n, bastano)`: rossi se non bastano.
class Tael:
	extends HBoxContainer
	var scritta: Label
	var dopo := ""                        # parole dopo la cifra

	func _init(n := 0, misura := 18, titoli := false) -> void:
		add_theme_constant_override("separation", 5)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var e := Emblemi.Vista.new("moneta", misura * 1.35)
		e.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		add_child(e)
		scritta = Stile.scritta("", misura, Stile.ORO_CHIARO) if titoli else Stile.una_riga("", misura, Stile.ORO_CHIARO)
		add_child(scritta)
		metti(n)

	func metti(n: int, bastano := true) -> void:
		scritta.text = Pezzi.migliaia(n) + dopo
		if not bastano or scritta.has_meta("rosso"):
			scritta.add_theme_color_override("font_color", Stile.ORO_CHIARO if bastano else Oggetti.PEGGIO)
			scritta.set_meta("rosso", not bastano)
