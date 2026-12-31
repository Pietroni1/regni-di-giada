class_name Salute
extends Node
## Come sta il gioco su questo computer: quanti fotogrammi fa, e se è incappato in un errore.
##  · La grafica parte «Alta» per tutti. A chi non l'ha mai scelta, e ha un computer che non ce la fa (fotogramma di mezzo sotto i 38 al secondo per due finestre di fila), scende da sé di un
##    gradino. Poi si rimisura: se non è servito a niente (il freno era un altro: un limite a 30 della scheda, il processore) torna com'era e non ci riprova; se è servito lo si dice in chat.
##    Non risale mai da sola, e appena la si sceglie a mano non si tocca più.
##  · Gli errori di script Godot li scrive in un file che nessuno apre (`REGISTRO`). Qui lo si rilegge ogni mezzo minuto, e quelli nuovi vanno a chi tiene il server insieme alle misure: una riga
##    in data/segnalazioni.log (server/world.js, `rapporto`). Dice solo del gioco e del computer, e si spegne nelle Impostazioni.

const REGISTRO := "user://logs/godot.log"
const FINESTRA := 8.0            # secondi di fotogrammi in una misura
const QUIETE := 6.0              # secondi da lasciar passare dopo un caricamento o un cambio di grafica: la scheda sta ancora imparando
const LENTO := 1000.0 / 38.0     # millesimi: con il fotogramma di mezzo più lungo di così si gioca male
const GRADI := ["Bassa", "Media", "Alta"]
const OGNI_REGISTRO := 30.0
const OGNI_MISURE := 1200.0

static var unica: Salute = null

var mezzo := 0.0                 # l'ultima finestra piena, in millesimi: il fotogramma di mezzo…
var peggio := 0.0                # …e l'uno per cento peggiore
var velo := 0.0                  # quanti secondi è durato l'ultimo caricamento
var _principale: Node = null
var _tempi := PackedFloat32Array()
var _somma := 0.0
var _quiete := QUIETE
var _lente := 0                  # finestre lente di fila
var _provo := {}                 # scesa di un gradino, e ancora da vedere se è servito: {da, mezzo}
var _ferma := false              # scendere non serve: per questa volta non si tocca più
var _da_dire := ""               # è scesa prima di entrare nel mondo: si dice appena c'è una chat
var _prima := 0
var _parte := 0                  # quando è cominciato il caricamento (ms)
var _letto := 0                  # fin dove si è già letto il registro
var _detti := {}                 # gli errori già mandati
var _nuovi := {}                 # quelli da mandare: errore → quante volte
var _fra_registro := OGNI_REGISTRO
var _fra_misure := 180.0


func _init(principale: Node = null) -> void:
	name = "Salute"
	process_mode = Node.PROCESS_MODE_ALWAYS
	_principale = principale
	unica = self


func _process(_dt: float) -> void:
	var adesso := Time.get_ticks_usec()
	var passato := (adesso - _prima) / 1000.0 if _prima > 0 else 0.0
	_prima = adesso
	if _principale == null:
		return
	var stato := String(_principale.stato)
	if stato == "andata" and _parte == 0:
		_parte = Time.get_ticks_msec()
	elif stato != "andata" and _parte > 0:
		if stato == "mondo":
			velo = (Time.get_ticks_msec() - _parte) / 1000.0
		_parte = 0
	if _vale(stato):
		senti(passato)
	else:
		daccapo()
	if stato == "mondo":
		_racconta(passato / 1000.0)


## Si misura solo quello che vede chi gioca: non i caricamenti, le prove, i filmati, la finestra lasciata dietro un'altra (lì il sistema rallenta tutto apposta).
func _vale(stato: String) -> bool:
	return (stato == "mondo" or stato == "soglia") and _principale.velo == null and DisplayServer.get_name() != "headless" and RenderingServer.render_loop_enabled \
			and AlPasso.ora < 0.0 and not OS.has_feature("movie") and not _principale._arg.has("comandi") and get_window().has_focus()


func daccapo() -> void:
	_quiete = QUIETE
	_tempi.clear()
	_somma = 0.0


## Un fotogramma durato `ms`.
func senti(ms: float) -> void:
	if _quiete > 0.0:
		_quiete -= ms / 1000.0
		return
	_tempi.append(ms)
	_somma += ms
	if _somma < FINESTRA * 1000.0 or _tempi.size() < 20:
		return
	_tempi.sort()
	mezzo = _tempi[_tempi.size() / 2]
	peggio = _tempi[mini(_tempi.size() - 1, int(_tempi.size() * 0.99))]
	_tempi.clear()
	_somma = 0.0
	_giudica()


func _giudica() -> void:
	if Impostazioni.qualita_scelta:                # la sceglie chi gioca: non si tocca, nemmeno per rimettere quella di prima (magari è stata appena cambiata a mano)
		_provo = {}
		_lente = 0
		return
	if not _provo.is_empty():
		if mezzo < float(_provo.mezzo) * 0.9:
			_da_dire = "La grafica è scesa a «%s»: il gioco andava a %d fotogrammi al secondo, adesso a %d. Si cambia nelle Impostazioni." % [
					GRADI[Impostazioni.qualita], roundi(1000.0 / float(_provo.mezzo)), roundi(1000.0 / mezzo)]
			Impostazioni.salva()
		else:                                      # il freno era un altro: com'era prima, e basta
			Impostazioni.qualita = int(_provo.da)
			Impostazioni.applica()
			_ferma = true
			_quiete = QUIETE
		_provo = {}
		return
	_lente = _lente + 1 if mezzo > LENTO else 0
	if _lente < 2 or _ferma or Impostazioni.qualita <= 0:
		return
	_lente = 0
	_provo = {"da": Impostazioni.qualita, "mezzo": mezzo}
	Impostazioni.qualita -= 1
	Impostazioni.applica()
	_quiete = QUIETE


# ------------------------------------------------------------------ a chi tiene il server
func _racconta(passato: float) -> void:
	if _da_dire != "" and _principale.gioco != null and _principale.gioco.hud != null:
		_principale.gioco.hud.riga_chat(_da_dire, Color(1.0, 0.82, 0.5))
		_da_dire = ""
		_fra_misure = minf(_fra_misure, 20.0)
	_fra_registro -= passato
	if _fra_registro <= 0.0:
		_fra_registro = OGNI_REGISTRO
		_rileggi()
		if not _nuovi.is_empty() and Impostazioni.racconta:
			var l: Array = []
			for q: String in _nuovi:
				l.append("%d× %s" % [_nuovi[q], q])
			Rete.manda({"t": "rapporto", "err": l.slice(0, 8), "info": info()})
		_nuovi.clear()
	_fra_misure -= passato
	if _fra_misure <= 0.0 and mezzo > 0.0:
		_fra_misure = OGNI_MISURE
		if Impostazioni.racconta:
			Rete.manda({"t": "rapporto", "info": info()})


## Quello che il gioco sa di sé: va anche con `/segnala` (hud.gd).
func info() -> Dictionary:
	var f := get_window().size
	return {"fps": int(Engine.get_frames_per_second()), "mezzo": snappedf(mezzo, 0.1), "peggio": snappedf(peggio, 0.1), "velo": snappedf(velo, 0.1), "linea": int(Rete.linea),
			"qualita": Impostazioni.qualita, "stile": Antico.modo, "schermo": "%dx%d" % [f.x, f.y], "scheda": RenderingServer.get_video_adapter_name(), "cpu": OS.get_processor_name(),
			"ram": snappedf(float(OS.get_memory_info().get("physical", 0)) / 1073741824.0, 0.1), "sistema": OS.get_name(), "copia": String(Dati.gioco.get("impronta", ""))}


func _rileggi() -> void:
	var f := FileAccess.open(REGISTRO, FileAccess.READ)
	if f == null:
		return
	var lungo := f.get_length()
	if lungo < _letto:                       # un altro registro: il gioco è ripartito
		_letto = 0
	if lungo == _letto:
		return
	f.seek(maxi(_letto, lungo - 65536))
	var testo := f.get_buffer(lungo - f.get_position()).get_string_from_utf8()
	_letto = lungo
	var e := errori(testo)
	for q: String in e:
		if not _detti.has(q):
			_detti[q] = true
			_nuovi[q] = e[q]


## Gli errori di script in un pezzo di registro: «che cosa — funzione (file:riga)» → quante volte.
static func errori(testo: String) -> Dictionary:
	var r := {}
	var righe := testo.split("\n")
	for i in righe.size():
		if not righe[i].begins_with("SCRIPT ERROR:"):
			continue
		var dove := righe[i + 1].strip_edges() if i + 1 < righe.size() else ""
		var q := righe[i].trim_prefix("SCRIPT ERROR:").strip_edges()
		if dove.begins_with("at:"):
			q += " — " + dove.trim_prefix("at:").strip_edges().replace("res://script/", "")
		q = q.left(230)
		r[q] = int(r.get(q, 0)) + 1
	return r
