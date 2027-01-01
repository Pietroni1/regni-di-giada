class_name Stile
extends RefCounted
## Lo stile dell'interfaccia, pietra e bronzo (lo stile antico, `note/stile-antico.md`): tavolozza, caratteri, tema (cornici, pulsanti, campi, cursori, barre) e i pezzi pronti che un
## tema da solo non sa fare. I fondi sono d'ardesia (texture/antico/pannello.png, moltiplicata per il colore), i fili di bronzo a due luci, negli angoli le borchie.
## I nomi dei colori sono rimasti quelli della «notte incantata» di prima (NOTTE, GIADA…): li usano tutte le finestre.
##
## In una finestra nuova:
##   radice.theme = Stile.tema()              al primo Control del ramo: da lì in giù pulsanti, campi e cornici sono già questi
##   PanelContainer.new()                     cornice notturna col filo d'oro e gli angoli lavorati; per i riquadri dentro
##                                            un'altra cornice: theme_type_variation = "Riquadro"
##   Stile.pulsante("Entra", "Grande")        giada, l'azione principale: una sola per schermata
##   Stile.pulsante("Cambia aspetto")         blu notte, tutte le altre · "Piccolo" · "Pericolo" (rosso) · "Testo" (senza fondo)
##   Stile.segmenti(["Bassa", "Alta"], 0, f)  una scelta fra poche voci, in fila
##   Stile.titolo("Regno del Drago", 34)      carattere dei titoli in oro sfumato
##   Stile.testo("…", 16, Stile.TESTO_2)      carattere di sempre, va a capo da solo
##   Stile.Carta                              scheda grande da scegliere (personaggi, regni…): il contenuto va in `dentro`
##   Stile.Scorri                             colonna che scorre solo quando non ci sta
##   Stile.Campo · Cursore · Campione · Fregio · Attesa · Messaggio · Velatura    campo con etichetta ed errore, cursore con
##                                            gli estremi, campione di colore, riga col rombo, il segno che gira mentre si
##                                            aspetta, riquadro d'errore, ombra sfumata dietro una colonna di testo
##   Stile.Cartiglio                          fondo di un nome sopra la scena, che svanisce ai lati (StyleBox di un pannello)
##   Stile.sonoro(b, "ui_indietro")           suoni e manina su un pulsante disegnato a mano (quelli di `pulsante` li hanno già)
##   Stile.fuoco(controllo)                   gli dà la tastiera (al fotogramma dopo); nell'`_input` della finestra chiamare
##                                            Stile.guarda(ev, get_viewport()): il contorno verde si vede solo a chi usa i tasti
## Misure: la finestra logica è alta 900; sotto i 15 punti a 1280×720 non si legge più.

# ------------------------------------------------------------------ tavolozza
const NOTTE := Color(0.066, 0.052, 0.042)            # fondo dei pannelli, in basso
const NOTTE_ALTA := Color(0.170, 0.138, 0.110)       # fondo dei pannelli, in alto
const POZZO := Color(0.026, 0.019, 0.015)            # campi e incavi
const ORO := Color(0.80, 0.62, 0.33)                 # lo stesso di Hud.ORO
const ORO_CHIARO := Color(0.98, 0.88, 0.66)
const ORO_SCURO := Color(0.36, 0.25, 0.13)
const FILO := Color(0.62, 0.50, 0.34)                # i fili di ciò che è vuoto, fermo o non scelto: sempre con poca alfa
const GIADA := Color(0.80, 0.33, 0.13)
const GIADA_CHIARA := Color(1.0, 0.72, 0.42)
const GIADA_SCURA := Color(0.26, 0.085, 0.045)
const LUNA := Color(0.95, 0.88, 0.76)
const TESTO := Color(0.94, 0.90, 0.82)
const TESTO_2 := Color(0.80, 0.73, 0.62)             # spiegazioni
const TESTO_3 := Color(0.70, 0.62, 0.51)             # note e voci spente
const BRACE := Color(1.0, 0.56, 0.44)                # errori
const CORPO := 17                                    # misura dei testi

## Il colore delle classi (lo stesso del contatore dei danni, un poco più acceso) e quello dei regni.
const CLASSI := {"lama": Color(0.90, 0.36, 0.27), "ombra": Color(0.62, 0.40, 0.90), "mietitore": Color(0.86, 0.77, 0.58), "negromante": Color(0.50, 0.86, 0.34)}

## Il contorno verde di «dove si trova la tastiera» si vede solo a chi la usa: lo decide `guarda`.
static var con_tasti := false

static var _titoli: FontFile
static var _tema: Theme
static var _ori := {}


static func classe(id: String) -> Color:
	return CLASSI.get(id, ORO)


## Il colore di un regno; `sulla_notte` lo schiarisce quanto basta perché ci si possa scrivere un nome.
static func regno(id: String, sulla_notte := false) -> Color:
	var c := Dati.colore(Dati.KINGDOMS.get(id, {}).get("hex", 0xdbb866))
	return c.lerp(Color(1.0, 0.95, 0.9), 0.28) if sulla_notte else c


## Da chiamare nell'`_input` di una schermata: Tab e frecce accendono il contorno della tastiera, un clic lo spegne.
static func guarda(ev: InputEvent, dove: Viewport) -> void:
	var prima := con_tasti
	if ev is InputEventMouseButton and ev.pressed:
		con_tasti = false
	elif ev is InputEventKey and ev.pressed and (ev as InputEventKey).keycode in [KEY_TAB, KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]:
		con_tasti = true
	if prima != con_tasti and dove.gui_get_focus_owner() != null:
		dove.gui_get_focus_owner().queue_redraw()


## Vero se il controllo ha la tastiera e lo si deve far vedere (per chi si disegna da sé).
static func a_fuoco(c: Control) -> bool:
	return con_tasti and c.has_focus()


# ------------------------------------------------------------------ caratteri
## Il carattere dei titoli (Amarante, licenza OFL: vedi font/LEGGIMI.md). Solo titoli, nomi e pulsanti: mai testi lunghi.
static func titoli() -> FontFile:
	if _titoli == null:
		_titoli = _carattere("res://font/titoli.woff2")
	return _titoli


## Come Impostazioni._metti_font: il file se c'è (funziona anche senza passare dall'editor), sennò la risorsa importata
## (negli eseguibili esportati c'è solo quella).
static func _carattere(percorso: String) -> FontFile:
	var f: FontFile = null
	if FileAccess.file_exists(percorso):
		var dati := FileAccess.get_file_as_bytes(percorso)
		if not dati.is_empty():
			f = FontFile.new()
			f.data = dati
	if f == null:
		var ris := load(percorso) as FontFile
		if ris == null:
			return ThemeDB.fallback_font as FontFile
		f = ris.duplicate() as FontFile
	f.fallbacks = [ThemeDB.fallback_font]
	f.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	f.hinting = TextServer.HINTING_NONE
	f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_AUTO
	return f


## Un titolo in oro sfumato, con l'orlo scuro che lo stacca da qualunque sfondo.
static func titolo(scritta: String, misura := 30, centrato := false, alto := ORO_CHIARO, basso := ORO) -> Label:
	var l := Label.new()
	l.text = scritta
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.add_theme_font_override("font", titoli())
	l.add_theme_font_size_override("font_size", misura)
	l.add_theme_constant_override("line_spacing", 0)
	l.add_theme_constant_override("outline_size", maxi(3, int(misura * 0.17)))
	l.add_theme_color_override("font_outline_color", Color(0.018, 0.010, 0.008, 0.88))
	l.material = oro(misura, alto, basso)
	if centrato:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## Un testo nel carattere di sempre. Va a capo da solo; `righe` > 0 lo taglia coi puntini dopo quelle righe.
static func testo(scritta: String, misura := CORPO, colore := TESTO, centrato := false, righe := 0) -> Label:
	var l := Label.new()
	l.text = scritta
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", misura)
	l.add_theme_color_override("font_color", colore)
	if centrato:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if righe == 1:
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	elif righe > 1:
		l.max_lines_visible = righe              # niente puntini: con quelli l'etichetta non chiede più altezza
	return l


## Un testo che occupa sempre `righe` righe e, se non ci sta, finisce coi puntini (le schede tutte alte uguali).
static func testo_breve(scritta: String, misura: int, colore: Color, righe: int, interlinea := 0) -> Label:
	var l := testo(scritta, misura, colore)
	l.max_lines_visible = righe
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_WORD_ELLIPSIS
	l.add_theme_constant_override("line_spacing", interlinea)
	l.custom_minimum_size.y = ceilf(righe * tema().default_font.get_height(misura) + (righe - 1) * interlinea + 1.0)
	return l


## Un testo su una riga sola, largo quanto serve (dentro le righe: `testo` va a capo e lì si schiaccerebbe).
static func una_riga(scritta: String, misura := CORPO, colore := TESTO, centrato := false) -> Label:
	var l := testo(scritta, misura, colore, centrato)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l


## Dà la tastiera a un controllo appena messo a schermo (al fotogramma dopo; se intanto è sparito, niente).
static func fuoco(c: Control) -> void:
	if c == null:
		return
	(func() -> void:
		if is_instance_valid(c) and c.is_visible_in_tree():
			c.grab_focus()).call_deferred()


## Una riga breve nel carattere dei titoli, in tinta unita (nomi, voci, numeri).
static func scritta(cosa: String, misura := 22, colore := ORO_CHIARO, centrato := false) -> Label:
	var l := testo(cosa, misura, colore, centrato)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.add_theme_font_override("font", titoli())
	return l


## Materiale dei titoli: oro chiaro in alto, più caldo in basso, un filo di luce a metà e ogni tanto un brillio che passa.
## L'orlo (scuro) resta com'è.
static func oro(misura: int, alto := ORO_CHIARO, basso := ORO) -> ShaderMaterial:
	var k := "%d|%s|%s" % [misura, alto.to_html(), basso.to_html()]
	if not _ori.has(k):
		if not _ori.has("sh"):
			var sh := Shader.new()
			sh.code = _ORO_SHADER
			_ori["sh"] = sh
		var m := ShaderMaterial.new()
		m.shader = _ori["sh"]
		var ts := TextServerManager.get_primary_interface()
		var rid: RID = titoli().get_rids()[0]
		var su := ts.font_get_ascent(rid, misura)
		m.set_shader_parameter("alto", alto)
		m.set_shader_parameter("basso", basso)
		m.set_shader_parameter("y0", su - misura * 0.74)
		m.set_shader_parameter("y1", su + misura * 0.06)
		m.set_shader_parameter("riga", su + ts.font_get_descent(rid, misura))
		m.set_shader_parameter("largo", misura * 1.1)
		_ori[k] = m
	return _ori[k]


const _ORO_SHADER := "
shader_type canvas_item;
uniform vec4 alto : source_color;
uniform vec4 basso : source_color;
uniform float y0;
uniform float y1;
uniform float riga;
uniform float largo;
varying vec2 p;
void vertex() { p = VERTEX; }
void fragment() {
	float orlo = step(COLOR.r + COLOR.g + COLOR.b, 0.7);
	float t = clamp((mod(p.y, riga) - y0) / (y1 - y0), 0.0, 1.0);
	vec3 c = mix(alto.rgb, basso.rgb, smoothstep(0.1, 1.0, t));
	c += (vec3(1.0, 0.98, 0.9) - c) * 0.55 * exp(-pow((t - 0.40) * 7.0, 2.0));
	float passa = fract(TIME * 0.09) * largo * 40.0;
	c += vec3(0.5, 0.48, 0.4) * exp(-pow((p.x - p.y * 0.5 - passa) / largo, 2.0));
	COLOR.rgb = mix(c, COLOR.rgb, orlo);
}
"


# ------------------------------------------------------------------ mattoni di disegno (per StyleBox e _draw di chiunque)
## Rettangolo con una tacca a gradino in ogni angolo: la sagoma di tutte le cornici.
static func d_tacche(r: Rect2, t: float) -> PackedVector2Array:
	t = _angolo(r, t)
	var a := r.position
	var b := r.end
	return PackedVector2Array([Vector2(a.x + t, a.y), Vector2(b.x - t, a.y), Vector2(b.x - t, a.y + t), Vector2(b.x, a.y + t),
			Vector2(b.x, b.y - t), Vector2(b.x - t, b.y - t), Vector2(b.x - t, b.y), Vector2(a.x + t, b.y),
			Vector2(a.x + t, b.y - t), Vector2(a.x, b.y - t), Vector2(a.x, a.y + t), Vector2(a.x + t, a.y + t)])


## L'angolo che ci sta: in un riquadro più piccolo dei suoi tagli i lati si incrocerebbero.
static func _angolo(r: Rect2, t: float) -> float:
	return minf(t, maxf(0.0, minf(r.size.x, r.size.y)) * 0.48)


## Rettangolo con gli angoli tagliati: pulsanti, campi e schede.
static func d_smussi(r: Rect2, t: float) -> PackedVector2Array:
	t = _angolo(r, t)
	var a := r.position
	var b := r.end
	return PackedVector2Array([Vector2(a.x + t, a.y), Vector2(b.x - t, a.y), Vector2(b.x, a.y + t), Vector2(b.x, b.y - t),
			Vector2(b.x - t, b.y), Vector2(a.x + t, b.y), Vector2(a.x, b.y - t), Vector2(a.x, a.y + t)])


static func d_rombo(c: Vector2, rx: float, ry: float) -> PackedVector2Array:
	return PackedVector2Array([c + Vector2(0, -ry), c + Vector2(rx, 0), c + Vector2(0, ry), c + Vector2(-rx, 0)])


## I blu notte sparsi nelle finestre (l'interfaccia era così) diventano pietra scura; gli altri colori restano loro.
static func terra(c: Color) -> Color:
	if c.b <= c.r * 1.12 or c.b <= c.g * 1.02:
		return c
	var quanto := clampf((c.b - c.r) / maxf(c.b, 0.01) * 1.6, 0.0, 1.0) * (1.0 - smoothstep(0.38, 0.62, c.b))
	var l := (c.r * 0.30 + c.g * 0.45 + c.b * 0.25) * 1.12
	return c.lerp(Color(l * 1.30, l * 1.02, l * 0.80, c.a), quanto)


const LASTRA := Vector2(1600, 1024)           # la pietra dei pannelli, già stesa: un pannello più grande non c'è
static var _lastra: ImageTexture
static func lastra() -> ImageTexture:
	if _lastra == null:
		var im := Mondo.leggi_immagine("res://texture/antico/pannello.png")
		im.convert(Image.FORMAT_L8)
		im.resize(256, 256, Image.INTERPOLATE_NEAREST)
		var tutta := Image.create_empty(int(LASTRA.x), int(LASTRA.y), false, Image.FORMAT_L8)
		for y in range(0, int(LASTRA.y), 256):
			for x in range(0, int(LASTRA.x), 256):
				tutta.blit_rect(im, Rect2i(0, 0, 256, 256), Vector2i(x, y))
		_lastra = ImageTexture.create_from_image(tutta)
	return _lastra


## Riempie una sagoma di pietra, con una sfumatura dall'alto in basso (o da sinistra a destra).
static func d_riempi(ci: RID, pts: PackedVector2Array, alto: Color, basso: Color, di_lato := false) -> void:
	if pts.is_empty():
		return
	alto = terra(alto)
	basso = terra(basso)
	var tutto := Rect2(pts[0], Vector2.ZERO)
	for p in pts:
		tutto = tutto.expand(p)
	if tutto.size.x < 0.1 or tutto.size.y < 0.1:      # un riquadro appena nato, senza ancora una misura: Godot si lamenterebbe
		return
	if absf(tutto.position.x) > 30000.0 or absf(tutto.position.y) > 30000.0:      # sopra la testa di chi sta accanto alla visuale: finisce a duecentomila pixel, dove i conti non tornano più
		return
	var da := tutto.position.x if di_lato else tutto.position.y
	var a := tutto.end.x if di_lato else tutto.end.y
	var colori := PackedColorArray()
	var dove := PackedVector2Array()
	var di_pietra := tutto.size.x > 26.0 and tutto.size.y > 14.0 and tutto.size.x < LASTRA.x and tutto.size.y < LASTRA.y
	for p in pts:
		var col := alto.lerp(basso, ((p.x if di_lato else p.y) - da) / maxf(1.0, a - da))
		colori.append(Color(col.r * 1.22, col.g * 1.22, col.b * 1.22, col.a) if di_pietra else col)
		if di_pietra:
			dove.append((p - tutto.position) / LASTRA)
	if di_pietra:
		RenderingServer.canvas_item_add_polygon(ci, pts, colori, dove, lastra().get_rid())
	else:
		RenderingServer.canvas_item_add_polygon(ci, pts, colori)


## Una linea; `chiusa` la richiude partendo da metà del primo lato, così la giunta non si vede.
static func d_linea(ci: RID, pts: PackedVector2Array, colore: Color, spessa := 1.3, chiusa := false) -> void:
	var q := pts
	if chiusa:
		var m := (pts[0] + pts[1]) * 0.5
		q = PackedVector2Array([m])
		for i in range(1, pts.size()):
			q.append(pts[i])
		q.append(pts[0])
		q.append(m)
	var colori := PackedColorArray()
	colori.resize(q.size())
	colori.fill(colore)
	RenderingServer.canvas_item_add_polyline(ci, q, colori, spessa, true)


## Linea con un colore per punto (per i fili che sfumano).
static func d_linea_sfumata(ci: RID, pts: PackedVector2Array, colori: PackedColorArray, spessa := 1.3) -> void:
	RenderingServer.canvas_item_add_polyline(ci, pts, colori, spessa, true)


## Ombra (o bagliore) morbida attorno a un rettangolo.
static func d_ombra(ci: RID, r: Rect2, misura: float, colore: Color, raggio := 5.0) -> void:
	var giri := [_tondo(r, raggio), _tondo(r.grow(misura * 0.38), raggio + misura * 0.38), _tondo(r.grow(misura), raggio + misura)]
	var forze := [1.0, 0.36, 0.0]
	var n: int = giri[0].size()
	var pts := PackedVector2Array()
	var colori := PackedColorArray()
	var idx := PackedInt32Array()
	for g in range(3):
		pts.append_array(giri[g])
		for i in range(n):
			colori.append(Color(colore, colore.a * float(forze[g])))
	for g in range(2):
		for i in range(n):
			var j := (i + 1) % n
			idx.append_array([g * n + i, g * n + j, (g + 1) * n + i, g * n + j, (g + 1) * n + j, (g + 1) * n + i])
	RenderingServer.canvas_item_add_triangle_array(ci, idx, pts, colori)


static func _tondo(r: Rect2, raggio: float) -> PackedVector2Array:
	var o := PackedVector2Array()
	var q := minf(raggio, minf(r.size.x, r.size.y) * 0.5)
	var centri := [Vector2(r.end.x - q, r.position.y + q), Vector2(r.end.x - q, r.end.y - q), Vector2(r.position.x + q, r.end.y - q), Vector2(r.position.x + q, r.position.y + q)]
	for a in range(4):
		for i in range(6):
			o.append(centri[a] + Vector2.from_angle(-PI * 0.5 + (a + i / 5.0) * PI * 0.5) * q)
	return o


## Il filo di una cornice: pieno verso gli angoli, più tenue a metà dei lati.
static func d_filo(ci: RID, r: Rect2, t: float, colore: Color, spesso := 1.4, meta := 0.5) -> void:
	# sotto, la fascia di bronzo: un orlo nero, il corpo scuro, e una luce sola dall'alto a sinistra
	d_linea(ci, d_tacche(r, t), Color(0.030, 0.020, 0.014, colore.a), spesso + 4.6, true)
	d_linea(ci, d_tacche(r, t), Color(colore.darkened(0.52), colore.a), spesso + 2.4, true)
	meta = maxf(meta, 0.62)
	var s := d_tacche(r, t)
	var tenue := Color(colore, colore.a * meta)
	for q in [[0, 1], [3, 4], [6, 7], [9, 10]]:
		var a: Vector2 = s[q[0]]
		var b: Vector2 = s[q[1]]
		d_linea_sfumata(ci, PackedVector2Array([a, (a + b) * 0.5, b]), PackedColorArray([colore, tenue, colore]), spesso)
	for q in [[1, 2, 3], [4, 5, 6], [7, 8, 9], [10, 11, 0]]:
		d_linea(ci, PackedVector2Array([s[q[0]], s[q[1]], s[q[2]]]), colore, spesso)


## Gli angoli lavorati: una piastra di bronzo con la borchia, e la greca che corre via dai due lati.
static func d_angoli(ci: RID, r: Rect2, t: float, colore: Color, lungo := 70.0) -> void:
	var l := minf(lungo, minf(r.size.x, r.size.y) * 0.42)
	var nulla := Color(colore, 0.0)
	for a in [[r.position, 1.0, 1.0], [Vector2(r.end.x, r.position.y), -1.0, 1.0], [r.end, -1.0, -1.0], [Vector2(r.position.x, r.end.y), 1.0, -1.0]]:
		var o: Vector2 = a[0]
		var v := Vector2(a[1], a[2])
		var g := t + 5.0
		d_linea_sfumata(ci, PackedVector2Array([o + Vector2(l, 6) * v, o + Vector2(g, 6) * v, o + Vector2(g, g) * v, o + Vector2(6, g) * v, o + Vector2(6, l) * v]),
				PackedColorArray([nulla, colore, colore, colore, nulla]), 1.6)
		d_linea(ci, PackedVector2Array([o + Vector2(g + 13, 11) * v, o + Vector2(g + 5, 11) * v, o + Vector2(g + 5, g + 5) * v, o + Vector2(11, g + 5) * v, o + Vector2(11, g + 13) * v]), Color(colore, colore.a * 0.6), 1.6)
		var q := o + Vector2(t * 0.5, t * 0.5) * v
		d_borchia(ci, q, minf(7.0, t * 0.72), Color(colore, 1.0))


## Una borchia di bronzo a quadretti: orlo nero, corpo, luce in alto a sinistra.
static func d_borchia(ci: RID, c: Vector2, m: float, colore: Color) -> void:
	for k in [[m + 1.6, Color(0.030, 0.020, 0.014), 0.0], [m, colore.darkened(0.55), 0.0], [m * 0.72, colore.darkened(0.12), 0.0], [m * 0.30, colore.lightened(0.45), -m * 0.26]]:
		var u: float = k[0]
		RenderingServer.canvas_item_add_rect(ci, Rect2(c + Vector2.ONE * float(k[2]) - Vector2.ONE * u, Vector2.ONE * u * 2.0), k[1])


## Qualche stella, sempre le stesse per lo stesso seme, più fitte in alto.
static func d_stelle(ci: RID, r: Rect2, quante: int, seme: int, forza := 1.0) -> void:
	var d := RandomNumberGenerator.new()
	d.seed = seme
	for i in range(quante):
		var p := r.position + Vector2(d.randf(), pow(d.randf(), 1.7)) * r.size
		var g := d.randf()
		RenderingServer.canvas_item_add_circle(ci, p, lerpf(0.5, 1.25, g * g), Color(LUNA, lerpf(0.10, 0.42, g * g) * forza), true)


# ------------------------------------------------------------------ StyleBox
## La cornice dei pannelli. `accento`: un velo di colore che scende dall'alto (il regno, la classe).
class Cornice:
	extends StyleBox
	var alto := Color(NOTTE_ALTA, 0.93)
	var basso := Color(NOTTE, 0.96)
	var filo := ORO
	var accento := Color(0, 0, 0, 0)
	var tacca := 9.0
	var angoli := true
	var ombra := 20.0
	var stelle := 0

	func _init(margine := 22.0) -> void:
		set_content_margin_all(margine)

	func _draw(ci: RID, r: Rect2) -> void:
		if ombra > 0.0:
			Stile.d_ombra(ci, r.grow(-3.0), ombra, Color(0.008, 0.004, 0.003, 0.55))
		var q := r.grow(-1.0)
		Stile.d_riempi(ci, Stile.d_tacche(q, tacca), alto, basso)
		if accento.a > 0.0:
			var a := q.position
			var b := Vector2(q.end.x, a.y + minf(q.size.y - tacca, 260.0))
			Stile.d_riempi(ci, PackedVector2Array([Vector2(a.x + tacca, a.y), Vector2(b.x - tacca, a.y), Vector2(b.x - tacca, a.y + tacca), Vector2(b.x, a.y + tacca),
					b, Vector2(a.x, b.y), Vector2(a.x, a.y + tacca), a + Vector2(tacca, tacca)]), accento, Color(accento, 0.0))
		if stelle > 0:
			Stile.d_stelle(ci, q.grow(-14.0), int(stelle * clampf(q.get_area() / 160000.0, 0.25, 1.6)), int(q.size.x) * 7 + 3, 0.8)
		Stile.d_filo(ci, q, tacca, Color(filo, 0.95), 1.6, 0.62)
		if angoli:
			Stile.d_angoli(ci, q, tacca, Color(filo, 0.55))


## Il riquadro dentro una cornice: incavo leggero, filo appena visibile.
class Riquadro:
	extends StyleBox
	var fondo := Color(POZZO, 0.55)
	var filo := Color(0.62, 0.48, 0.30, 0.42)
	var accento := Color(0, 0, 0, 0)            # da sinistra
	var smusso := 6.0

	func _init(margine := 14.0) -> void:
		set_content_margin_all(margine)

	func _draw(ci: RID, r: Rect2) -> void:
		var s := Stile.d_smussi(r.grow(-1.0), smusso)
		Stile.d_riempi(ci, s, fondo, Color(fondo, fondo.a * 0.8))
		if accento.a > 0.0:
			Stile.d_riempi(ci, s, accento, Color(accento, 0.0), true)
		Stile.d_linea(ci, s, filo, 1.1, true)


## Il corpo di pulsanti e schede.
class Targa:
	extends StyleBox
	var alto := Color(0.250, 0.200, 0.155, 0.95)
	var basso := Color(0.105, 0.080, 0.060, 0.97)
	var filo := Color(ORO, 0.62)
	var spesso := 1.3
	var smusso := 7.0
	var bagliore := Color(0, 0, 0, 0)            # luce attorno
	var riflesso := 0.07                         # luce sul bordo alto
	var rombi := false                           # i due rombi ai lati (pulsante grande)
	var accento := Color(0, 0, 0, 0)             # velo di colore da sinistra (schede)
	var tratti := false                          # filo tratteggiato (posto vuoto)
	var solo_tasti := false                      # contorno della tastiera: vedi Stile.guarda

	func _init(margine_x := 20.0, margine_y := 8.0) -> void:
		content_margin_left = margine_x
		content_margin_right = margine_x
		content_margin_top = margine_y
		content_margin_bottom = margine_y

	func _draw(ci: RID, r: Rect2) -> void:
		if solo_tasti and not Stile.con_tasti:
			return
		if bagliore.a > 0.0:
			Stile.d_ombra(ci, r.grow(-2.0), 15.0, bagliore, 6.0)
		var q := r.grow(-1.0)
		var s := Stile.d_smussi(q, smusso)
		if alto.a > 0.0:
			Stile.d_riempi(ci, s, alto, basso)
		if accento.a > 0.0:
			Stile.d_riempi(ci, s, accento, Color(accento, 0.0), true)
		if riflesso > 0.0 and q.size.y * 0.46 > smusso + 0.5 and q.size.x > smusso * 2.0 + 0.5:      # un riquadro ancora vuoto è alto sedici punti: il poligono si incrocerebbe
			var m := q.position.y + q.size.y * 0.46
			var luce := PackedVector2Array([Vector2(q.position.x + smusso, q.position.y + 1), Vector2(q.end.x - smusso, q.position.y + 1), Vector2(q.end.x, q.position.y + smusso + 1), Vector2(q.end.x, m), Vector2(q.position.x, m), Vector2(q.position.x, q.position.y + smusso + 1)])
			Stile.d_riempi(ci, luce, Color(1, 1, 1, riflesso), Color(1, 1, 1, 0.0))
		if tratti:
			var giro := s.duplicate()
			giro.append(s[0])
			for i in range(giro.size() - 1):
				var a: Vector2 = giro[i]
				var b: Vector2 = giro[i + 1]
				var n := maxi(1, int(a.distance_to(b) / 11.0))
				for k in range(n):
					Stile.d_linea(ci, PackedVector2Array([a.lerp(b, (k + 0.18) / n), a.lerp(b, (k + 0.78) / n)]), filo, spesso)
		elif filo.a > 0.0:
			Stile.d_linea(ci, s, Color(0.030, 0.020, 0.014, filo.a), spesso + 2.6, true)
			Stile.d_linea(ci, s, Color(filo.darkened(0.12), filo.a), spesso + 0.5, true)
		if rombi:
			var y := q.get_center().y
			for l in [[q.position.x, 1.0], [q.end.x, -1.0]]:
				var x: float = l[0]
				var v: float = l[1]
				Stile.d_linea_sfumata(ci, PackedVector2Array([Vector2(x + 7.0 * v, y), Vector2(x + 34.0 * v, y)]), PackedColorArray([filo, Color(filo, 0.0)]), 1.2)
				Stile.d_riempi(ci, Stile.d_rombo(Vector2(x, y), 6.5, 6.5), Color(ORO_CHIARO, filo.a), Color(ORO_SCURO, filo.a))
				Stile.d_linea(ci, Stile.d_rombo(Vector2(x, y), 6.5, 6.5), Color(0.050, 0.028, 0.018, 0.8), 1.0, true)


## Il fondo di un nome sopra la scena: una fascia scura che svanisce ai lati, fra due fili d'oro. Lo sfumato è morbido
## (parte e arriva piano): lineare, sulla luna, agli estremi si vedeva lo stacco.
class Cartiglio:
	extends StyleBox
	const FETTE := 6                              # in quante fettine è disegnato lo sfumato di ogni lato
	var fondo := Color(0.040, 0.028, 0.020, 0.88)
	var filo := ORO
	var sfuma := 1.0 / 3.0                        # quanta parte della larghezza svanisce, per lato (di meno se il testo è largo)

	func _init(margine_x := 40.0, margine_y := 6.0) -> void:
		content_margin_left = margine_x
		content_margin_right = margine_x
		content_margin_top = margine_y
		content_margin_bottom = margine_y

	func _draw(ci: RID, r: Rect2) -> void:
		var pts := PackedVector2Array()
		var colori := PackedColorArray()
		var idx := PackedInt32Array()
		for i in range(FETTE * 2 + 2):                # da sinistra a destra; `t` = quanto si è dentro la fascia
			var t := float(mini(i, FETTE * 2 + 1 - i)) / FETTE
			var dentro := r.size.x * sfuma * t
			var x := r.position.x + dentro if i <= FETTE else r.end.x - dentro
			var c := Color(fondo, fondo.a * smoothstep(0.0, 1.0, t))
			pts.append_array(PackedVector2Array([Vector2(x, r.position.y), Vector2(x, r.end.y)]))
			colori.append_array(PackedColorArray([c, c]))
			if i > 0:
				var k := i * 2
				idx.append_array(PackedInt32Array([k - 2, k, k + 1, k - 2, k + 1, k - 1]))
		RenderingServer.canvas_item_add_triangle_array(ci, idx, pts, colori)
		var nulla := Color(filo, 0.0)
		var m := r.get_center().x
		for y in [r.position.y + 0.5, r.end.y - 0.5]:
			Stile.d_linea_sfumata(ci, PackedVector2Array([Vector2(r.position.x, y), Vector2(m, y), Vector2(r.end.x, y)]), PackedColorArray([nulla, Color(filo, 0.95), nulla]), 1.3)
			Stile.d_riempi(ci, Stile.d_rombo(Vector2(m, y), 4.0, 4.0), ORO_CHIARO, filo)


## La linea sottile dei cursori e delle barre di scorrimento.
class Solco:
	extends StyleBox
	var colore := Color(0.52, 0.42, 0.30, 0.55)
	var spesso := 3.0
	var ritto := false

	func _init(c := Color(0.52, 0.42, 0.30, 0.55), s := 3.0, in_piedi := false) -> void:
		colore = c
		spesso = s
		ritto = in_piedi

	func _draw(ci: RID, r: Rect2) -> void:
		var m := r.get_center()
		if ritto:                                 # la barra sta a destra, staccata da ciò che scorre
			m.x = r.end.x - 3.0
		var a := Vector2(m.x, r.position.y + spesso * 0.5) if ritto else Vector2(r.position.x + spesso * 0.5, m.y)
		var b := Vector2(m.x, r.end.y - spesso * 0.5) if ritto else Vector2(r.end.x - spesso * 0.5, m.y)
		Stile.d_linea(ci, PackedVector2Array([a, b]), colore, spesso)
		RenderingServer.canvas_item_add_circle(ci, a, spesso * 0.5, colore, true)
		RenderingServer.canvas_item_add_circle(ci, b, spesso * 0.5, colore, true)


# ------------------------------------------------------------------ tema
static func tema() -> Theme:
	if _tema != null:
		return _tema
	var t := Theme.new()
	t.default_font = ThemeDB.fallback_font
	t.default_font_size = CORPO
	# pannelli
	t.set_stylebox("panel", "PanelContainer", Cornice.new())
	t.set_stylebox("panel", "Panel", Cornice.new())
	t.set_type_variation("Riquadro", "PanelContainer")
	t.set_stylebox("panel", "Riquadro", Riquadro.new())
	var sugg := Targa.new(12, 7)
	sugg.alto = Color(NOTTE_ALTA, 0.97)
	sugg.basso = Color(NOTTE, 0.98)
	sugg.riflesso = 0.0
	t.set_stylebox("panel", "TooltipPanel", sugg)
	t.set_color("font_color", "TooltipLabel", TESTO)
	t.set_font_size("font_size", "TooltipLabel", 16)
	# testi
	t.set_color("font_color", "Label", TESTO)
	t.set_constant("line_spacing", "Label", 3)
	t.set_color("default_color", "RichTextLabel", TESTO)
	# pulsanti
	_pulsanti(t, "Button", 21, Color(0.250, 0.200, 0.155, 0.95), Color(0.105, 0.080, 0.060, 0.97), Color(ORO, 0.60), Color(0.93, 0.92, 0.97), 18, 8)
	t.set_type_variation("Piccolo", "Button")
	_pulsanti(t, "Piccolo", 18, Color(0.250, 0.200, 0.155, 0.90), Color(0.105, 0.080, 0.060, 0.92), Color(ORO, 0.45), TESTO, 13, 5)
	t.set_type_variation("Grande", "Button")
	_pulsanti(t, "Grande", 29, Color(0.560, 0.165, 0.085), Color(0.235, 0.050, 0.035), Color(ORO, 0.95), ORO_CHIARO, 34, 10, true)
	t.set_type_variation("Pericolo", "Button")
	_pulsanti(t, "Pericolo", 21, Color(0.46, 0.13, 0.15), Color(0.20, 0.045, 0.075), Color(0.95, 0.55, 0.42, 0.75), Color(1.0, 0.90, 0.85), 18, 8)
	# scelte in fila: accese quando sono premute (toggle_mode)
	t.set_type_variation("Voce", "Button")
	_pulsanti(t, "Voce", 19, Color(0.175, 0.140, 0.110, 0.80), Color(0.090, 0.070, 0.054, 0.85), Color(0.62, 0.50, 0.34, 0.40), TESTO_2, 12, 6)
	var acceso := Targa.new(12, 6)
	acceso.alto = Color(0.430, 0.150, 0.080)
	acceso.basso = Color(0.200, 0.060, 0.038)
	acceso.filo = Color(ORO, 0.95)
	t.set_stylebox("pressed", "Voce", acceso)
	t.set_stylebox("hover_pressed", "Voce", acceso)
	t.set_color("font_pressed_color", "Voce", ORO_CHIARO)
	t.set_color("font_hover_pressed_color", "Voce", ORO_CHIARO)
	# solo testo: i comandi secondari
	t.set_type_variation("Testo", "Button")
	_pulsanti(t, "Testo", 19, Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0), TESTO_2, 8, 4)
	for s in ["normal", "hover", "pressed", "disabled"]:
		var v := StyleBoxEmpty.new()
		v.set_content_margin_all(6)
		t.set_stylebox(s, "Testo", v)
	# campi
	var campo := Targa.new(14, 8)
	campo.alto = Color(POZZO, 0.88)
	campo.basso = Color(POZZO.lightened(0.035), 0.88)
	campo.filo = Color(0.62, 0.50, 0.34, 0.55)
	campo.riflesso = 0.0
	campo.smusso = 5.0
	t.set_stylebox("normal", "LineEdit", campo)
	var vivo: Targa = campo.duplicate()
	vivo.alto = Color.TRANSPARENT
	vivo.filo = GIADA
	vivo.spesso = 1.8
	vivo.smusso = 5.0
	vivo.riflesso = 0.0
	vivo.bagliore = Color(GIADA, 0.30)
	t.set_stylebox("focus", "LineEdit", vivo)
	t.set_stylebox("read_only", "LineEdit", campo)
	t.set_color("font_color", "LineEdit", Color(0.97, 0.97, 1.0))
	t.set_color("font_placeholder_color", "LineEdit", TESTO_3)
	t.set_color("caret_color", "LineEdit", ORO_CHIARO)
	t.set_color("selection_color", "LineEdit", Color(GIADA, 0.42))
	t.set_font_size("font_size", "LineEdit", 19)
	t.set_constant("caret_width", "LineEdit", 2)
	# cursori
	t.set_stylebox("slider", "HSlider", Solco.new())
	t.set_stylebox("grabber_area", "HSlider", Solco.new(Color(GIADA, 0.9)))
	t.set_stylebox("grabber_area_highlight", "HSlider", Solco.new(GIADA_CHIARA))
	t.set_icon("grabber", "HSlider", _rombo(11, ORO_CHIARO, ORO, ORO_SCURO))
	t.set_icon("grabber_highlight", "HSlider", _rombo(12, Color.WHITE, ORO_CHIARO, ORO))
	t.set_icon("grabber_disabled", "HSlider", _rombo(11, TESTO_3, TESTO_3, NOTTE_ALTA))
	# barre di scorrimento
	for b in ["VScrollBar", "HScrollBar"]:
		var ritta: bool = b == "VScrollBar"
		var canale := Solco.new(Color(0.52, 0.42, 0.30, 0.22), 2.0, ritta)
		canale.set_content_margin_all(5)
		if ritta:
			canale.content_margin_left = 10
			canale.content_margin_right = 4
		t.set_stylebox("scroll", b, canale)
		t.set_stylebox("scroll_focus", b, canale)
		t.set_stylebox("grabber", b, Solco.new(Color(ORO, 0.55), 4.0, ritta))
		t.set_stylebox("grabber_highlight", b, Solco.new(Color(ORO, 0.9), 5.0, ritta))
		t.set_stylebox("grabber_pressed", b, Solco.new(ORO_CHIARO, 5.0, ritta))
	t.set_stylebox("panel", "ScrollContainer", StyleBoxEmpty.new())
	# menu a comparsa (clic su un nome)
	var mp := Targa.new(10, 8)
	mp.alto = Color(NOTTE_ALTA, 0.98)
	mp.basso = Color(NOTTE, 0.99)
	mp.riflesso = 0.0
	t.set_stylebox("panel", "PopupMenu", mp)
	var mv := Targa.new(8, 3)
	mv.alto = Color(0.430, 0.150, 0.080)
	mv.basso = Color(0.200, 0.060, 0.038)
	mv.filo = Color(ORO, 0.75)
	mv.smusso = 4.0
	t.set_stylebox("hover", "PopupMenu", mv)
	for l in ["separator", "labeled_separator_left", "labeled_separator_right"]:
		var sl := StyleBoxLine.new()
		sl.color = Color(ORO, 0.40)
		sl.grow_begin = -4
		sl.grow_end = -4
		t.set_stylebox(l, "PopupMenu", sl)
	t.set_font("font_separator", "PopupMenu", titoli())
	t.set_font_size("font_separator_size", "PopupMenu", 19)
	t.set_color("font_separator_color", "PopupMenu", ORO_CHIARO)
	t.set_color("font_color", "PopupMenu", TESTO)
	t.set_color("font_hover_color", "PopupMenu", Color(1.0, 0.98, 0.90))
	t.set_font_size("font_size", "PopupMenu", 17)
	t.set_constant("v_separation", "PopupMenu", 9)
	t.set_constant("item_start_padding", "PopupMenu", 8)
	t.set_constant("item_end_padding", "PopupMenu", 12)
	# avanzamento
	var vuota := Targa.new(0, 0)
	vuota.alto = Color(POZZO, 0.9)
	vuota.basso = Color(POZZO, 0.9)
	vuota.riflesso = 0.0
	vuota.smusso = 3.0
	t.set_stylebox("background", "ProgressBar", vuota)
	var piena := Targa.new(0, 0)
	piena.alto = GIADA
	piena.basso = Color(0.34, 0.09, 0.05)
	piena.smusso = 3.0
	piena.riflesso = 0.2
	t.set_stylebox("fill", "ProgressBar", piena)
	_tema = t
	return t


static func _pulsanti(t: Theme, tipo: String, misura: int, alto: Color, basso: Color, filo: Color, col_testo: Color, mx: float, my: float, grande := false) -> void:
	var n := Targa.new(mx, my)
	n.alto = alto
	n.basso = basso
	n.filo = filo
	n.rombi = grande
	n.smusso = 9.0 if grande else 6.0
	n.spesso = 1.7 if grande else 1.3
	n.riflesso = 0.13 if grande else 0.06
	if grande:
		n.bagliore = Color(GIADA, 0.22)
	var sopra: Targa = _copia(n)
	sopra.alto = alto.lightened(0.16)
	sopra.basso = basso.lightened(0.09)
	sopra.filo = Color(filo.lerp(ORO_CHIARO, 0.5), 1.0)
	sopra.bagliore = Color(GIADA, 0.42) if grande else Color(ORO, 0.13)
	var giu: Targa = _copia(n)
	giu.alto = basso
	giu.basso = alto.darkened(0.25)
	giu.riflesso = 0.0
	giu.content_margin_top = my + 1.5
	giu.content_margin_bottom = my - 1.5
	var spento: Targa = _copia(n)
	spento.alto = Color(0.125, 0.115, 0.105, 0.80)
	spento.basso = Color(0.070, 0.064, 0.058, 0.85)
	spento.filo = Color(0.52, 0.48, 0.42, 0.30)
	spento.riflesso = 0.0
	spento.bagliore = Color(0, 0, 0, 0)
	spento.rombi = false
	var fuoco := Targa.new(mx, my)            # chi usa la tastiera deve vedere dove si trova
	fuoco.solo_tasti = true
	fuoco.alto = Color.TRANSPARENT
	fuoco.riflesso = 0.0
	fuoco.filo = Color(GIADA_CHIARA, 0.9)
	fuoco.spesso = 1.8
	fuoco.smusso = n.smusso
	fuoco.bagliore = Color(GIADA, 0.35)
	for c in [["normal", n], ["hover", sopra], ["pressed", giu], ["hover_pressed", giu], ["disabled", spento], ["focus", fuoco]]:
		t.set_stylebox(c[0], tipo, c[1])
	t.set_font("font", tipo, titoli())
	t.set_font_size("font_size", tipo, misura)
	t.set_color("font_color", tipo, col_testo)
	t.set_color("font_focus_color", tipo, col_testo)
	t.set_color("font_hover_color", tipo, Color(1.0, 0.98, 0.90))
	t.set_color("font_pressed_color", tipo, ORO_CHIARO)
	t.set_color("font_hover_pressed_color", tipo, ORO_CHIARO)
	t.set_color("font_disabled_color", tipo, Color(0.64, 0.60, 0.54, 0.70))
	t.set_color("font_outline_color", tipo, Color(0.022, 0.012, 0.009, 0.7))
	t.set_constant("outline_size", tipo, 5 if grande else 0)


## (uno StyleBox scritto in GDScript duplicato con `duplicate` perde le variabili non esportate)
static func _copia(s: Targa) -> Targa:
	var c := Targa.new(s.content_margin_left, s.content_margin_top)
	for k in ["alto", "basso", "filo", "spesso", "smusso", "bagliore", "riflesso", "rombi", "accento", "tratti", "solo_tasti"]:
		c.set(k, s.get(k))
	return c


## Il pomello dei cursori: un rombo d'oro sfaccettato (immagine calcolata, il tema vuole una texture).
static func _rombo(raggio: int, luce: Color, corpo: Color, buio: Color) -> ImageTexture:
	var s := 3                                 # disegnato tre volte più grande: resta netto anche ingrandito
	var n := (raggio * 2 + 2) * s
	var im := Image.create_empty(n, n, true, Image.FORMAT_RGBA8)
	var c := Vector2(n, n) * 0.5 - Vector2(0.5, 0.5)
	for y in range(n):
		for x in range(n):
			var p := (Vector2(x, y) - c) / float(raggio * s)
			var d := absf(p.x) + absf(p.y)
			var a := clampf((1.0 - d) * raggio * s * 0.7 + 0.5, 0.0, 1.0)
			if a <= 0.0:
				continue
			var f := luce if p.y < 0.0 and p.x < 0.0 else (corpo if p.y < 0.0 or p.x < 0.0 else buio)
			if d > 0.80:
				f = Color(0.050, 0.030, 0.022) if d > 0.90 else ORO_CHIARO.lerp(corpo, 0.5)
			im.set_pixel(x, y, Color(f, a))
	im.generate_mipmaps()
	var t := ImageTexture.create_from_image(im)
	t.set_size_override(Vector2i(raggio * 2 + 2, raggio * 2 + 2))
	return t


# ------------------------------------------------------------------ pezzi pronti
## Un pulsante col suono e la manina. tipo: "" | "Piccolo" | "Grande" | "Pericolo" | "Testo" | "Voce".
static func pulsante(cosa: String, tipo := "", su := Callable(), suono := "") -> Button:
	var b := Button.new()
	b.text = cosa
	if tipo != "":
		b.theme_type_variation = tipo
	sonoro(b, suono if suono != "" else ("ui_conferma" if tipo == "Grande" else "ui_scelta"))
	if su.is_valid():
		b.pressed.connect(su)
	return b


## Suoni e manina su un pulsante qualsiasi: `suono` quando lo si preme, `ui_tocco` (appena un soffio) quando il puntatore
## ci passa sopra. Gli altri suoni dell'interfaccia: ui_scelta (un pulsante, una voce fra tante), ui_conferma (l'azione
## principale), ui_indietro, ui_nega (non si può), ui_dado (a caso).
static func sonoro(b: BaseButton, suono := "ui_scelta") -> void:
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.mouse_entered.connect(func() -> void:
		if not b.disabled:
			Suoni.suona("ui_tocco"))
	b.pressed.connect(func() -> void: Suoni.suona(suono))


## Una scelta fra poche voci, in fila (larghezze uguali). `su` riceve l'indice.
static func segmenti(voci: Array, scelta: int, su: Callable) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	var g := ButtonGroup.new()
	for i in range(voci.size()):
		var b := pulsante(String(voci[i]), "Voce", func() -> void: su.call(i))
		b.toggle_mode = true
		b.button_group = g
		b.button_pressed = i == scelta
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(b)
	return h


static func spazio(alto := 8.0, largo := 0.0) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(largo, alto)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


## Uno spazio che si allarga (in una colonna o in una riga).
static func molla(quanto := 1.0) -> Control:
	var c := spazio(0)
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_stretch_ratio = quanto
	return c


static func colonna(distanza := 10) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", distanza)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return v


static func riga(distanza := 10) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", distanza)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return h


## Un'apparizione dolce: il controllo entra in trasparenza (e scivola di `da`, se non sta in un contenitore).
static func appari(c: Control, da := Vector2.ZERO, durata := 0.35, ritardo := 0.0) -> void:
	c.modulate.a = 0.0
	var t := c.create_tween().set_parallel()
	t.tween_property(c, "modulate:a", 1.0, durata).set_delay(ritardo)
	if da != Vector2.ZERO:
		var qui := c.position
		c.position = qui + da
		t.tween_property(c, "position", qui, durata).set_delay(ritardo).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## Una scheda grande da scegliere: un pulsante che resta premuto; scelta si accende del suo colore, da sinistra. Il
## contenuto (emblema, testi) si aggiunge a `dentro`; per averne una sola accesa dare a tutte lo stesso `button_group`.
class Carta:
	extends Button
	var dentro: HBoxContainer

	func _init(alta := 96.0, accento := ORO, vuota := false) -> void:
		var forza := clampf(0.42 / maxf(accento.get_luminance(), 0.01), 0.4, 1.0)      # un colore chiaro (la Tigre è bianca) sbiancherebbe la scheda sotto i testi
		toggle_mode = not vuota
		custom_minimum_size = Vector2(0, alta)
		var n := Targa.new(12, 8)
		n.alto = Color(0.168, 0.132, 0.104, 0.80)
		n.basso = Color(0.084, 0.064, 0.050, 0.86)
		n.filo = Color(FILO, 0.38)
		n.riflesso = 0.035
		n.accento = Color(accento, 0.13)
		if vuota:                                 # posto libero: solo il contorno a tratti
			n.alto = Color(POZZO, 0.40)
			n.basso = Color(POZZO, 0.40)
			n.filo = Color(ORO, 0.42)
			n.tratti = true
			n.riflesso = 0.0
			n.accento = Color(0, 0, 0, 0)
		var sopra := Stile._copia(n)
		sopra.filo = Color(ORO, 0.75)
		sopra.riflesso = 0.09
		sopra.accento = Color(accento, 0.24 if not vuota else 0.10)
		var scelta := Stile._copia(n)
		scelta.alto = Color(0.225, 0.170, 0.128, 0.95)
		scelta.basso = Color(0.110, 0.080, 0.060, 0.97)
		scelta.filo = Color(ORO_CHIARO.lerp(ORO, 0.4), 1.0)
		scelta.spesso = 1.8
		scelta.accento = Color(accento, 0.52 * forza)
		scelta.bagliore = Color(accento.lerp(ORO, 0.4), 0.34)
		var fuoco := Targa.new()
		fuoco.solo_tasti = true
		fuoco.alto = Color.TRANSPARENT
		fuoco.riflesso = 0.0
		fuoco.filo = Color(GIADA_CHIARA, 0.9)
		fuoco.spesso = 1.8
		for c in [["normal", n], ["disabled", n], ["hover", sopra], ["pressed", scelta], ["hover_pressed", scelta], ["focus", fuoco]]:
			add_theme_stylebox_override(c[0], c[1])
		Stile.sonoro(self, "ui_scelta")
		var m := MarginContainer.new()
		m.set_anchors_preset(Control.PRESET_FULL_RECT)
		m.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for l in ["left", "right"]:
			m.add_theme_constant_override("margin_" + l, 14)
		for l in ["top", "bottom"]:
			m.add_theme_constant_override("margin_" + l, 7)
		add_child(m)
		dentro = Stile.riga(14)
		m.add_child(dentro)


## Una colonna alta quanto il suo contenuto, che scorre soltanto se supera `alta`. I pezzi si aggiungono a `dentro`.
class Scorri:
	extends ScrollContainer
	var dentro: VBoxContainer
	var alta := 600.0:
		set(v):
			alta = v
			_misura()

	func _init(distanza := 10) -> void:
		horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		follow_focus = true
		dentro = Stile.colonna(distanza)
		dentro.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		add_child(dentro)
		dentro.minimum_size_changed.connect(_misura)
		var b := get_v_scroll_bar()                      # sta sopra il contenuto e c'è solo quando si scorre
		b.draw.connect(_sfuma.bind(b))

	## Dove l'elenco continua, la riga sul bordo svanisce invece di tagliarsi di netto.
	func _sfuma(b: VScrollBar) -> void:
		var alto := -b.position.y
		for l in [[b.value, alto, 26.0, NOTTE_ALTA.lerp(NOTTE, 0.3)], [b.max_value - b.page - b.value, alto + size.y, -30.0, NOTTE]]:
			var c := Color(l[3] as Color, 0.96 * clampf(float(l[0]) / 24.0, 0.0, 1.0))
			if c.a > 0.01:
				var y: float = l[1]
				b.draw_polygon([Vector2(-b.position.x, y), Vector2(0, y), Vector2(0, y + l[2]), Vector2(-b.position.x, y + l[2])], [c, c, Color(c, 0.0), Color(c, 0.0)])

	func _misura() -> void:
		custom_minimum_size.y = minf(alta, dentro.get_combined_minimum_size().y)

	## Il pannello che lo contiene non deve superare `spazio`: l'elenco prende quello che resta e il di più scorre.
	func entro(pannello: Control, spazio: float) -> void:
		alta = maxf(150.0, spazio - (pannello.get_combined_minimum_size().y - custom_minimum_size.y))


## Il riquadro d'errore (o d'avviso) dentro una finestra: segno, filo e fondo rossi.
class Messaggio:
	extends PanelContainer
	var _testo: Label
	var _segno: Control

	func _init(cosa := "", errore := true) -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var r := Stile.riga(12)
		add_child(r)
		_segno = Control.new()
		_segno.custom_minimum_size = Vector2(24, 24)
		_segno.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_segno.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		r.add_child(_segno)
		_testo = Stile.testo("", 16)
		_testo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(_testo)
		_segno.draw.connect(func() -> void:
			var c := _segno.size * 0.5
			var col: Color = get_meta("colore", BRACE)
			var ci := _segno.get_canvas_item()
			Stile.d_riempi(ci, Stile.d_rombo(c, 12, 12), Color(col, 0.30), Color(col, 0.12))
			Stile.d_linea(ci, Stile.d_rombo(c, 12, 12), col, 1.5, true)
			_segno.draw_line(c + Vector2(0, -5.5), c + Vector2(0, 1.5), col, 2.4, true)
			_segno.draw_circle(c + Vector2(0, 5.2), 1.6, col, true, -1.0, true))
		metti(cosa, errore)

	func metti(cosa: String, errore := true) -> void:
		visible = cosa != ""
		_testo.text = cosa
		var col := BRACE if errore else GIADA_CHIARA
		set_meta("colore", col)
		_testo.add_theme_color_override("font_color", col.lerp(Color.WHITE, 0.45))
		var f := Riquadro.new(11)
		f.fondo = Color(0.22, 0.05, 0.07, 0.72) if errore else Color(0.075, 0.120, 0.060, 0.72)
		f.filo = Color(col, 0.65)
		add_theme_stylebox_override("panel", f)
		_segno.queue_redraw()


## Un'ombra sfumata dietro una colonna di testo o in fondo allo schermo: fa leggere le scritte su qualunque scena.
## `da`: il lato pieno ("sinistra", "destra", "basso", "alto").
class Velatura:
	extends Control
	var da := "sinistra"
	var colore := Color(0.022, 0.012, 0.010, 0.9)
	var piena := 0.35                            # quanta parte resta piena prima di sfumare

	func _init(lato := "sinistra", c := Color(0.022, 0.012, 0.010, 0.9), parte_piena := 0.35) -> void:
		da = lato
		colore = c
		piena = parte_piena
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var ci := get_canvas_item()
		var n := 14
		for i in range(n):
			var a := float(i) / n
			var b := float(i + 1) / n
			var ca := Color(colore, colore.a * _forza(a))
			var cb := Color(colore, colore.a * _forza(b))
			match da:
				"sinistra", "destra":
					var xa := a * size.x if da == "sinistra" else size.x * (1.0 - a)
					var xb := b * size.x if da == "sinistra" else size.x * (1.0 - b)
					RenderingServer.canvas_item_add_polygon(ci, PackedVector2Array([Vector2(xa, 0), Vector2(xb, 0), Vector2(xb, size.y), Vector2(xa, size.y)]), PackedColorArray([ca, cb, cb, ca]))
				_:
					var ya := a * size.y if da == "alto" else size.y * (1.0 - a)
					var yb := b * size.y if da == "alto" else size.y * (1.0 - b)
					RenderingServer.canvas_item_add_polygon(ci, PackedVector2Array([Vector2(0, ya), Vector2(size.x, ya), Vector2(size.x, yb), Vector2(0, yb)]), PackedColorArray([ca, ca, cb, cb]))

	func _forza(t: float) -> float:
		return 1.0 - smoothstep(piena, 1.0, t)


## Una riga sottile col rombo in mezzo: divide le parti di un pannello.
class Fregio:
	extends Control
	var colore := ORO

	func _init(alto := 14.0, c := ORO) -> void:
		custom_minimum_size = Vector2(0, alto)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		colore = c

	func _draw() -> void:
		var ci := get_canvas_item()
		var m := size * 0.5
		var nulla := Color(colore, 0.0)
		for v in [-1.0, 1.0]:
			Stile.d_linea_sfumata(ci, PackedVector2Array([m + Vector2(11 * v, 0), Vector2(m.x + m.x * 0.98 * v, m.y)]), PackedColorArray([Color(colore, 0.75), nulla]), 1.2)
			Stile.d_riempi(ci, Stile.d_rombo(m + Vector2(12 * v, 0), 2.2, 2.2), Color(colore, 0.8), Color(colore, 0.8))
		Stile.d_riempi(ci, Stile.d_rombo(m, 5.0, 5.0), ORO_CHIARO, colore)


## Il segno dell'attesa: l'anello di luna che gira.
class Attesa:
	extends Control
	var _t := 0.0

	func _init(misura := 46.0) -> void:
		custom_minimum_size = Vector2(misura, misura)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(dt: float) -> void:
		if is_visible_in_tree():
			_t += dt
			queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(c.x, c.y) - 3.0
		draw_arc(c, r, 0.0, TAU, 48, Color(GIADA, 0.22), 2.0, true)
		var n := 26
		for i in range(n):
			var f := float(i) / n
			var a := _t * 3.4 + f * PI * 1.45
			draw_arc(c, r, a, a + PI * 1.45 / n + 0.02, 3, Color(GIADA_CHIARA, f * f), lerpf(1.5, 4.0, f), true)
		var luna := r * 0.46
		draw_circle(c, luna * 1.5, Color(LUNA, 0.08 + 0.05 * sin(_t * 2.6)), true, -1.0, true)
		draw_circle(c, luna, Color(0.93, 0.94, 0.90), true, -1.0, true)
		draw_circle(c + Vector2(luna * 0.42, -luna * 0.22), luna * 0.80, Color(NOTTE.lightened(0.08), 0.94), true, -1.0, true)


## Un campione di colore cliccabile (tinte, carnagioni); `iride` lo disegna come un occhio.
class Campione:
	extends Button
	var colore := Color.WHITE
	var iride := false

	func _init(c := Color.WHITE, nome := "", misura := 40.0, come_iride := false) -> void:
		colore = c
		iride = come_iride
		tooltip_text = nome
		toggle_mode = true
		custom_minimum_size = Vector2(misura, misura)
		for s in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			add_theme_stylebox_override(s, StyleBoxEmpty.new())
		Stile.sonoro(self, "ui_scelta")

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(c.x, c.y) - 6.0
		var sopra := is_hovered()
		if button_pressed:
			draw_circle(c, r + 5.0, Color(ORO, 0.16), true, -1.0, true)
			draw_arc(c, r + 3.8, 0.0, TAU, 40, ORO_CHIARO, 2.0, true)
		elif sopra or Stile.a_fuoco(self):
			draw_arc(c, r + 3.6, 0.0, TAU, 40, Color(GIADA_CHIARA if Stile.a_fuoco(self) else ORO, 0.85), 1.6, true)
		draw_circle(c, r + 1.2, Color(0.020, 0.012, 0.009, 0.9), true, -1.0, true)
		if iride:
			draw_circle(c, r, colore.darkened(0.55), true, -1.0, true)
			draw_circle(c, r * 0.86, colore, true, -1.0, true)
			for i in range(18):
				var a := TAU * i / 18.0
				draw_line(c + Vector2.from_angle(a) * r * 0.45, c + Vector2.from_angle(a) * r * 0.80, Color(colore.lightened(0.45), 0.42), 1.3, true)
			draw_circle(c, r * 0.44, Color(0.015, 0.012, 0.02), true, -1.0, true)
			draw_circle(c + Vector2(-0.30, -0.32) * r, r * 0.20, Color(1, 1, 1, 0.92), true, -1.0, true)
			draw_circle(c + Vector2(0.32, 0.36) * r, r * 0.09, Color(1, 1, 1, 0.5), true, -1.0, true)
		else:
			draw_circle(c, r, colore.darkened(0.20), true, -1.0, true)
			draw_circle(c + Vector2(-0.05, -0.07) * r, r * 0.90, colore, true, -1.0, true)
			for i in range(4):
				draw_circle(c + Vector2(-0.24, -0.30) * r, r * (0.52 - i * 0.12), Color(1, 1, 1, 0.055), true, -1.0, true)
		if button_pressed:
			var ci := get_canvas_item()
			Stile.d_riempi(ci, Stile.d_rombo(c + Vector2(0, r + 4.5), 4.6, 4.6), ORO_CHIARO, ORO)
			Stile.d_linea(ci, Stile.d_rombo(c + Vector2(0, r + 4.5), 5.2, 5.2), Color(0.050, 0.028, 0.020), 1.2, true)


## Un cursore col nome al centro e i due estremi ai lati, che si accendono dalla parte verso cui si va.
## Doppio clic sul nome: torna a metà.
class Cursore:
	extends Control
	signal cambiato(valore: int)
	var nome := ""
	var meno := ""
	var piu := ""
	var barra: HSlider

	func _init(n: String, m: String, p: String, valore := 0, minimo := -10, massimo := 10) -> void:
		nome = n
		meno = m
		piu = p
		custom_minimum_size = Vector2(120, 41)
		barra = HSlider.new()
		barra.min_value = minimo
		barra.max_value = massimo
		barra.step = 1
		barra.value = valore
		barra.scrollable = false                  # la rotella deve far scorrere il pannello, non muovere il cursore
		barra.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		barra.offset_top = -23
		for s in ["slider", "grabber_area", "grabber_area_highlight"]:
			barra.add_theme_stylebox_override(s, StyleBoxEmpty.new())
		barra.value_changed.connect(func(v: float) -> void:
			queue_redraw()
			cambiato.emit(int(v)))
		barra.focus_entered.connect(queue_redraw)
		barra.focus_exited.connect(queue_redraw)
		add_child(barra)
		gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and ev.double_click and ev.button_index == MOUSE_BUTTON_LEFT:
				barra.value = roundf((barra.min_value + barra.max_value) * 0.5))

	## Porta il cursore a un valore senza avvisare nessuno.
	func metti(v: int) -> void:
		barra.set_value_no_signal(v)
		queue_redraw()

	func _draw() -> void:
		var f := get_theme_default_font()
		var v := (barra.value - barra.min_value) / maxf(1.0, barra.max_value - barra.min_value) * 2.0 - 1.0
		var y := 15.0
		draw_string(f, Vector2(2, y), meno, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, TESTO_3.lerp(GIADA_CHIARA, clampf(-v * 1.6, 0.0, 1.0)))
		draw_string(f, Vector2(0, y), piu, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 2, 15, TESTO_3.lerp(GIADA_CHIARA, clampf(v * 1.6, 0.0, 1.0)))
		draw_string(f, Vector2(0, y), nome, HORIZONTAL_ALIGNMENT_CENTER, size.x, 16, ORO_CHIARO if barra.has_focus() else TESTO)
		var ci := get_canvas_item()
		var g := 12.0                             # mezzo pomello: la corsa vera del cursore
		var yy := size.y - 11.5
		var x0 := g
		var x1 := size.x - g
		var m := (x0 + x1) * 0.5
		var x := lerpf(x0, x1, (v + 1.0) * 0.5)
		Stile.d_linea(ci, PackedVector2Array([Vector2(x0, yy), Vector2(x1, yy)]), Color(FILO, 0.46), 2.6)
		for k in range(5):
			var xk := lerpf(x0, x1, k / 4.0)
			Stile.d_linea(ci, PackedVector2Array([Vector2(xk, yy - (6 if k == 2 else 4)), Vector2(xk, yy + (6 if k == 2 else 4))]), Color(FILO, 0.62 if k == 2 else 0.34), 1.2)
		if absf(v) > 0.01:
			Stile.d_linea(ci, PackedVector2Array([Vector2(m, yy), Vector2(x, yy)]), Color(GIADA, 0.95), 3.0)


## Un campo da scrivere: etichetta sopra, spiegazione o errore sotto. `nascosto` = password, col pulsante per vederla.
class Campo:
	extends VBoxContainer
	signal invio
	var riga: LineEdit
	var _nota: Label
	var _aiuto := ""

	func _init(etichetta := "", nascosto := false, segnaposto := "", aiuto := "") -> void:
		add_theme_constant_override("separation", 4)
		if etichetta != "":
			add_child(Stile.testo(etichetta, 16, Color(0.86, 0.80, 0.64)))
		var fila := HBoxContainer.new()
		fila.add_theme_constant_override("separation", 0)
		add_child(fila)
		riga = LineEdit.new()
		riga.placeholder_text = segnaposto
		riga.custom_minimum_size = Vector2(0, 46)
		riga.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		riga.secret = nascosto
		riga.secret_character = "•"
		riga.context_menu_enabled = false
		riga.keep_editing_on_text_submit = true
		riga.text_submitted.connect(func(_t: String) -> void: invio.emit())
		riga.text_changed.connect(func(_t: String) -> void:
			if _nota.has_meta("errore"):
				errore(""))
		fila.add_child(riga)
		if nascosto:
			var o := Occhio.new()
			o.riga = riga
			riga.add_child(o)
			o.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
			o.offset_left = -46
			var s := Stile.tema().get_stylebox("normal", "LineEdit") as Targa
			var largo := Stile._copia(s)
			largo.content_margin_right = 46
			riga.add_theme_stylebox_override("normal", largo)
		_nota = Stile.testo("", 15, TESTO_3)
		add_child(_nota)
		spiega(aiuto)

	## La spiegazione che sta sotto il campo quando non c'è un errore ("" = nessuna).
	func spiega(cosa: String) -> void:
		_aiuto = cosa
		if not _nota.has_meta("errore"):
			_nota.text = cosa
			_nota.visible = cosa != ""

	## Mostra un errore sotto il campo (e lo segna di rosso); "" lo toglie.
	func errore(cosa: String) -> void:
		if cosa == "":
			_nota.remove_meta("errore")
			_nota.add_theme_color_override("font_color", TESTO_3)
			riga.remove_theme_stylebox_override("focus")
			riga.modulate = Color.WHITE
			spiega(_aiuto)
			return
		_nota.set_meta("errore", true)
		_nota.text = cosa
		_nota.visible = true
		_nota.add_theme_color_override("font_color", BRACE)
		riga.modulate = Color(1.0, 0.82, 0.78)

	func valore() -> String:
		return riga.text


## L'occhio che mostra la password.
class Occhio:
	extends Button
	var riga: LineEdit

	func _init() -> void:
		toggle_mode = true
		focus_mode = Control.FOCUS_NONE
		tooltip_text = "Mostra la password"
		for s in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			add_theme_stylebox_override(s, StyleBoxEmpty.new())
		Stile.sonoro(self)
		toggled.connect(func(si: bool) -> void:
			riga.secret = not si
			tooltip_text = "Nascondi la password" if si else "Mostra la password")

	func _draw() -> void:
		var c := size * 0.5
		var col := ORO_CHIARO if button_pressed else (TESTO if is_hovered() else TESTO_2)
		var su := PackedVector2Array()
		var giu := PackedVector2Array()
		for i in range(15):
			var x := lerpf(-11.0, 11.0, i / 14.0)
			var y := 6.6 * (1.0 - pow(x / 11.0, 2.0))
			su.append(c + Vector2(x, -y))
			giu.append(c + Vector2(x, y))
		draw_polyline(su, col, 1.7, true)
		draw_polyline(giu, col, 1.7, true)
		draw_circle(c, 3.4, col, true, -1.0, true)
		if not button_pressed:
			draw_line(c + Vector2(-9, 9), c + Vector2(9, -9), Color(POZZO, 1.0), 4.5, true)
			draw_line(c + Vector2(-9, 9), c + Vector2(9, -9), col, 1.7, true)
