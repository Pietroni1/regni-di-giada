class_name Momenti
extends Control
## Ciò che riempie lo schermo per un momento: il nome del luogo dove si entra, il passaggio di livello, gli annunci, gli inviti,
## la caduta con le sue rinascite, il rosso ai bordi quando la vita è agli sgoccioli, il server che non risponde.
##   zona("Borgo delle Braci", "Regno della Fenice")     livello(12, ["Nuova tecnica: …"])     annuncia("Il Colosso si desta")
##   errore("Tecnica in ricarica")        chiedi("Yumi ti invita nel suo gruppo", su_si, su_no)     morte(true)
## Sta davanti a tutto, tranne `dietro` (il rosso ai bordi e la caduta), che hud.gd mette sotto i riquadri, e `mezzo` (nome del
## luogo, livello, annunci, passi delle missioni), che mette sotto le finestre: chi ne sta leggendo una non se li trova sopra.

var gioco                                     # Gioco
var dietro: Control
var mezzo: Control
var domanda: PanelContainer                   # la domanda aperta (inviti, scambi)
var genere := ""                              # di che cosa si tratta («gruppo», «scambio»…)
var stretto := false                          # chat e menu stanno sopra la barra: gli errori più in alto
var _bordi: ColorRect
var _luogo: Luogo
var _luogo_poi: Array = []                    # [nome, riga, tinta, è un posto] che aspettano il loro turno: al centro ci sta una scritta grande sola
var _livello: Control
var _livello_poi: Array = []                  # [numero, sblocchi, quando]: aspetta che al centro non ci sia una finestra
var _annuncio: Label
var _coda: Array = []
var _annuncio_t := 0.0
var _errore: Label
var _errore_t := 0.0
var _passo: Label                             # un passo avanti in una missione: «Lupi abbattuti: 3/6»
var _passo_t := 0.0
var _in_attesa: Array = []                    # le domande arrivate mentre un'altra è aperta
var _chiede_testo: Label
var _chiede_barra: Pezzi.Barra
var _chiede_resta := 0.0
var _chiede_tutto := 30.0
var _su_si := Callable()
var _su_no := Callable()
var _morte: Morte
var _muto: Label
var sotto := 0.0                              # dove finiscono i riquadri in alto (hud.gd): gli annunci stanno sotto


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	dietro = Control.new()
	dietro.set_anchors_preset(Control.PRESET_FULL_RECT)
	dietro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bordi = ColorRect.new()
	_bordi.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bordi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = "shader_type canvas_item;
uniform float forza = 0.0;
uniform vec3 tinta : source_color = vec3(0.62, 0.02, 0.05);
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = length(p * vec2(0.80, 0.86));
	COLOR = vec4(tinta, smoothstep(0.62, 1.22, d) * forza);
}"
	_bordi.material = m
	_bordi.visible = false
	dietro.add_child(_bordi)
	_morte = Morte.new()
	_morte.momenti = self
	dietro.add_child(_morte)
	mezzo = Control.new()
	mezzo.set_anchors_preset(Control.PRESET_FULL_RECT)
	mezzo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_luogo = Luogo.new()
	mezzo.add_child(_luogo)
	_annuncio = _etichetta(21, Stile.ORO_CHIARO, true, mezzo)
	var c := Stile.Cartiglio.new(54, 7)
	_annuncio.add_theme_stylebox_override("normal", c)
	_errore = _etichetta(18, Color(1.0, 0.68, 0.58), false)
	var f := Stile.Cartiglio.new(60, 5)
	f.filo = Color(1.0, 0.45, 0.35)
	_errore.add_theme_stylebox_override("normal", f)
	_passo = _etichetta(18, Missioni.ORO.lightened(0.25), false, mezzo)
	_muto = _etichetta(18, Color(1.0, 0.72, 0.50), true)
	_muto.add_theme_stylebox_override("normal", Stile.Cartiglio.new(54, 7))
	_fai_domanda()


func _etichetta(misura: int, col: Color, titoli: bool, dove: Control = null) -> Label:
	var l := Label.new()
	l.set_anchors_preset(Control.PRESET_CENTER_TOP)
	l.grow_horizontal = Control.GROW_DIRECTION_BOTH
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if titoli:
		l.add_theme_font_override("font", Stile.titoli())
	l.add_theme_font_size_override("font_size", misura)
	l.add_theme_color_override("font_color", col)
	Pezzi.con_orlo(l, 6)
	l.visible = false
	(dove if dove != null else self).add_child(l)
	return l


## Una scritta nuova: su due righe se è lunga, spezzata dove finisce una frase o a metà, e di nuovo al centro (`reset_size` tiene
## fermo il bordo sinistro: dopo una scritta corta quella lunga usciva dallo schermo).
func _di(l: Label, cosa: String, ampia := 660.0) -> void:
	var f: Font = l.get_theme_font("font")
	var m: int = l.get_theme_font_size("font_size")
	if Pezzi.larga(cosa, m, f) > ampia:
		var meglio := -1
		var quanto := INF
		for i in range(1, cosa.length() - 1):
			if cosa[i] != " ":
				continue
			var d := absf(i - cosa.length() * 0.5)
			if cosa[i - 1] in [".", "!", "?", ":"]:
				d -= cosa.length() * 0.25                  # la fine di una frase vale una riga un po' più lunga dell'altra
			if d < quanto:
				quanto = d
				meglio = i
		if meglio > 0:
			cosa = cosa.left(meglio) + "\n" + cosa.substr(meglio + 1)
	l.text = cosa
	l.reset_size()
	l.position.x = roundf((size.x - l.size.x) * 0.5)


# ------------------------------------------------------------------ annunci ed errori
func annuncia(cosa: String) -> void:
	if cosa == "" or (_annuncio.visible and _annuncio.text.replace("\n", " ") == cosa) or _coda.has(cosa):
		return
	_coda.append(cosa)
	if _coda.size() > 4:
		_coda.pop_front()


func errore(cosa: String) -> void:
	Suoni.suona("errore", -12.0)
	_errore.visible = true
	_di(_errore, cosa)
	_errore_t = 1.8


## Una riga piccola sotto agli annunci, che resta un paio di secondi: l'avanzamento di una missione.
func passo(cosa: String) -> void:
	_passo.visible = true
	_di(_passo, cosa)
	_passo_t = 2.2


# ------------------------------------------------------------------ luoghi e livelli
## Una scritta grande al centro: il nome di un posto (`posto`: conta solo dove si è adesso, quello di prima si butta) o una cosa successa, che aspetta il suo turno.
func zona(nome: String, riga := "", posto := false) -> void:
	if posto:
		_luogo_poi = _luogo_poi.filter(func(v: Array) -> bool: return not v[3])
		if _luogo.visible and _luogo.posto:
			_luogo.mostra(nome, riga, Stile.ORO, true)
			return
	_luogo_poi.append([nome, riga, Stile.ORO, posto])


## Un'arma leggendaria trovata, o che si desta in mano: il suo nome in grande, nel colore della sua rarità.
func arma(nome: String, riga: String) -> void:
	_luogo_poi.push_front([nome, riga, IconeOggetti.colore_rarita(4), false])


## Passaggio di livello: il numero in un medaglione, sotto ciò che si è sbloccato. Se una finestra copre il centro dello schermo
## (di solito il dialogo in cui si è appena consegnata la missione) aspetta che la si chiuda.
func livello(n: int, righe: Array) -> void:
	# l'ultimo livello prima si guarda, poi si legge (salita.gd)
	_livello_poi = [n, righe, Gesti.ora() + (5400 if n >= int(Dati.gioco.ULTIMO.lvl) else 0)]


func _centro_libero() -> bool:
	for quota in [0.20, 0.32, 0.44]:
		if Finestra.sopra(size * Vector2(0.5, quota)) != null:
			return false
	return true


func _mostra_livello(n: int, righe: Array) -> void:
	if _livello != null:
		_livello.queue_free()
	var v := Stile.colonna(6)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.set_anchors_preset(Control.PRESET_CENTER_TOP)
	v.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_livello = v
	mezzo.add_child(v)
	var t := Traguardo.new()
	t.livello = n
	t.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(t)
	if not righe.is_empty():
		var p := PanelContainer.new()
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		p.add_theme_stylebox_override("panel", Stile.Cartiglio.new(80, 10))
		var q := Stile.colonna(3)
		p.add_child(q)
		for r in righe.slice(0, 7):
			var l := Stile.una_riga(String(r), 18, Stile.TESTO)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			q.add_child(Pezzi.con_orlo(l))
		v.add_child(p)
	v.position.y = get_viewport_rect().size.y * 0.17
	v.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(v, "modulate:a", 1.0, 0.35)
	tw.tween_interval(3.4 + 0.9 * mini(righe.size(), 7))
	tw.tween_property(v, "modulate:a", 0.0, 0.8)
	tw.tween_callback(v.queue_free)
	v.tree_exited.connect(func() -> void:
		if _livello == v:
			_livello = null)


# ------------------------------------------------------------------ domande
func _fai_domanda() -> void:
	domanda = PanelContainer.new()
	domanda.add_theme_stylebox_override("panel", Stile.Cornice.new(18.0))
	domanda.set_anchors_preset(Control.PRESET_CENTER_TOP)
	domanda.grow_horizontal = Control.GROW_DIRECTION_BOTH
	domanda.visible = false
	add_child(domanda)
	var v := Stile.colonna(10)
	v.custom_minimum_size = Vector2(320, 0)
	domanda.add_child(v)
	_chiede_testo = Stile.testo("", 18, Stile.TESTO, true, 1)
	v.add_child(_chiede_testo)
	var h := Stile.riga(10)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(h)
	var si := Stile.pulsante("Accetta", "", func() -> void: _risposta(true), "ui_conferma")
	var no := Stile.pulsante("Rifiuta", "Piccolo", func() -> void: _risposta(false), "ui_indietro")
	for b: Button in [si, no]:
		b.custom_minimum_size = Vector2(150, 42)
		h.add_child(b)
	_chiede_barra = Pezzi.Barra.new(Stile.ORO, 5, 15)
	_chiede_barra.bordo = Color(0, 0, 0, 0)
	v.add_child(_chiede_barra)


## Una domanda con due risposte e un tempo per rispondere (scaduto il tempo se ne va senza rispondere). `di` è il genere: una
## domanda nuova dello stesso genere prende il posto della vecchia, le altre aspettano il loro turno.
func chiedi(cosa: String, si: Callable, no := Callable(), secondi := 30.0, di := "") -> void:
	if domanda.visible and (di == "" or di != genere):
		_in_attesa = _in_attesa.filter(func(d) -> bool: return d[4] != di or di == "")
		_in_attesa.append([cosa, si, no, secondi, di, Time.get_ticks_msec()])
		return
	genere = di
	_chiede_testo.text = cosa
	_su_si = si
	_su_no = no
	_chiede_resta = secondi
	_chiede_tutto = secondi
	domanda.visible = true
	domanda.reset_size()
	domanda.position.x = roundf((size.x - domanda.size.x) * 0.5)
	Stile.appari(domanda, Vector2(0, -14), 0.3)
	Suoni.suona("ui_conferma", -6.0)


## Toglie le domande di un genere (il gruppo si è fatto, chi chiedeva se n'è andato).
func ritira(di: String) -> void:
	_in_attesa = _in_attesa.filter(func(d) -> bool: return d[4] != di)
	if domanda.visible and genere == di:
		_prossima()


func _prossima() -> void:
	domanda.visible = false
	genere = ""
	while not _in_attesa.is_empty():
		var d: Array = _in_attesa.pop_front()
		var resta: float = float(d[3]) - (Time.get_ticks_msec() - int(d[5])) * 0.001
		if resta > 1.0:
			chiedi(d[0], d[1], d[2], resta, d[4])
			return


func _risposta(bene: bool) -> void:
	var f := _su_si if bene else _su_no
	_prossima()
	if f.is_valid():
		f.call()


# ------------------------------------------------------------------ caduta
func morte(si: bool) -> void:
	if si != _morte.visible:
		_morte.accendi(si)


# ------------------------------------------------------------------ ogni fotogramma
func _process(dt: float) -> void:
	if gioco == null or gioco.me == null:
		return
	# vita agli sgoccioli
	var io: Dictionary = gioco.io
	var q := float(io.get("hp", 1)) / maxf(1.0, float(io.get("mhp", 1)))
	var grave := 0.0
	if q > 0.0 and q < 0.28 and int(io.get("dead", 0)) == 0:
		grave = (1.0 - q / 0.28) * 0.55 + 0.20 + 0.12 * sin(Time.get_ticks_msec() * 0.006)
	_bordi.visible = grave > 0.0
	if grave > 0.0:
		(_bordi.material as ShaderMaterial).set_shader_parameter("forza", grave)
	# al centro ci sta una cosa grande per volta: il livello aspetta che finisca il nome del luogo (e manda via l'annuncio che c'è), il luogo e gli annunci aspettano che finisca il livello
	var sale := not _livello_poi.is_empty() and Gesti.ora() >= int(_livello_poi[2]) and _centro_libero()
	if sale and _annuncio.visible:
		_annuncio_t = minf(_annuncio_t, 0.4)
	if sale and not _luogo.visible and not _annuncio.visible:
		if Gesti.ora() - int(_livello_poi[2]) < 90000:
			_mostra_livello(int(_livello_poi[0]), _livello_poi[1])
		_livello_poi = []
	if not _luogo_poi.is_empty() and _livello == null and not sale and not _luogo.visible:
		_luogo.callv("mostra", _luogo_poi.pop_front())
	# annunci, uno alla volta
	var y := maxf(sotto + 18.0, 118.0)
	if _luogo.visible:                             # il nome del luogo ha il suo posto: il resto sta sotto
		y = maxf(y, size.y * 0.235 + 78.0)
	if _livello != null:
		y = maxf(y, _livello.position.y + _livello.size.y + 6.0)
	var fermi := _livello != null or sale
	_annuncio_t -= dt
	if _annuncio_t <= 0.0 or (_annuncio_t < 1.6 and not _coda.is_empty() and not fermi):
		if _coda.is_empty() or fermi:
			_annuncio.visible = false
		else:
			_annuncio.visible = true
			_di(_annuncio, _coda.pop_front())
			_annuncio_t = 3.4 + 0.02 * _annuncio.text.length()
			_annuncio.set_meta("nato", Time.get_ticks_msec())
	if _annuncio.visible:
		var nato := (Time.get_ticks_msec() - int(_annuncio.get_meta("nato", 0))) * 0.001
		_annuncio.modulate.a = minf(clampf(_annuncio_t / 0.6, 0.0, 1.0), clampf(nato / 0.2, 0.0, 1.0))
		_annuncio.position.y = y
		y += _annuncio.size.y + 8.0
	# il server che tace
	_muto.visible = Rete.muto > 6.0
	if _muto.visible:
		var t := "Il server non risponde da %d secondi…" % int(Rete.muto)
		if _muto.text != t:
			_di(_muto, t)
		_muto.position.y = y
		y += _muto.size.y + 8.0
	_passo_t -= dt
	_passo.visible = _passo_t > 0.0
	if _passo.visible:
		_passo.modulate.a = clampf(_passo_t / 0.5, 0.0, 1.0)
		_passo.position.y = y
		y += _passo.size.y + 6.0
	if domanda.visible:
		domanda.position.y = y + 4.0
		_chiede_resta -= dt
		_chiede_barra.metti(_chiede_resta / _chiede_tutto, "", true)
		if _chiede_resta <= 0.0:
			_prossima()
	# errori: piccoli, sopra la barra dei lanci
	_errore_t -= dt
	_errore.visible = _errore_t > 0.0
	if _errore.visible:
		_errore.modulate.a = clampf(_errore_t / 0.5, 0.0, 1.0)
		_errore.position.y = size.y - (188.0 if not stretto else 214.0)


# ------------------------------------------------------------------ il nome del luogo
class Luogo:
	extends Control
	var _nome := ""
	var _riga := ""
	var _t := -1.0
	var tinta := Stile.ORO
	var posto := false
	const DURA := 4.2

	func _init() -> void:
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		visible = false

	func mostra(nome: String, riga: String, col: Color, di_posto: bool) -> void:
		tinta = col
		posto = di_posto
		_nome = nome
		_riga = riga
		_t = 0.0
		visible = true

	func _process(dt: float) -> void:
		if _t < 0.0:
			return
		_t += minf(dt, 0.1)
		if _t > DURA:
			_t = -1.0
			visible = false
		queue_redraw()

	func _draw() -> void:
		var a := clampf(_t / 0.7, 0.0, 1.0) * clampf((DURA - _t) / 1.0, 0.0, 1.0)
		var apre := 1.0 - pow(1.0 - clampf(_t / 1.1, 0.0, 1.0), 3.0)
		var c := Vector2(size.x * 0.5, size.y * 0.235)
		var f := Stile.titoli()
		var mis := 50
		var l := Pezzi.larga(_nome, mis, f)
		var rid := get_canvas_item()
		var mezza := l * 0.5 + 190.0
		var buio := Color(0.006, 0.010, 0.036, 0.62 * a)
		var nulla := Color(buio, 0.0)
		for v: float in [-1.0, 1.0]:                 # il velo scuro che svanisce ai lati, sopra e sotto
			RenderingServer.canvas_item_add_triangle_array(rid, PackedInt32Array([0, 1, 2, 0, 2, 3]),
					PackedVector2Array([c + Vector2(0, -8), c + Vector2(mezza, -8), c + Vector2(mezza, 70 * v - 8), c + Vector2(0, 70 * v - 8)]), PackedColorArray([buio, nulla, nulla, nulla]))
			RenderingServer.canvas_item_add_triangle_array(rid, PackedInt32Array([0, 1, 2, 0, 2, 3]),
					PackedVector2Array([c + Vector2(0, -8), c + Vector2(-mezza, -8), c + Vector2(-mezza, 70 * v - 8), c + Vector2(0, 70 * v - 8)]), PackedColorArray([buio, nulla, nulla, nulla]))
		var chiara := Stile.ORO_CHIARO if tinta == Stile.ORO else tinta.lerp(Color.WHITE, 0.30)
		Pezzi.scrivi(self, c + Vector2(0, 10), _nome, mis, Color(chiara, a), 0, f, 10)
		# due filetti che si aprono dal centro, col rombo in mezzo
		var y := c.y + 30.0
		var lung := (l * 0.5 + 90.0) * apre
		for v: float in [-1.0, 1.0]:
			Stile.d_linea_sfumata(rid, PackedVector2Array([Vector2(c.x + 16 * v, y), Vector2(c.x + lung * v, y)]), PackedColorArray([Color(tinta, a), Color(tinta, 0.0)]), 1.8)
			Stile.d_riempi(rid, Stile.d_rombo(Vector2(c.x + 24 * v * apre, y), 3.4, 3.4), Color(chiara, a), Color(tinta, a))
		Stile.d_riempi(rid, Stile.d_rombo(Vector2(c.x, y), 8.0 * apre, 6.4 * apre), Color(chiara, a), Color(tinta, a))
		if _riga != "":
			Pezzi.scrivi(self, Vector2(c.x, y + 27.0), _riga, 19, Color(Stile.LUNA, a), 0)


# ------------------------------------------------------------------ passaggio di livello
class Traguardo:
	extends Control
	var livello := 2
	var _t := 0.0

	func _init() -> void:
		custom_minimum_size = Vector2(320, 176)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(dt: float) -> void:
		_t += minf(dt, 0.1)
		queue_redraw()

	func _draw() -> void:
		var c := Vector2(size.x * 0.5, 74)
		var rid := get_canvas_item()
		var apre := 1.0 - pow(1.0 - clampf(_t / 0.7, 0.0, 1.0), 3.0)
		for k in range(5):
			draw_circle(c, (96.0 - k * 14.0) * apre, Color(1.0, 0.82, 0.42, 0.055), true, -1.0, true)
		for i in range(16):                          # raggi
			var a := TAU * i / 16.0 + _t * 0.12
			var v := Vector2.from_angle(a)
			var lung := (34.0 if i % 2 == 0 else 20.0) * apre
			if lung > 1.0:          # (appena nati sono larghi zero, e Godot se ne lamenta)
				draw_colored_polygon(PackedVector2Array([c + v.rotated(-0.05) * 58.0, c + v * (58.0 + lung), c + v.rotated(0.05) * 58.0]), Color(1.0, 0.86, 0.50, 0.70))
		draw_circle(c, 56.0, Pezzi.BUIO, true, -1.0, true)
		var pts := PackedVector2Array()
		for i in range(48):
			pts.append(c + Vector2.from_angle(TAU * i / 48.0) * 52.0)
		Stile.d_riempi(rid, pts, Color(0.17, 0.21, 0.46), Color(0.035, 0.045, 0.13))
		draw_arc(c, 53.0, 0.0, TAU, 72, Stile.ORO, 3.0, true)
		draw_arc(c, 47.0, 0.0, TAU, 72, Color(Stile.ORO, 0.5), 1.2, true)
		Pezzi.scrivi(self, c + Vector2(0, 19), str(livello), 54, Stile.ORO_CHIARO, 0, Stile.titoli(), 8)
		Pezzi.scrivi(self, Vector2(c.x, 160), "Livello raggiunto", 26, Stile.ORO_CHIARO, 0, Stile.titoli(), 8)


# ------------------------------------------------------------------ la caduta
class Morte:
	extends Control
	var momenti: Momenti
	var _velo: ColorRect
	var _qui: Button
	var _borgo: Button
	var _falo: Button
	var _titolo: Label
	var _riga: Label

	func _init() -> void:
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		visible = false

	func _ready() -> void:
		_velo = ColorRect.new()
		_velo.set_anchors_preset(Control.PRESET_FULL_RECT)
		_velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var m := ShaderMaterial.new()
		m.shader = Shader.new()
		m.shader.code = "shader_type canvas_item;
void fragment() {
	float d = length((UV * 2.0 - 1.0) * vec2(0.72, 0.80));
	COLOR = vec4(mix(vec3(0.05, 0.012, 0.03), vec3(0.008, 0.010, 0.035), smoothstep(0.2, 1.0, d)), mix(0.50, 0.93, smoothstep(0.15, 1.05, d)));
}"
		_velo.material = m
		add_child(_velo)
		var v := Stile.colonna(12)
		v.set_anchors_preset(Control.PRESET_CENTER)
		v.grow_horizontal = Control.GROW_DIRECTION_BOTH
		v.grow_vertical = Control.GROW_DIRECTION_BOTH
		v.custom_minimum_size = Vector2(420, 0)
		add_child(v)
		_titolo = Stile.titolo("Sei caduto", 58, true, Color(1.0, 0.86, 0.78), Color(0.82, 0.28, 0.24))
		v.add_child(_titolo)
		v.add_child(Stile.Fregio.new(14.0, Color(0.86, 0.45, 0.36)))
		_riga = Pezzi.con_orlo(Stile.testo("", 18, Stile.TESTO_2, true, 1))
		v.add_child(_riga)
		v.add_child(Stile.spazio(6))
		_falo = Stile.pulsante("", "", func() -> void: Rete.manda({"t": "respawn", "mode": "falo"}), "ui_conferma")
		_borgo = Stile.pulsante("", "", func() -> void: Rete.manda({"t": "respawn", "mode": "town"}), "ui_conferma")
		_qui = Stile.pulsante("", "", func() -> void: Rete.manda({"t": "respawn", "mode": "here"}), "ui_conferma")
		for b: Button in [_falo, _borgo, _qui]:
			b.custom_minimum_size = Vector2(420, 48)
			v.add_child(b)

	func accendi(si: bool) -> void:
		visible = si
		if si:
			var g = momenti.gioco
			_titolo.text = "Sei cadut" + ("a" if String(g.me.info.get("sx", "m")) == "f" else "o")
			modulate.a = 0.0
			create_tween().tween_property(self, "modulate:a", 1.0, 0.9)

	static func _voce(b: Button, cosa: String, manca: float) -> void:
		b.disabled = manca > 0.0
		var t := cosa if manca <= 0.0 else "%s  (%d s)" % [cosa, int(ceil(manca))]
		if b.text != t:
			b.text = t

	func _process(_dt: float) -> void:
		if not visible:
			return
		var g = momenti.gioco
		var da: float = (float(g.ora()) - float(g.morto_da)) / 1000.0
		var arena := Mappe.in_arena(g.me.x, g.me.z)
		var prova: bool = not g.prova.is_empty()
		var firmato: bool = g.incursione != null          # contro un Esattore non si rinasce da soli
		_borgo.visible = not firmato
		_qui.visible = not arena and not firmato
		_falo.visible = not arena and not prova and not firmato and g.falo_morte != ""
		_voce(_qui, "Rialzati qui, con metà vita", 8.0 - da)
		_voce(_borgo, "Rinasci a una porta dell'arena" if arena else ("Torna all'ingresso della Prova" if prova else "Torna al villaggio"), 3.0 - da)
		_voce(_falo, "Rinasci al fuoco: " + String(g.falo_morte), 3.0 - da)
		var r := "Nell'arena non si perde niente." if arena else ("Ogni caduta costa cinque secondi a tutto il gruppo." if prova else "Un respiro, e si ricomincia.")
		if firmato:
			r = String(g.detto_caduto)
			_riga.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_riga.clip_text = false
			_riga.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING       # coi puntini l'etichetta non chiede altezza
		if _riga.text != r:
			_riga.text = r
