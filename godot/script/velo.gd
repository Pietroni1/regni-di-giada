class_name Velo
extends CanvasLayer
## Il velo del caricamento: copre lo schermo mentre dietro si costruisce o si smonta qualcosa. La notte dei Regni, l'anello di
## luna che si riempie di luce con l'avanzamento vero, il nome del luogo dove si arriva e un consiglio.
##   velo = Velo.new(); velo.luogo = "Borgo delle Braci"; add_child(velo)
##   velo.mostra()               si chiude nella luce della luna (la visuale ha appena attraversato l'anello) e scende nel buio
##   velo.mostra(false, false)   si chiude con la nebbia della notte (si viene dal gioco)
##   velo.mostra(true)           è già chiuso
##   await velo.chiuso           adesso copre tutto: dietro si può lavorare
##   velo.avanza(0.4, "…")       quanto è fatto (0-1; non torna mai indietro) e che cosa si sta facendo
##   velo.daccapo("La soglia…")  si va da un'altra parte: la luce si ritira e l'avanzamento riparte da zero
##   velo.togli()                l'anello si apre sul mondo; alla fine si toglie da sé
## Il disegno è tutto in shader/velo.gdshader.

signal chiuso            # ha coperto tutto lo schermo

const CHIUDE := {true: 0.30, false: 0.42}      # secondi per coprire: dalla luna, dal gioco
const APRE := 1.35                             # secondi dell'apertura
const CONSIGLIO := 6.5                         # ogni quanto cambia il consiglio
const LEGGIBILE := 0.7                         # la riga di che cosa si fa non cambia più spesso di così
const MISURA_CONSIGLIO := 18
## Che cosa si vede in fondo secondo il posto dove si arriva: [sagome (velo_luoghi.gdshaderinc), colore dell'aria]. Per id di
## mappe e luoghi; i villaggi prendono il colore del regno, il resto del mondo aperto i ciliegi.
const POSTI := {
	"selva": [2, Color(0.44, 0.58, 0.24)], "distesa": [3, Color(0.92, 0.38, 0.16)], "vestigia": [4, Color(0.60, 0.46, 0.40)],
	"lago": [5, Color(0.26, 0.54, 0.56)], "arena": [8, Color(0.90, 0.16, 0.13)], "borgo": [6, Color(0.50, 0.62, 0.64)],
	"tempio": [4, Color(0.54, 0.54, 0.36)], "cimitero": [4, Color(0.48, 0.58, 0.28)], "torre": [6, Color(0.56, 0.48, 0.46)],
	"santuario": [5, Color(0.84, 0.36, 0.30)], "giardino": [9, Color(0.68, 0.34, 0.36)], "ponte": [9, Color(0.58, 0.60, 0.28)],
	"bivacco": [6, Color(0.94, 0.48, 0.20)], "fuoco_riva": [6, Color(0.94, 0.48, 0.20)], "fuoco_pietre": [6, Color(0.94, 0.48, 0.20)],
}
const REGNI := {"fenice": Color(0.98, 0.34, 0.15), "tigre": Color(0.76, 0.62, 0.46), "drago": Color(0.32, 0.62, 0.50)}
const ALTROVE := Color(0.80, 0.30, 0.22)       # il mondo aperto

var luogo := ""                                # il titolo sotto l'anello («» = nessuno)
var quanto := 0.0                              # l'avanzamento chiesto
var _visto := 0.0                              # quello che si vede: gli corre dietro
var _fondo: ColorRect
var _mat: ShaderMaterial
var _scritte: Control
var _titolo: Control = null
var _posto_titolo: CenterContainer
var _barra: Barra
var _passo: Label
var _passo_dopo := ""
var _passo_t := 0.0
var _consiglio: Label
var _consigli: Array = []
var _i := 0
var _consiglio_t := 0.0
var _toglie := false


func _ready() -> void:
	layer = 60
	visible = false
	_fondo = ColorRect.new()
	_fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fondo.mouse_filter = Control.MOUSE_FILTER_STOP          # quello che sta dietro non si tocca
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://shader/velo.gdshader")
	for k in ["quanto", "coperto", "chiaro", "apre", "arrivo"]:
		_mat.set_shader_parameter(k, 0.0)                    # (un Tween anima solo i parametri già messi)
	_fondo.material = _mat
	add_child(_fondo)
	_fondo.resized.connect(_misura)
	_scritte = Control.new()
	_scritte.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scritte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scritte.modulate.a = 0.0
	_scritte.theme = Stile.tema()
	add_child(_scritte)
	_posto_titolo = CenterContainer.new()
	_in_riga(_posto_titolo, 0.672, 64.0)
	var posto := CenterContainer.new()
	_in_riga(posto, 0.752, 14.0)
	_barra = Barra.new()
	_barra.custom_minimum_size = Vector2(440, 14)
	posto.add_child(_barra)
	_passo = Stile.testo("", 16, Stile.TESTO_2, true)
	_in_riga(_passo, 0.772, 26.0)
	_consiglio = Stile.testo("", MISURA_CONSIGLIO, Stile.TESTO, true)
	_consiglio.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_consiglio.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_scritte.add_child(_consiglio)
	_consigli = (Dati.gioco.get("PRESENTAZIONI", {}) as Dictionary).get("consigli", [])
	_i = randi() % maxi(1, _consigli.size())
	_cambia_consiglio()
	dove(luogo)
	_misura()


## Una riga larga quanto lo schermo, a una certa altezza (0-1).
func _in_riga(c: Control, y: float, alta: float) -> void:
	_scritte.add_child(c)
	c.anchor_left = 0.0
	c.anchor_right = 1.0
	c.anchor_top = y
	c.anchor_bottom = y
	c.offset_left = 0.0
	c.offset_right = 0.0
	c.offset_top = 0.0
	c.offset_bottom = alta
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _misura() -> void:
	_mat.set_shader_parameter("misura", _fondo.size)
	var larga := minf(960.0, _fondo.size.x - 80.0)
	var lungo := _consiglio.get_theme_font("font").get_string_size(_consiglio.text, HORIZONTAL_ALIGNMENT_LEFT, -1, MISURA_CONSIGLIO).x
	if lungo > larga:
		larga = minf(larga, lungo * 0.56)                    # due righe pari, non una parola sola a capo
	_consiglio.size = Vector2(larga, 60)
	_consiglio.position = Vector2((_fondo.size.x - larga) * 0.5, _fondo.size.y * 0.885)


## Nel mondo l'interfaccia può avere un'altra grandezza (`Impostazioni.scala_interfaccia`): il velo si disegna sempre uguale,
## così quando dietro si cambia grandezza qui davanti non salta niente. `k` = la grandezza di adesso.
func resta(k: float) -> void:
	scale = Vector2.ONE / k
	for c: Control in [_fondo, _scritte]:
		if is_equal_approx(k, 1.0):
			c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		else:
			c.set_anchors_preset(Control.PRESET_TOP_LEFT)
			c.size = _fondo.get_viewport_rect().size * k


func mostra(subito := false, dalla_luna := true) -> void:
	visible = true
	_mat.set_shader_parameter("dalla_luna", dalla_luna)
	if subito:
		_mat.set_shader_parameter("coperto", 1.0)
		_scritte.modulate.a = 1.0
		chiuso.emit.call_deferred()
		return
	_mat.set_shader_parameter("coperto", 0.0)
	_mat.set_shader_parameter("chiaro", 1.0 if dalla_luna else 0.0)
	var t := create_tween()
	t.tween_property(_mat, "shader_parameter/coperto", 1.0, float(CHIUDE[dalla_luna]))
	t.tween_callback(func() -> void: chiuso.emit())
	if dalla_luna:
		t.tween_property(_mat, "shader_parameter/chiaro", 0.0, 1.15).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		t.parallel().tween_property(_scritte, "modulate:a", 1.0, 0.6).set_delay(0.55)
	else:
		t.tween_property(_scritte, "modulate:a", 1.0, 0.4)


## Sagome e aria di un posto, dal nome che si legge sotto l'anello.
static func aria(nome: String) -> Array:
	for kid: String in Dati.KINGDOMS:
		if String(Dati.KINGDOMS[kid].villageName) == nome:
			return [1, REGNI.get(kid, ALTROVE)]
	for id: String in Dati.gioco.get("MAPPE", {}):
		if String(Dati.gioco.MAPPE[id].get("nome", "")) == nome:
			return POSTI.get(id, [9, ALTROVE])
	for l: Dictionary in Dati.gioco.get("LUOGHI", []):
		if String(l.nome) == nome:
			return POSTI.get(String(l.id), [9, ALTROVE])
	if nome.begins_with("Altopiano"):
		return [7, Color(0.62, 0.52, 0.46)]
	if nome.begins_with("Monti"):
		return [6, Color(0.54, 0.56, 0.58)]
	return [9, ALTROVE]


## Il nome del luogo dove si arriva.
func dove(nome: String) -> void:
	luogo = nome
	if _posto_titolo == null or (_titolo != null and String(_titolo.get_meta("nome", "")) == nome):
		return
	if _titolo != null:
		_titolo.queue_free()
		_titolo = null
	if nome == "":
		create_tween().tween_property(_mat, "shader_parameter/arrivo", 0.0, 0.6)
		return
	var a := aria(nome)
	_mat.set_shader_parameter("posto", a[0])
	_mat.set_shader_parameter("tinta", a[1])
	create_tween().tween_property(_mat, "shader_parameter/arrivo", 1.0, 0.9)
	_titolo = Stile.titolo(nome, 46, true)
	_titolo.set_meta("nome", nome)
	_posto_titolo.add_child(_titolo)


func avanza(q: float, testo := "") -> void:
	quanto = maxf(quanto, clampf(q, 0.0, 1.0))
	if testo != "":
		_passo_dopo = testo


func daccapo(verso: String) -> void:
	quanto = 0.0
	dove(verso)


## Finché copre tutto anche la tastiera si ferma qui: un Invio di troppo non deve premere i pulsanti che stanno sotto.
func _input(_ev: InputEvent) -> void:
	if visible and not _toglie:
		get_viewport().set_input_as_handled()


func togli() -> void:
	if _toglie:
		return
	_toglie = true
	quanto = 1.0
	_fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE        # si può già giocare
	if not visible:
		queue_free()
		return
	var t := create_tween()
	t.tween_property(_scritte, "modulate:a", 0.0, 0.3)
	t.tween_property(_mat, "shader_parameter/apre", 1.0, APRE).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	t.tween_callback(queue_free)


func _process(dt: float) -> void:
	dt = minf(dt, 0.1)
	# la luce corre dietro all'avanzamento senza scatti; alla fine si chiude in fretta
	_visto = lerpf(_visto, quanto, 1.0 - exp(-dt * (14.0 if _toglie else 7.0)))
	if quanto >= 1.0 and _visto > 0.992:
		_visto = 1.0
	_mat.set_shader_parameter("quanto", _visto)
	_barra.quanto = _visto
	_barra.queue_redraw()
	_passo_t += dt
	if _passo_dopo != "" and _passo_t >= LEGGIBILE:
		_passo.text = _passo_dopo
		_passo_dopo = ""
		_passo_t = 0.0
	_consiglio_t += dt
	if _consiglio_t >= CONSIGLIO and _consigli.size() > 1:
		_consiglio_t = 0.0
		var t := create_tween()
		t.tween_property(_consiglio, "modulate:a", 0.0, 0.3)
		t.tween_callback(func() -> void:
			_i += 1
			_cambia_consiglio())
		t.tween_property(_consiglio, "modulate:a", 1.0, 0.4)


func _cambia_consiglio() -> void:
	if not _consigli.is_empty():
		_consiglio.text = Tasti.sostituisci(String(_consigli[_i % _consigli.size()]))
		_misura()


## La barra: un filo incavato fra due rombi d'oro, con la luce che avanza.
class Barra:
	extends Control
	var quanto := 0.0

	func _draw() -> void:
		var y := size.y * 0.5
		var da := 14.0
		var a := size.x - 14.0
		draw_line(Vector2(da, y), Vector2(a, y), Color(Stile.POZZO, 0.85), 5.0)
		draw_line(Vector2(da, y - 3.0), Vector2(a, y - 3.0), Color(Stile.ORO, 0.30), 1.0)
		draw_line(Vector2(da, y + 3.0), Vector2(a, y + 3.0), Color(Stile.ORO, 0.30), 1.0)
		var x := lerpf(da, a, quanto)
		if x - da > 0.5:
			var punti := PackedVector2Array([Vector2(da, y - 1.6), Vector2(x, y - 1.6), Vector2(x, y + 1.6), Vector2(da, y + 1.6)])
			draw_polygon(punti, PackedColorArray([Stile.GIADA, Stile.GIADA_CHIARA, Stile.GIADA_CHIARA, Stile.GIADA]))
			for i in range(3):
				draw_circle(Vector2(x, y), [9.0, 5.0, 2.6][i], Color(Stile.GIADA_CHIARA if i < 2 else Color.WHITE, [0.10, 0.28, 1.0][i]), true, -1.0, true)
		for q in [da - 8.0, a + 8.0]:
			var pieno: bool = q < da or quanto >= 1.0
			draw_colored_polygon(Stile.d_rombo(Vector2(q, y), 5.0, 5.0), Stile.ORO_CHIARO if pieno else Stile.ORO_SCURO)
