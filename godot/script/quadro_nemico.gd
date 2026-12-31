class_name QuadroNemico
extends Control
## In alto al centro: chi si ha davanti. Nome e livello (il colore dice quanto è pericoloso), vita, Postura, il lancio in corso
## con l'invito a interromperlo, gli effetti messi da chi gioca. Con `grande` è il riquadro dei boss: soglie delle fasi,
## nome della fase, corazza, secondi alla furia. Le cose da fare con un giocatore (Invita, Scambia…) vanno in `pulsanti`.

const LARGA := 430.0
const LARGA_BOSS := 640.0

var gioco                                   # Gioco
var grande := false
var larga := LARGA                          # dei boss la decide hud.gd: con l'interfaccia ingrandita c'è meno posto
var vita: Pezzi.Barra
var postura: Pezzi.Barra
var lancio: Pezzi.Barra
var effetti: HBoxContainer
var pulsanti: HBoxContainer
var stato: Label                            # boss: fase, corazza, furia
var _chi: Entita = null
var _nome := ""
var _sotto := ""                            # mestiere dei PNG, classe dei giocatori
var _livello := 0
var _rango := 0
var _col := Stile.TESTO
var _voci := {}
var _squil := false
var _avverti := ""                          # accanto al lancio: «3 Interrompi»
var _pronta := false
var _targa: Control


func _init(da_boss := false) -> void:
	grande = da_boss
	larga = LARGA_BOSS if grande else LARGA
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func _ready() -> void:
	size = Vector2(larga, 120)
	vita = Pezzi.Barra.new(Pezzi.VITA, 28 if grande else 23, 17 if grande else 16)
	add_child(vita)
	postura = Pezzi.Barra.new(Pezzi.POSTURA, 9, 15)
	postura.bordo = Color(Stile.ORO, 0.35)
	add_child(postura)
	lancio = Pezzi.Barra.new(Pezzi.LANCIO, 25, 16)
	lancio.bordo = Color(1.0, 0.80, 0.45, 0.9)
	lancio.visible = false
	add_child(lancio)
	_targa = Control.new()
	_targa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_targa.draw.connect(_disegna_targa)
	add_child(_targa)
	stato = Pezzi.con_orlo(Stile.testo("", 16, Stile.ORO_CHIARO, true, 1))
	stato.draw.connect(func() -> void:              # la stessa fascia scura del nome
		var l := Pezzi.larga(stato.text, 16) * 0.5 + 60.0
		var m := stato.size.x * 0.5
		var h := stato.size.y
		var pieno := Color(0.010, 0.014, 0.045, 0.60)
		var nulla := Color(pieno, 0.0)
		for v: float in [-1.0, 1.0]:
			RenderingServer.canvas_item_add_triangle_array(stato.get_canvas_item(), PackedInt32Array([0, 1, 2, 0, 2, 3]),
					PackedVector2Array([Vector2(m, 0), Vector2(m + l * v, 0), Vector2(m + l * v, h), Vector2(m, h)]), PackedColorArray([pieno, nulla, nulla, pieno])))
	stato.visible = grande
	add_child(stato)
	effetti = HBoxContainer.new()
	effetti.add_theme_constant_override("separation", 5)
	effetti.alignment = BoxContainer.ALIGNMENT_CENTER
	effetti.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(effetti)
	pulsanti = Stile.riga(6)
	pulsanti.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(pulsanti)


## Il colore di un livello rispetto al proprio: grigio = non insegna più niente, rosso = ti ammazza.
static func colore_livello(suo: int, mio: int) -> Color:
	var d := suo - mio
	if d <= -8:
		return Color(0.66, 0.70, 0.80)
	if d <= -3:
		return Color(0.50, 0.90, 0.55)
	if d <= 2:
		return Color(1.0, 0.92, 0.60)
	return Color(1.0, 0.66, 0.30) if d <= 5 else Color(1.0, 0.38, 0.33)


## Élite (1) o boss (2), come li conta il server.
static func rango_di(e: Entita) -> int:
	if e == null or e.tipo != "m":
		return 0
	var d: Dictionary = Dati.MOBS.get(String(e.info.get("ty", "")), {})
	if d.has("mecc") or d.get("boss", false) or d.get("dungeonBoss", false) or d.get("worldBoss", false):
		return 2
	return 1 if e.postura >= 0 or float(d.get("hp", 0)) >= 1000.0 else 0


## A ogni fotogramma. `s`: lo stato del boss (altolivello.gd), vuoto per tutti gli altri.
func metti(e: Entita, s := {}) -> void:
	visible = e != null or not s.is_empty()
	if not visible:
		_chi = null
		return
	var nuovo := e != _chi or (grande and _nome == "")
	_chi = e
	var hp := float(s.get("hp", e.hp if e != null else 0.0))
	var mhp := maxf(1.0, float(s.get("mhp", e.mhp if e != null else 1.0)))
	var nome := String(s.get("n", e.nome if e != null else ""))
	if gioco.incursione is IncursioneTegata and (grande or (e != null and e.corpo != null and e.corpo.has_meta("esattore"))):          # Tegata si è preso anche il nome di chi lo guarda
		nome = (gioco.incursione as IncursioneTegata).nome_del_boss(nome)
	var livello := e.lvl if e != null else int(Dati.MOBS.get(String(s.get("ty", "")), {}).get("lvl", 1))
	if nuovo or nome != _nome or livello != _livello:
		_nome = nome
		_livello = livello
		_rango = 2 if grande else rango_di(e)
		_sotto = _mestiere(e)
		_col = _colore_nome(e)
		for v in _voci.values():
			(v as Control).queue_free()
		_voci.clear()
		queue_redraw()
	var con_vita: bool = e == null or e.tipo in ["m", "p"]
	vita.visible = con_vita
	if con_vita:
		vita.colore = Pezzi.VITA_AMICA if e != null and e.tipo == "p" and not gioco.ostile(e) else (Pezzi.VITA if int(s.get("sc", 0)) == 0 else Color(0.62, 0.55, 0.48))
		vita.destra = "%d%%" % int(ceil(hp / mhp * 100.0))
		vita.metti(hp / mhp, "%s / %s" % [Pezzi.migliaia(int(hp)), Pezzi.migliaia(int(mhp))], nuovo)
	# Postura: quando si spezza lampeggia vuota col suo nome
	var sq: bool = e != null and e.squilibrato
	postura.visible = e != null and e.postura >= 0
	if postura.visible:
		postura.metti(0.0 if sq else e.postura / 100.0, "", nuovo)
		if sq != _squil:
			_squil = sq
			queue_redraw()
	_metti_lancio(e.id if e != null else int(s.get("id", 0)))
	if grande:
		_metti_stato(s)
	_metti_effetti(e)
	_disponi()


func _mestiere(e: Entita) -> String:
	if e == null:
		return ""
	if e.tipo == "n":
		return String(Dati.gioco.get("NPC_ROLES", {}).get(String(e.info.get("role", "")), {}).get("title", ""))
	if e.tipo == "p":
		return "%s  ·  %s" % [Dati.CLASSES.get(String(e.info.get("cls", "")), {}).get("name", ""), Dati.KINGDOMS.get(String(e.info.get("kd", "")), {}).get("name", "")]
	return ""


func _colore_nome(e: Entita) -> Color:
	if e == null:
		return Color(1.0, 0.80, 0.62)
	match e.tipo:
		"m": return Color(1.0, 0.80, 0.66)
		"n": return Color(0.72, 0.96, 0.78)
		"p": return Stile.regno(String(e.info.get("kd", "")), true).lightened(0.25)
		"d": return e.colore_nome.lightened(0.15)
	return Stile.TESTO


func _metti_lancio(id: int) -> void:
	var l: Dictionary = gioco.lanci_nemici.get(id, {})
	var resta: float = float(l.get("fine", 0.0)) - float(gioco.ora())
	var acceso := not l.is_empty() and resta > 0.0
	var prima := lancio.visible
	lancio.visible = acceso
	if not acceso:
		if prima:
			_targa.queue_redraw()
		return
	lancio.destra = ("%.1f s" % (resta / 1000.0)).replace(".", ",")
	lancio.metti(1.0 - resta / maxf(1.0, float(l.durata)), String(l.nome), not prima)
	# l'Interruzione: quale tasto, e se è pronta
	var cosa := ""
	var pronta := false
	for t in gioco.hud.tasti:
		if t.ruolo == "interr" and not t.spento:
			pronta = t.secondi <= 0.05
			cosa = Tasti.nome_barra(t.indice) if pronta else "fra %d s" % int(ceil(t.secondi))
			break
	if cosa != _avverti or pronta != _pronta or not prima or pronta:
		_avverti = cosa
		_pronta = pronta
		_targa.queue_redraw()


func _metti_stato(s: Dictionary) -> void:
	var d: Dictionary = Dati.MOBS.get(String(s.get("ty", "")), {})
	var fasi: Array = d.get("mecc", {}).get("fasi", [])
	if int(s.get("sa", 0)) == 1:                 # la Firma di Sangue: una fase in più
		fasi = fasi + [Dati.gioco.INCURSIONI[String(s.ty).trim_prefix("esa_")].sangue.fase]
	var soglie: Array = []
	for i in range(1, fasi.size()):
		soglie.append(float(fasi[i].sotto))
	if soglie != vita.segni:
		vita.segni = soglie
		vita.queue_redraw()
	var righe: Array = []
	var f := int(s.get("f", 0))
	if f < fasi.size():
		righe.append(String(fasi[f].nome))
	var grave := false
	if int(s.get("sc", 0)) > 0:
		righe.append("Corazza: abbattete i servitori (%d)" % int(s.sc))
	if int(s.get("fu", 0)) == 1:
		righe.append("IN FURIA")
		grave = true
	elif int(s.get("fuS", -1)) >= 0:
		var fu := int(s.fuS)
		righe.append("Furia fra %d:%02d" % [fu / 60, fu % 60])
		grave = fu < 30
	var t := "    ·    ".join(PackedStringArray(righe))
	if righe.size() > 2 and Pezzi.larga(t, 16) > larga:          # non ci sta tutto: il nome della fase è quello che serve meno
		t = "    ·    ".join(PackedStringArray(righe.slice(1)))
	if stato.text != t:
		stato.text = t
		stato.add_theme_color_override("font_color", Color(1.0, 0.50, 0.40) if grave else Color(1.0, 0.86, 0.62))


## Quello che ha messo addosso chi gioca (ferite, veleni, marchi), più stordimento e Squilibrio.
func _metti_effetti(e: Entita) -> void:
	var ora: float = gioco.ora()
	var ci_sono := {}
	if e != null and gioco.effetti_bersagli.has(e.id):
		var d: Dictionary = gioco.effetti_bersagli[e.id]
		for nome: String in d.keys():
			if float(d[nome]) <= ora:
				d.erase(nome)
				continue
			ci_sono[nome] = true
			if not _voci.has(nome):
				var v := Pezzi.Effetto.new(30)
				v.icona = nome if Icone.ha(nome) else ""
				v.colore = Color(1.0, 0.50, 0.40)
				var voce: Dictionary = Dati.SKILLS.get(nome, Dati.BUFFS.get(nome, {}))
				v.glifo = String(voce.get("glyph", "?"))
				v.nome = String(voce.get("name", nome))
				v.desc = String(Dati.BUFFS.get(nome, {}).get("desc", ""))
				if nome == "__stordito":
					v.nome = "Stordito"
					v.desc = "Non si muove, non colpisce e perde il lancio in corso."
					v.colore = Color(1.0, 0.96, 0.55)
				elif nome == "__squilibrato":
					v.nome = "Squilibrato"
					v.desc = "La Postura è spezzata: resta stordito e subisce più danni da chiunque."
					v.colore = Stile.ORO_CHIARO
				_voci[nome] = v
				effetti.add_child(v)
			var q: Pezzi.Effetto = _voci[nome]
			q.fine = float(d[nome])
			q.tempo(ora)
	for nome in _voci.keys():
		if not ci_sono.has(nome):
			(_voci[nome] as Control).queue_free()
			_voci.erase(nome)


## Dall'alto in basso, solo ciò che c'è. L'altezza finale serve a chi sta sotto (avvisi, il secondo riquadro).
func _disponi() -> void:
	var m := 24.0 if not grande else 10.0
	var y := 34.0 if not grande else 42.0
	if _sotto != "":
		y += 19.0
	if vita.visible:
		_a(vita, m, y, larga - m * 2.0, vita.custom_minimum_size.y)
		y += vita.custom_minimum_size.y + 3.0
	if postura.visible:
		_a(postura, m + 16.0, y, larga - m * 2.0 - 32.0, 9.0)
		y += 12.0
	if grande:
		_a(stato, 0.0, y + 1.0, larga, 22.0)
		y += 26.0
	if lancio.visible:
		_a(lancio, m + 22.0, y + 3.0, larga - m * 2.0 - 44.0, 25.0)
		_a(_targa, larga - m - 22.0, y + 3.0, 150.0, 25.0)
		y += 33.0
	if not _voci.is_empty():
		var l := effetti.get_combined_minimum_size()
		_a(effetti, (larga - l.x) * 0.5, y + 3.0, l.x, l.y)
		y += l.y + 4.0
	pulsanti.visible = pulsanti.get_children().any(func(c: Control) -> bool: return c.visible)
	if pulsanti.visible:
		var l := pulsanti.get_combined_minimum_size()
		_a(pulsanti, (larga - l.x) * 0.5, y + 4.0, l.x, l.y)
		y += l.y + 6.0
	if absf(size.y - y) > 0.5 or size.x != larga:
		size = Vector2(larga, y)
		queue_redraw()


static func _a(c: Control, x: float, y: float, l: float, h: float) -> void:
	var p := Vector2(roundf(x), roundf(y))
	if c.position != p:
		c.position = p
	if c.size != Vector2(l, h):
		c.size = Vector2(l, h)


func _disegna_targa() -> void:
	if not lancio.visible or _avverti == "":
		return
	var r := Rect2(10, 0, 0, 25)
	var testo := "Interrompi" if _pronta else _avverti
	var lt := Pezzi.larga(testo, 16)
	var chiave := Pezzi.larga(_avverti, 16) + 13.0 if _pronta else 0.0
	r.size.x = lt + chiave + 22.0
	var rid := _targa.get_canvas_item()
	var s := Stile.d_smussi(r, 5.0)
	if _pronta:
		var p := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.012)
		Stile.d_ombra(rid, r, 12.0, Color(0.35, 0.68, 1.0, 0.30 + 0.35 * p))
		Stile.d_riempi(rid, s, Color(0.16, 0.42, 0.78), Color(0.05, 0.17, 0.40))
		Stile.d_linea(rid, s, Color(0.72, 0.90, 1.0, 0.75 + 0.25 * p), 1.6, true)
		Pezzi.targa_tasto(_targa, Vector2(r.position.x + 5, 3), _avverti, 15, true)
	else:
		Stile.d_riempi(rid, s, Color(0.08, 0.10, 0.20, 0.9), Color(0.04, 0.05, 0.11, 0.9))
		Stile.d_linea(rid, s, Color(0.5, 0.58, 0.8, 0.5), 1.1, true)
	Pezzi.scrivi(_targa, Vector2(r.end.x - 11.0, 18.0), testo, 16, Color.WHITE if _pronta else Stile.TESTO_3, 1)


func _draw() -> void:
	var rid := get_canvas_item()
	var c := larga * 0.5
	var f := Stile.titoli()
	var mis := 29 if grande else 22
	var l := Pezzi.larga(_nome, mis, f)
	var alta := (38.0 if grande else 30.0) + (19.0 if _sotto != "" else 0.0)
	# la fascia scura dietro il nome, che svanisce ai lati
	var mezza := maxf(l * 0.5 + 90.0, 170.0)
	var pts := PackedVector2Array([Vector2(c - mezza, 1), Vector2(c - mezza * 0.45, 1), Vector2(c + mezza * 0.45, 1), Vector2(c + mezza, 1),
			Vector2(c + mezza, alta), Vector2(c + mezza * 0.45, alta), Vector2(c - mezza * 0.45, alta), Vector2(c - mezza, alta)])
	var pieno := Color(0.010, 0.014, 0.045, 0.66)
	var nulla := Color(pieno, 0.0)
	RenderingServer.canvas_item_add_triangle_array(rid, PackedInt32Array([0, 1, 6, 0, 6, 7, 1, 2, 5, 1, 5, 6, 2, 3, 4, 2, 4, 5]), pts, PackedColorArray([nulla, pieno, pieno, nulla, nulla, pieno, pieno, nulla]))
	var y := 30.0 if grande else 24.0
	Pezzi.scrivi(self, Vector2(c, y), _nome, mis, _col, 0, f, 6)
	if _sotto != "":
		Pezzi.scrivi(self, Vector2(c, y + 19.0), _sotto, 15, Stile.TESTO_2, 0)
	var ch: Entita = _chi if is_instance_valid(_chi) else null
	if ch != null and ch.tipo in ["n", "d"]:
		return
	var mio := int(gioco.io.get("lvl", 1))
	var cl := colore_livello(_livello, mio) if ch == null or ch.tipo == "m" else Stile.TESTO
	if _rango > 0:
		Pezzi.rango(self, Vector2(c - l * 0.5 - (24.0 if grande else 20.0), y - (9.0 if grande else 7.0)), 13.0 if grande else 9.5, _rango)
	var lx := c + l * 0.5 + 12.0
	Pezzi.scrivi(self, Vector2(lx, y), str(_livello), mis - 5, cl, -1, f, 6)
	if _squil:
		Pezzi.scrivi(self, Vector2(larga - 6.0, y), "SQUILIBRATO", 16, Stile.ORO_CHIARO, 1)
