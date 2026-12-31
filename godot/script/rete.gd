extends Node
## Connessione WebSocket con il server di gioco (server/index.js): messaggi JSON con il campo `t`.

signal aperta
signal chiusa
signal messaggio(m: Dictionary)

## Messaggi con frasi scritte dal server: i tasti ci stanno come segnaposto ({abilita}, {cavalcatura}…) perché chi gioca
## li può cambiare, e la lettera la mette il client all'arrivo.
const CON_TASTI := ["sys", "err", "notice", "dialog", "mis", "mis_png", "mis_ev", "sblocchi"]

const PORTA := 3000             # quella di server/config.json: si può non scriverla
const DOMANDA := 8.0            # dopo tanti secondi di silenzio si chiede al server «ci sei?»…
const SILENZIO := 24.0          # …e dopo tanti lo si dà per perduto (macchina spenta, rete caduta: il collegamento da sé
                                # se ne accorge solo dopo molti minuti)

var ws: WebSocketPeer = null
var motivo := ""                # perché il server ha chiuso, se l'ha detto (una frase per chi gioca); vuoto se è solo caduto
const OGNI := 3.0               # ogni quanti secondi si misura la linea
const MARGINE := 25.0           # millesimi in più: i passi non ci mettono sempre lo stesso tempo ad arrivare

var linea := 0.0                # quanto ci mette una domanda ad andare e tornare, in millesimi: il valore di mezzo delle ultime misure (un singhiozzo da solo non conta)
var giro := 0.0                 # lo stesso, per i conti: mai più di quattro decimi, e zero quando server e client vanno al passo (il tempo del gioco non è quello dell'orologio)
var muto := 0.0                 # da quanti secondi il server tace (nel mondo parla di continuo)
var copia_diversa := false      # il server ha regole di un'altra versione rispetto ai dati di questa copia (server/impronta.js): lo si dice alla scelta e in chat
var _misure: Array[float] = []
var _fra_misura := 0.0
var _chiesto := false
var _risponde := false          # questo server conosce la domanda (i più vecchi no: con loro il silenzio non dice nulla)
var _prima := 0
var _aperta := false
var _gestori: Dictionary = {}   # t → Array[Callable]
var _filo: StreamPeerGZIP = null        # il filo stretto (server/filo.js): un flusso solo per tutto il collegamento, un messaggio per riga
var _avanzo := PackedByteArray()        # la riga arrivata a metà


## Nel browser: l'indirizzo da cui è stata aperta la pagina (il server del gioco è lo stesso che la serve).
static func ospite_web() -> String:
	if not OS.has_feature("web"):
		return ""
	return str(JavaScriptBridge.eval("window.location.host", true))


static func sicuro_web() -> bool:
	return OS.has_feature("web") and str(JavaScriptBridge.eval("window.location.protocol", true)) == "https:"


## L'indirizzo scritto da chi gioca, ripulito: «nome:porta» (con https:// davanti se il collegamento dev'essere cifrato). Va bene
## anche la riga che il server stampa («Su questo computer: http://localhost:3000»), con il percorso in fondo o senza la porta.
static func pulisci_indirizzo(scritto: String) -> String:
	var s := scritto.strip_escapes().strip_edges()
	var cifrato := false
	var i := s.rfind("://")
	if i >= 0:
		cifrato = s.substr(0, i).to_lower().ends_with("https") or s.substr(0, i).to_lower().ends_with("wss")
		s = s.substr(i + 3)
	for fine in ["/", "?", "#", " "]:
		s = s.get_slice(fine, 0)
	if s.is_empty():
		return ""
	if s.count(":") > 1 and not s.begins_with("["):
		s = "[" + s + "]"           # un indirizzo IPv6 scritto nudo
	var ha_porta := s.contains("]:") if s.begins_with("[") else s.contains(":")
	if not ha_porta and not cifrato:
		s += ":%d" % PORTA
	return ("https://" if cifrato else "") + s


func connetti(indirizzo: String) -> void:
	var url := ""
	if OS.has_feature("web"):
		# nel browser è l'indirizzo della pagina: se è arrivata in https, anche il collegamento dev'essere cifrato
		url = ("wss://" if sicuro_web() else "ws://") + indirizzo + "/ws"
	else:
		var pulito := pulisci_indirizzo(indirizzo)
		url = ("wss://" + pulito.trim_prefix("https://") if pulito.begins_with("https://") else "ws://" + pulito) + "/ws"
	chiudi()                 # mai due collegamenti insieme
	motivo = ""
	muto = 0.0
	_chiesto = false
	_risponde = false
	_misure.clear()
	_fra_misura = 0.0
	giro = 0.0
	linea = 0.0
	_filo = null
	_avanzo = PackedByteArray()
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


func _process(dt: float) -> void:
	Gesti.passa(dt)
	# (un fotogramma lunghissimo — si costruisce qualcosa, la finestra viene trascinata — non è silenzio del server)
	var ora := Time.get_ticks_msec()
	var passato := minf(minf(dt, (ora - _prima) / 1000.0), 0.5)
	_prima = ora
	if ws == null:
		return
	ws.poll()
	var stato := ws.get_ready_state()
	if stato == WebSocketPeer.STATE_OPEN:
		if not _aperta:
			_aperta = true
			manda({"t": "eco", "z": 1})          # `z`: sappiamo leggere il filo stretto; un server di prima non lo guarda e continua col testo
			aperta.emit()
		_fra_misura -= passato
		if _fra_misura <= 0.0:
			_fra_misura = OGNI if _misure.size() >= 5 else 0.5
			manda({"t": "eco", "n": ora})
		if ws != null and ws.get_available_packet_count() > 0:
			muto = 0.0
			_chiesto = false
		else:
			_nel_silenzio(passato)
			if ws == null:
				return
		var questo := ws             # un messaggio può far chiudere il collegamento (o aprirne un altro) a metà della fila
		while ws == questo and questo.get_available_packet_count() > 0:
			var pacco := questo.get_packet()
			if questo.was_string_packet():
				_arriva(pacco.get_string_from_utf8())
				continue
			for riga in _srotola(pacco):
				if ws != questo:
					break
				_arriva(riga)
	elif stato == WebSocketPeer.STATE_CLOSED:
		# il perché sta nella chiusura stessa: i messaggi arrivati insieme a lei si perdono (la coda si svuota)
		motivo = ws.get_close_reason() if ws.get_close_code() == 4000 else ""
		ws = null
		_aperta = false
		chiusa.emit()


func _arriva(testo: String) -> void:
	var m = JSON.parse_string(testo)
	if not (m is Dictionary and m.has("t")):
		return
	if m.t == "eco":
		_risponde = true
		if m.get("n") != null:
			_misura(Time.get_ticks_msec() - float(m.n))
		return
	if CON_TASTI.has(m.t):
		_scrivi_tasti(m)
	messaggio.emit(m)
	for f: Callable in _gestori.get(m.t, []):
		if f.is_valid():
			f.call(m)


func _misura(ms: float) -> void:
	_misure.append(ms)
	if _misure.size() > 7:
		_misure.pop_front()
	var in_fila := _misure.duplicate()
	in_fila.sort()
	linea = in_fila[in_fila.size() / 2]
	giro = 0.0 if AlPasso.ora >= 0.0 else minf(linea, 400.0)


## Fra quanto si decide davvero una cosa che il server farà succedere fra `ms`. Il messaggio è arrivato mezzo giro dopo, e l'ultimo passo di chi gioca ci metterà un altro mezzo giro ad
## arrivare di là: chi vede l'avviso ancora aperto, e ne esce, dev'essere fuori anche per il server.
func in_tempo(ms: float) -> float:
	return maxf(ms - prima(), ms * 0.5)


func prima() -> float:
	return giro + MARGINE if giro > 0.0 else 0.0


## Un pacco del filo stretto: dentro ci sono una o più righe intere, a volte l'ultima a metà (il resto è nel pacco dopo).
func _srotola(pacco: PackedByteArray) -> PackedStringArray:
	if _filo == null:
		_filo = StreamPeerGZIP.new()
		_filo.start_decompression(true, 1 << 20)
	var da := 0
	while da < pacco.size():                                     # un pacco grosso (chi entra riceve la borsa e tutto il mondo attorno) può non starci in una volta
		var fatto: Array = _filo.put_partial_data(pacco.slice(da))
		var pronti := _filo.get_available_bytes()
		if pronti > 0:
			_avanzo.append_array(_filo.get_data(pronti)[1])
		if int(fatto[0]) != OK or (int(fatto[1]) == 0 and pronti == 0):
			push_warning("Il filo stretto si è rotto: si chiude il collegamento")
			ws.close()
			return PackedStringArray()
		da += int(fatto[1])
	var fine := _avanzo.rfind(10)
	if fine < 0:
		return PackedStringArray()
	var righe := _avanzo.slice(0, fine).get_string_from_utf8().split("\n")
	_avanzo = _avanzo.slice(fine + 1)
	return righe


func _nel_silenzio(passato: float) -> void:
	muto += passato
	if muto > DOMANDA and not _chiesto:
		_chiesto = true
		manda({"t": "eco"})
	if muto > SILENZIO and _risponde:
		chiudi()
		motivo = ""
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
