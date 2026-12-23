extends Node
## Connessione WebSocket con il server di gioco (server/index.js): messaggi JSON con il campo `t`.

signal aperta
signal chiusa
signal messaggio(m: Dictionary)

## Messaggi con frasi scritte dal server: i tasti ci stanno come segnaposto ({abilita}, {cavalcatura}…) perché chi gioca
## li può cambiare, e la lettera la mette il client all'arrivo.
const CON_TASTI := ["sys", "err", "notice", "dialog", "mis", "mis_png", "mis_ev", "sblocchi"]

var ws: WebSocketPeer = null
var motivo := ""                # perché il server ha chiuso, se l'ha detto (una frase per chi gioca); vuoto se è solo caduto
var _aperta := false
var _gestori: Dictionary = {}   # t → Array[Callable]


## Nel browser: l'indirizzo da cui è stata aperta la pagina (il server del gioco è lo stesso che la serve).
static func ospite_web() -> String:
	if not OS.has_feature("web"):
		return ""
	return str(JavaScriptBridge.eval("window.location.host", true))


static func sicuro_web() -> bool:
	return OS.has_feature("web") and str(JavaScriptBridge.eval("window.location.protocol", true)) == "https:"


func connetti(indirizzo: String) -> void:
	var url := indirizzo.strip_edges()
	if not url.begins_with("ws"):
		# nel browser, se la pagina è arrivata in https, anche il collegamento dev'essere cifrato
		url = ("wss://" if sicuro_web() else "ws://") + url
	if not url.ends_with("/ws"):
		url = url.trim_suffix("/") + "/ws"
	chiudi()                 # mai due collegamenti insieme
	motivo = ""
	ws = WebSocketPeer.new()
	# con il buffer predefinito (64 KB) si legge al massimo quel tanto a fotogramma: a pochi fotogrammi al secondo, in una
	# zona affollata (boss, branchi, effetti) i messaggi restavano in coda per minuti
	ws.inbound_buffer_size = 4 * 1024 * 1024
	ws.max_queued_packets = 16384
	var err := ws.connect_to_url(url)
	if err != OK:
		ws = null
		chiusa.emit()


## Chiude il collegamento da questa parte. Non emette `chiusa`, che è per le cadute: chi chiude lo sa già.
func chiudi() -> void:
	if ws != null:
		ws.close()
	ws = null
	_aperta = false


## Registra una funzione per un tipo di messaggio.
func su(t: String, f: Callable) -> void:
	if not _gestori.has(t):
		_gestori[t] = []
	_gestori[t].append(f)


func togli_gestori() -> void:
	_gestori.clear()


func manda(m: Dictionary) -> void:
	if ws != null and _aperta:
		ws.send_text(JSON.stringify(m))


func _process(_dt: float) -> void:
	if ws == null:
		return
	ws.poll()
	var stato := ws.get_ready_state()
	if stato == WebSocketPeer.STATE_OPEN:
		if not _aperta:
			_aperta = true
			aperta.emit()
		var questo := ws             # un messaggio può far chiudere il collegamento (o aprirne un altro) a metà della fila
		while ws == questo and questo.get_available_packet_count() > 0:
			var m = JSON.parse_string(questo.get_packet().get_string_from_utf8())
			if m is Dictionary and m.has("t"):
				if CON_TASTI.has(m.t):
					_scrivi_tasti(m)
				messaggio.emit(m)
				for f: Callable in _gestori.get(m.t, []):
					if f.is_valid():
						f.call(m)
	elif stato == WebSocketPeer.STATE_CLOSED:
		# il perché sta nella chiusura stessa: i messaggi arrivati insieme a lei si perdono (la coda si svuota)
		motivo = ws.get_close_reason() if ws.get_close_code() == 4000 else ""
		ws = null
		_aperta = false
		chiusa.emit()


static func _scrivi_tasti(v: Variant) -> Variant:
	if v is String:
		return Tasti.sostituisci(v) if String(v).contains("{") else v
	if v is Dictionary:
		for k in v:
			v[k] = _scrivi_tasti(v[k])
	elif v is Array:
		for i in v.size():
			v[i] = _scrivi_tasti(v[i])
	return v
