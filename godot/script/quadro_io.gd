class_name QuadroIo
extends Control
## In alto a sinistra: il volto di chi gioca nel suo medaglione (attorno, le cinque tacche dello Slancio; sotto, il livello),
## vita e risorsa, i punti di classe come segni disegnati, la Serie di uccisioni e gli effetti attivi.
## I numeri arrivano da `aggiorna(io, nome)` a ogni messaggio del server; `_process` fa solo ciò che scorre col tempo.

const CENTRO := Vector2(66, 66)
const RAGGIO := 47.0
const PUNTI_X := 140.0
const RIGA_PUNTI := 103.0

var gioco                                  # Gioco
var nome: Label
var vita: Pezzi.Barra
var risorsa: Pezzi.Barra
var effetti: HBoxContainer
var medaglione: Medaglione
var _punti: Control
var _n := 0                                # punti accesi
var _forma := "lama"                       # la loro forma: della Via, o della classe
var _serie := 0
var _serie_resta := 0.0
var _voci := {}                            # id dell'effetto → Pezzi.Effetto
var senza_nome := false                    # Tegata se l'è preso (incursione_tegata.gd)


func _ready() -> void:
	size = Vector2(400, 190)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	vita = Pezzi.Barra.new(Pezzi.VITA, 26, 16)
	vita.position = Vector2(92, 36)
	vita.size = Vector2(296, 26)
	vita.scosta = 11.0
	add_child(vita)
	risorsa = Pezzi.Barra.new(Color(0.3, 0.5, 0.9), 20, 15)
	risorsa.position = Vector2(100, 65)
	risorsa.size = Vector2(264, 20)
	risorsa.scosta = 7.0
	add_child(risorsa)
	nome = Stile.scritta("", 22, Stile.ORO_CHIARO)
	Pezzi.con_orlo(nome, 6)
	nome.position = Vector2(124, 7)
	add_child(nome)
	medaglione = Medaglione.new()
	medaglione.position = CENTRO - Vector2(64, 64)
	add_child(medaglione)
	_punti = Control.new()
	_punti.size = Vector2(400, 124)
	_punti.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_punti.draw.connect(_disegna_punti)
	add_child(_punti)
	var z := Pezzi.Zona.new(_spiega_me)
	z.position = CENTRO - Vector2(56, 56)
	z.size = Vector2(112, 118)
	add_child(z)
	var zp := Pezzi.Zona.new(_spiega_punti)
	zp.position = Vector2(PUNTI_X - 16, 88)
	zp.size = Vector2(240, 30)
	add_child(zp)
	effetti = HBoxContainer.new()
	effetti.add_theme_constant_override("separation", 6)
	effetti.position = Vector2(18, 138)
	effetti.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(effetti)


## Il ritratto si chiede quando si sa chi si è (sotto il velo del caricamento): una figura vera, fotografata una volta.
func ritratto(info: Dictionary) -> void:
	medaglione.classe = String(info.get("cls", "lama"))
	var r := Ritratti.new()
	add_child(r)
	var asp: Dictionary = info.asp if info.get("asp") is Dictionary else Aspetto.di_classe(medaglione.classe, String(info.get("sx", "m")) == "f")
	r.chiedi({"cls": medaglione.classe, "kd": info.get("kd", ""), "sx": info.get("sx", "m")}, asp, "volto", func(t: Texture2D) -> void:
		medaglione.volto(t)
		r.queue_free())


func aggiorna(io: Dictionary, chi: String) -> void:
	nome.text = chi if not senza_nome else "———"
	var mhp := maxf(1.0, float(io.get("mhp", 1)))
	var hp := float(io.get("hp", 0))
	var sc := int(io.get("shield", 0))
	vita.metti(hp / mhp, "%s / %s%s" % [Pezzi.migliaia(int(hp)), Pezzi.migliaia(int(mhp)), ("   +%s" % Pezzi.migliaia(sc)) if sc > 0 else ""])
	vita.scudo = clampf(sc / mhp, 0.0, 1.0)
	vita.allarme = hp > 0.0 and hp / mhp < 0.25
	var rt := String(io.get("rt", "ira"))
	risorsa.colore = QuadroIo.colore_risorsa(rt)
	risorsa.metti(float(io.get("res", 0)) / maxf(1.0, float(io.get("rmax", 100))), "%s  %s" % [Dati.RESOURCES.get(rt, {}).get("name", ""), Pezzi.migliaia(int(io.get("res", 0)))])
	medaglione.metti(int(io.get("lvl", 1)), int(io.get("sl", 0)), int(io.get("dead", 0)) == 1)
	_forma = Pezzi.forma_punti(gioco.classe, io.get("via"))
	if not Dati.CLASSES.get(gioco.classe, {}).has("marchi"):
		punti(int(io.get("pts", 0)))
	_tempo_serie()


## I colori delle risorse, un poco più accesi di quelli dei dati (che erano tarati sul fondo nero di prima).
static func colore_risorsa(rt: String) -> Color:
	return {"ira": Color(0.93, 0.36, 0.15), "energia": Color(0.93, 0.76, 0.22), "sangue": Color(0.52, 0.04, 0.24), "mana": Color(0.27, 0.50, 0.96)}.get(rt, Color(0.6, 0.6, 0.7))


## Quanti punti di classe sono accesi (per l'Ombra: i Marchi incisi sul bersaglio, li conta hud.gd).
func punti(n: int) -> void:
	if n != _n:
		_n = n
		_punti.queue_redraw()


func _tempo_serie() -> void:
	var io: Dictionary = gioco.io
	var n := int(io.get("se", 0))
	var resta: float = float(io.get("sems", 0)) - (float(gioco.ora()) - float(io.get("_se_t", gioco.ora())))
	if resta <= 0.0:
		n = 0
	if n != _serie or (n > 0 and absf(resta - _serie_resta) > 90.0):
		_serie = n
		_serie_resta = resta
		_punti.queue_redraw()


func _process(_dt: float) -> void:
	if gioco == null or gioco.io.is_empty():
		return
	if _serie > 0:
		_tempo_serie()
	_aggiorna_effetti()


# ------------------------------------------------------------------ punti di classe e Serie
func _disegna_punti() -> void:
	var pieni := _n >= int(Dati.costanti.PTS_MAX)
	for i in range(int(Dati.costanti.PTS_MAX)):
		Pezzi.segno(_punti, _forma, Vector2(PUNTI_X + i * 27.0, RIGA_PUNTI), 10.0, i < _n, 2.0 if pieni else 1.0)
	if _serie <= 0:
		return
	var S: Dictionary = Dati.gioco.SERIE
	var a := clampf(_serie_resta / 1800.0, 0.3, 1.0)
	var x := PUNTI_X + 5 * 27.0 + 6.0
	var l := Pezzi.scrivi(_punti, Vector2(x, RIGA_PUNTI + 6), "Serie ×%d" % _serie, 18, Color(1.0, 0.80, 0.36, a), -1, Stile.titoli())
	Pezzi.scrivi(_punti, Vector2(x + l + 8, RIGA_PUNTI + 6), "+%d%%" % mini(int(S.velMax), _serie * int(S.velPct)), 15, Color(0.86, 0.92, 1.0, a), -1)
	# quanto manca prima che si spezzi
	var tutto := l + 46.0
	_punti.draw_line(Vector2(x, RIGA_PUNTI + 13), Vector2(x + tutto, RIGA_PUNTI + 13), Color(0.0, 0.0, 0.03, 0.55), 4.0)
	_punti.draw_line(Vector2(x, RIGA_PUNTI + 13), Vector2(x + tutto * clampf(_serie_resta / float(S.get("finestraMs", 7000)), 0.0, 1.0), RIGA_PUNTI + 13), Color(1.0, 0.74, 0.28, a), 2.0)


# ------------------------------------------------------------------ effetti attivi
func _aggiorna_effetti() -> void:
	var ora: float = gioco.ora()
	var base := float(gioco.io.get("_t", ora))
	var ci_sono := {}
	for b in gioco.io.get("buffs", []):
		var id := String(b.b)
		var d: Dictionary = Dati.BUFFS.get(id, {})
		var fine := base + float(b.ms)
		if d.is_empty() or fine <= ora:
			continue
		ci_sono[id] = true
		if not _voci.has(id):
			var e := Pezzi.Effetto.new(34)
			e.icona = id if Icone.ha(id) else ""
			e.oggetto = Raccolta.oggetto_di(id) if e.icona == "" else ""
			e.glifo = String(d.get("glyph", "?"))
			e.nome = String(d.get("name", id))
			e.desc = String(d.get("desc", ""))
			e.colore = Stile.ORO_CHIARO if d.has("risveglio") or d.get("proc", false) else (Color(1.0, 0.62, 0.28) if float(b.ms) > 1e9 else (Stile.GIADA if d.get("luogo", false) else Color(0.56, 0.78, 1.0)))
			_voci[id] = e
			effetti.add_child(e)
			if float(b.ms) > 1e9:
				effetti.move_child(e, 0)          # le auree, sempre accese, stanno per prime
		var v: Pezzi.Effetto = _voci[id]
		v.fine = fine
		v.tempo(ora)
	for id in _voci.keys():
		if not ci_sono.has(id):
			(_voci[id] as Control).queue_free()
			_voci.erase(id)


# ------------------------------------------------------------------ descrizioni
func _spiega_me() -> Control:
	var io: Dictionary = gioco.io
	var c: Dictionary = Dati.CLASSES.get(gioco.classe, {})
	var via: Dictionary = Dati.VIE.get(String(io.get("via", "")), {}) if io.get("via") != null else {}
	var sl: Dictionary = Dati.gioco.SLANCIO
	return Pezzi.descrizione(String(gioco.me.nome), Stile.ORO_CHIARO, [
		["Slancio %d su %d" % [int(io.get("sl", 0)), int(sl.max)], Color(1.0, 0.78, 0.36)],
		"Le tacche attorno al ritratto: a ognuna sei più svelto e guadagni più risorsa, e a tacche piene *corri*. I colpi a segno ne accendono tre; le ultime le dà il giocare bene: un colpo finale preparato, un lampo usato, un branco che scoppia.",
		"Un finale a vuoto ne spegne due. Una zona a terra presa in pieno, tutte." if via.has("name") else "Se smetti di colpire si spengono.",
	], Emblemi.Vista.new(gioco.classe, 52, Stile.classe(gioco.classe)), 300.0, "%s  ·  %sLivello %d" % [c.get("name", ""), (String(via.name) + "  ·  ") if via.has("name") else "", int(io.get("lvl", 1))])


func _spiega_punti() -> Control:
	var c: Dictionary = Dati.CLASSES.get(gioco.classe, {})
	var via: Dictionary = Dati.VIE.get(String(gioco.io.get("via", "")), {}) if gioco.io.get("via") != null else {}
	var col: Color = Pezzi.PUNTI.get(_forma, Stile.ORO)
	var righe: Array = []
	var titolo := String(c.get("pts", {}).get("name", "Punti"))
	if via.has("pts"):
		titolo = String(via.pts.name)
		righe.append(String(via.pts.get("spiega", "")))
	elif c.has("marchi"):
		titolo = "Marchi sul bersaglio"
		righe.append("Li incidono i tuoi colpi: a cinque l'Esecuzione li fa esplodere tutti insieme.")
	else:
		righe.append("Li danno i colpi base; il colpo finale li spende: +%d%% di danni a punto." % int(Dati.gioco.get("COMBAT", {}).get("concPct", 9)))
	righe.append(["Serie", Color(1.0, 0.80, 0.36)])
	righe.append("Uccisioni a breve distanza l'una dall'altra: corri più veloce, le ricariche degli scatti si accorciano, Slancio e Ira non calano.")
	return Pezzi.descrizione(titolo, col, righe)


# ------------------------------------------------------------------ medaglione
## Il volto in un anello d'oro; attorno le tacche dello Slancio, sotto la targa del livello.
class Medaglione:
	extends Control
	var classe := "lama":
		set(v):
			classe = v
			queue_redraw()
	var _foto: TextureRect
	var _sopra: Control
	var _livello := 1
	var _slancio := 0
	var _lume := 0.0                          # lampo quando una tacca si accende

	func _init() -> void:
		size = Vector2(128, 136)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_foto = TextureRect.new()
		_foto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_foto.stretch_mode = TextureRect.STRETCH_SCALE
		var l := (RAGGIO - 1.0) * 2.0
		_foto.position = Vector2(64, 64) - Vector2(l, l) * 0.5
		_foto.size = Vector2(l, l)
		_foto.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var m := ShaderMaterial.new()
		m.shader = Shader.new()
		m.shader.code = "shader_type canvas_item;
uniform float spento = 0.0;
void fragment() {
	vec2 uv = (UV - 0.5) * 0.93 + vec2(0.5, 0.515);
	vec4 c = texture(TEXTURE, uv);
	float d = distance(UV, vec2(0.5));
	float g = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	c.rgb = mix(c.rgb, vec3(g) * vec3(0.55, 0.62, 0.85), spento);
	c.rgb *= 1.0 - 0.55 * smoothstep(0.32, 0.5, d);
	c.a *= 1.0 - smoothstep(0.485, 0.5, d);
	COLOR = c;
}"
		_foto.material = m
		add_child(_foto)
		_sopra = Control.new()
		_sopra.size = size
		_sopra.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_sopra.draw.connect(_disegna_sopra)
		add_child(_sopra)
		set_process(false)

	func volto(t: Texture2D) -> void:
		_foto.texture = t
		_foto.modulate.a = 0.0
		create_tween().tween_property(_foto, "modulate:a", 1.0, 0.4)

	## La faccia non c'è più: carta liscia, con sopra l'impronta di una mano (Tegata, incursione_tegata.gd).
	var _liscia := false
	func liscia(si: bool) -> void:
		if si == _liscia:
			return
		_liscia = si
		_foto.modulate.a = 0.0 if si else 1.0
		_sopra.queue_redraw()

	func _disegna_liscia() -> void:
		var c := Vector2(64, 64)
		_sopra.draw_circle(c, RAGGIO - 1.0, Color(0.62, 0.53, 0.38), true, -1.0, true)
		_sopra.draw_circle(c + Vector2(6, 8), RAGGIO - 12.0, Color(0.70, 0.61, 0.46), true, -1.0, true)
		var r := Color(0.56, 0.03, 0.02)
		_sopra.draw_circle(c + Vector2(0, 13), 15.0, r, true, -1.0, true)
		for q: Array in [[Vector2(-9, 3), Vector2(-13, -18), 3.6], [Vector2(-3, 1), Vector2(-3, -23), 3.8], [Vector2(4, 1), Vector2(6, -20), 3.6], [Vector2(10, 5), Vector2(15, -12), 3.2], [Vector2(-11, 16), Vector2(-25, 4), 4.0]]:
			_sopra.draw_line(c + q[0], c + q[1], r, q[2] * 2.0, true)
			_sopra.draw_circle(c + q[1], q[2], r, true, -1.0, true)

	func metti(livello: int, slancio: int, morto: bool) -> void:
		(_foto.material as ShaderMaterial).set_shader_parameter("spento", 1.0 if morto else 0.0)
		if livello == _livello and slancio == _slancio:
			return
		if slancio > _slancio:
			_lume = 1.0
			set_process(true)
		_livello = livello
		_slancio = slancio
		_sopra.queue_redraw()

	func _process(dt: float) -> void:
		_lume = maxf(0.0, _lume - dt * 3.0)
		_sopra.queue_redraw()
		if _lume <= 0.0:
			set_process(false)

	func _draw() -> void:
		var c := Vector2(64, 64)
		for k in range(4):
			draw_circle(c, RAGGIO + 16.0 - k * 3.5, Color(0.0, 0.0, 0.02, 0.16), true, -1.0, true)
		draw_circle(c, RAGGIO, Color(0.028, 0.036, 0.095), true, -1.0, true)
		var col := Stile.classe(classe)
		for k in range(6):
			draw_circle(c + Vector2(0, 10), RAGGIO * (0.88 - k * 0.12), Color(col, 0.055), true, -1.0, true)

	func _disegna_sopra() -> void:
		if _liscia:
			_disegna_liscia()
		var c := Vector2(64, 64)
		var ci := _sopra
		ci.draw_arc(c, RAGGIO + 0.5, 0.0, TAU, 72, Color(0.012, 0.016, 0.05), 7.0, true)
		ci.draw_arc(c, RAGGIO + 0.5, 0.0, TAU, 72, Stile.ORO_SCURO, 4.0, true)
		ci.draw_arc(c, RAGGIO + 0.5, PI * 1.05, PI * 1.95, 40, Stile.ORO_CHIARO, 2.2, true)
		ci.draw_arc(c, RAGGIO + 0.5, PI * 0.05, PI * 0.95, 40, Stile.ORO, 2.2, true)
		ci.draw_arc(c, RAGGIO - 2.6, 0.0, TAU, 64, Color(0.0, 0.0, 0.03, 0.8), 1.4, true)
		# lo Slancio: cinque tacche sul lato libero, dal basso in alto
		var quante := int(Dati.gioco.SLANCIO.max)
		var da := deg_to_rad(122.0)
		var tutto := deg_to_rad(156.0)
		var passo := tutto / quante
		for i in range(quante):
			var a0 := da + passo * i + 0.035
			var a1 := da + passo * (i + 1) - 0.035
			var r := RAGGIO + 9.5
			ci.draw_arc(c, r, a0 - 0.02, a1 + 0.02, 10, Color(0.0, 0.0, 0.03, 0.85), 8.5, true)
			if i < _slancio:
				var t := float(i) / maxf(1.0, quante - 1.0)
				var col := Color(1.0, 0.62, 0.20).lerp(Color(1.0, 0.90, 0.46), t)
				ci.draw_arc(c, r, a0, a1, 10, Color(col, 0.30 + 0.5 * _lume), 12.0, true)
				ci.draw_arc(c, r, a0, a1, 10, col.lerp(Color.WHITE, _lume * 0.6), 5.0, true)
				ci.draw_arc(c, r + 1.2, a0, a1, 10, Color(1, 1, 0.92, 0.7), 1.2, true)
			else:
				ci.draw_arc(c, r, a0, a1, 10, Color(0.15, 0.18, 0.34), 4.6, true)
		# il livello
		var scritto := str(_livello)
		var l := maxf(40.0, Pezzi.larga(scritto, 20, Stile.titoli()) + 24.0)
		var q := Rect2(c + Vector2(-l * 0.5, RAGGIO - 9.0), Vector2(l, 25))
		var rid := ci.get_canvas_item()
		var s := PackedVector2Array([Vector2(q.position.x + 9, q.position.y), Vector2(q.end.x - 9, q.position.y), Vector2(q.end.x, q.get_center().y), Vector2(q.end.x - 9, q.end.y), Vector2(q.position.x + 9, q.end.y), Vector2(q.position.x, q.get_center().y)])
		Stile.d_linea(rid, s, Color(0.0, 0.0, 0.03, 0.9), 4.0, true)
		Stile.d_riempi(rid, s, Color(0.12, 0.15, 0.33), Color(0.035, 0.045, 0.12))
		Stile.d_linea(rid, s, Stile.ORO, 1.5, true)
		Pezzi.scrivi(ci, Vector2(c.x, q.get_center().y + 7.0), scritto, 20, Stile.ORO_CHIARO, 0, Stile.titoli(), 3)
