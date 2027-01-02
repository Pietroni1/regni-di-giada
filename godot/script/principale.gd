extends Node
## Avvio: la soglia dei Regni (accesso, scelta e creazione del personaggio: accesso.gd sopra la scena soglia.gd), poi la
## partita. Qui stanno il collegamento col server e il passaggio da una schermata all'altra. Dove si è lo dice `stato`:
##   "soglia"    le schermate d'accesso
##   "andata"    si è scelto un personaggio: la visuale attraversa l'anello di luna, il velo copre tutto, il mondo si
##               costruisce un pezzo per volta; quando è pronto si chiede al server di entrare (`play`: così il personaggio
##               non sta fermo in mezzo ai lupi mentre si carica) e il velo si apre appena il mondo si vede davvero
##   "mondo"     si gioca
##   "ritorno"   «Cambia personaggio», oppure il collegamento è caduto: velo, via il mondo, di nuovo la soglia
## Andata e ritorno sono una funzione sola ciascuno, un'attesa dopo l'altra (`_vai_nel_mondo`, `_torna_alla_soglia`). Chi le
## deve fermare — il collegamento che cade, il server che tace — non smonta niente: scrive in `_caduta` che cosa dire a chi
## gioca; al passo dopo l'andata se ne accorge e torna indietro da sé.
##
## Prove automatiche, argomenti dopo `--` (gli script stanno in tools/banco):
##   --server=localhost:3999 --auto=admin:password:Nome      entra subito con quel personaggio, senza scena della soglia
##       (--soglia=1 la vuole lo stesso) · --comandi="/level 30;attendi 2;foto x"   copione, una volta nel mondo
##   --ingresso="aspetta porta;scrivi 0 admin;…"              copione dalla prima schermata, come chi gioca (vedi `_ingresso`)
##   --solo=Nome [--foto_inizio=1]                            la partita in solitaria del pacchetto (crea il personaggio se manca)
##   --foto=cartella · --errore=testo (un avviso sulla porta) · --tempi=1 (quanto dura ogni pezzo della costruzione)

const PAZIENZA := 12.0         # secondi senza una risposta del server prima di arrendersi

var stato := "soglia"
var gioco: Gioco = null
var soglia: Soglia = null
var accesso: Accesso = null
var velo: Velo = null
var personaggi: Array = []
var quanti_max := 4
var _server := ""              # con chi si sta parlando, e con quali credenziali
var _utente := ""
var _pass := ""
var _registra := false
var _solo := false             # il collegamento in corso è verso il server interno
var _solo_da := 0              # quando è partito il tentativo (ms)
var _solo_registrato := false
var _tentativo := 0            # cambia a ogni nuovo collegamento: chi stava aspettando quello di prima si ferma
var _dentro := false           # accesso riuscito
var _caduta := ""              # perché ci si deve fermare (vedi sopra); vuoto = tutto bene
var _elenco := false           # è arrivato l'elenco dei personaggi
var _torno := false            # l'uscita dal mondo l'ha chiesta chi gioca («Cambia personaggio»)
var _scelto_id := 0            # il personaggio da mettere avanti nella scelta (appena creato, o l'ultimo giocato)
var _aspetto := false          # si aspetta una risposta: le schermate sono ferme, un altro clic non conta
var _scadenza := 0.0           # secondi che restano prima di arrendersi (0 = senza scadenza)
var _prima := 0                # l'ora del fotogramma precedente (ms)
var _fermo := 0                # --tempi=1: il fotogramma più lungo sotto il velo, andando nel mondo (ms)…
var _fermo_a := ""             # …e a che punto era il velo
var _arg: Dictionary = {}


## Detto alla scelta del personaggio e in chat quando il server ha regole di un'altra versione (dopo un aggiornamento: chi ospita ha già la nuova, chi gioca ancora la vecchia).
const COPIA_DIVERSA := "Questa copia del gioco e il server sono di due versioni diverse: se qualcosa non torna, fatti dare la copia nuova."

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var p := a.trim_prefix("--").split("=", true, 1)
		_arg[p[0]] = p[1] if p.size() > 1 else "1"
	Cielo.subito = _arg.has("cielo_subito")      # prove: i cambi d'ora e di tempo non sfumano
	Cielo.giorno_prova = float(_arg.get("cielo_giorno", "0"))      # filmati: un giorno in N secondi di gioco…
	Cielo.ora_prova = float(_arg.get("cielo_ora", "9"))          # …a partire da quest'ora
	if _arg.has("stile"):
		Impostazioni.stile = int(_arg.stile)          # prove: --stile=0 sempre giorno, 1 sempre notte, 2 giorno e notte (non si salva)
	if _arg.has("server"):
		Impostazioni.server = String(_arg.server)
	if _arg.has("passo"):
		add_child(AlPasso.new(int(_arg.passo)))          # filmati: il server avanza un fotogramma alla volta, insieme al disegno
	Incontri.traccia = _arg.has("traccia")
	if _arg.has("cieco"):
		_buio(true)          # prove senza scheda video: non si disegna niente finché il copione non dice «vedi»
	if _arg.has("antico"):
		Antico.modo = int(_arg.antico)          # prove: --antico=0 com'era prima, 1 lo stile antico, 2 com'era nel 1997
	Antico.traduci_tutti(Antico.acceso())
	add_child(Salute.new(self))
	accesso = Accesso.new()
	add_child(accesso)
	accesso.accedi.connect(_accedi)
	accesso.solo.connect(_gioca_solo)
	accesso.gioca.connect(_vai_nel_mondo)
	accesso.crea.connect(func(d: Dictionary) -> void: _chiedi(d.merged({"t": "create"})))
	accesso.cambia_aspetto.connect(func(id: int, sesso: String, asp: Dictionary) -> void:
		_scelto_id = id
		_chiedi({"t": "aspetto", "id": id, "sex": sesso, "asp": asp}))
	accesso.elimina.connect(func(id: int) -> void: _chiedi({"t": "delete", "id": id}))
	accesso.indietro.connect(_torna_alla_porta)
	Rete.aperta.connect(_connesso)
	Rete.chiusa.connect(_disconnesso)
	_ascolta()
	_prima = Time.get_ticks_msec()
	if not _arg.has("soglia") and not _arg.has("foto_inizio") and (_arg.has("auto") or (_arg.has("solo") and Solo.disponibile())):
		accesso.porta()
	else:
		await _apri_la_soglia()
	if _arg.has("errore"):
		accesso.avviso(String(_arg.errore))
	if _arg.has("auto"):
		var p := String(_arg.auto).split(":")
		_accedi(Impostazioni.server, p[0], p[1], false)
	elif _arg.has("solo") and Solo.disponibile():
		if _arg.has("foto_inizio"):          # la schermata com'è prima di premere «Gioca»
			await _senza_veli()
			await _attendi(1.2)              # le scritte finiscono di apparire
			await _foto("solo_inizio")
		_gioca_solo()
	elif _arg.has("ingresso"):
		_ingresso()
	elif _arg.has("comandi") and _arg.has("soglia"):
		_prova_automatica()          # copione sulle schermate d'accesso (senza entrare)


## I messaggi del server che servono prima del gioco (Gioco aggiunge i suoi; tornando alla scelta si riparte da qui).
func _ascolta() -> void:
	Rete.su("auth_err", func(m: Dictionary) -> void:
		if _solo and not _dentro and not _solo_registrato:
			# prima partita su questo computer: l'account interno non c'è ancora
			_solo_registrato = true
			Rete.manda({"t": "register", "user": Solo.UTENTE, "pass": Solo.PASSWORD})
			return
		_risposta()
		accesso.avviso(String(m.get("m", "")))
		if _arg.has("auto") and not _dentro:
			# entrata automatica (script, prove): nessuno può correggere la password, si dice e si chiude
			printerr("Non si entra: ", m.get("m", ""))
			get_tree().quit(2))
	Rete.su("auth_ok", func(m: Dictionary) -> void:
		_dentro = true
		# questa copia e il server hanno le stesse regole? (i server di prima non lo dicono: allora non si sa, e si tace)
		var sua := String(m.get("imp", ""))
		var nostra := String(Dati.gioco.get("impronta", ""))
		Rete.copia_diversa = sua != "" and nostra != "" and sua != nostra
		if not _solo:
			Impostazioni.server = _server
			Impostazioni.utente = _utente
			Impostazioni.salva()
		accesso.avviso(""))
	Rete.su("creato", func(m: Dictionary) -> void: _scelto_id = int(m.id))
	Rete.su("chars", _su_personaggi)
	Rete.su("enter", _su_entra)


# ------------------------------------------------------------------ parlare col server
## Una richiesta dalle schermate (che intanto si sono già fermate, con le loro parole): finché non c'è risposta un secondo
## clic non fa nulla.
func _chiedi(m: Dictionary) -> void:
	if stato != "soglia" or _aspetto:
		return
	_aspetto = true
	_scadenza = PAZIENZA
	Rete.manda(m)


func _in_attesa(testo: String, secondi := PAZIENZA) -> void:
	_aspetto = true
	_scadenza = secondi
	accesso.in_attesa(true, testo)


func _risposta() -> void:
	_aspetto = false
	_scadenza = 0.0
	accesso.in_attesa(false)


## Quanto è passato, per le attese: un fotogramma lunghissimo (si costruisce qualcosa, la finestra viene trascinata) vale al
## più un quarto di secondo, perché la risposta può essere già arrivata e nessuno l'ha ancora letta.
var _passato := 0.0
func _process(_dt: float) -> void:
	var ora := Time.get_ticks_msec()
	_passato = minf((ora - _prima) / 1000.0, 0.25)
	if stato == "andata" and gioco != null and ora - _prima > _fermo:
		_fermo = ora - _prima
		_fermo_a = "%.2f" % velo.quanto
	_prima = ora
	if _scadenza > 0.0:
		_scadenza -= _passato
		if _scadenza <= 0.0:
			Rete.chiudi()
			_disconnesso()


## Aspetta che `cosa` diventi vera. Falso se nel frattempo ci si deve fermare (`_caduta`) o se passano `secondi`: allora
## `altrimenti` è ciò che si dirà a chi gioca ("" = non importa, si va avanti lo stesso).
func _finche(cosa: Callable, secondi: float, altrimenti := "") -> bool:
	while _caduta == "" and not cosa.call():
		await get_tree().process_frame
		secondi -= _passato
		if secondi <= 0.0 and not cosa.call():
			if altrimenti == "":
				return true
			if _caduta == "":
				_esci()
				_caduta = altrimenti
	return _caduta == ""


## Aspetta che si siano disegnati almeno `minimo` fotogrammi e poi il primo svelto: la prima volta che appare qualcosa la
## scheda video si ferma a prepararne i colori. Mai più di `massimo`.
func _fotogrammi(minimo: int, massimo := 0) -> void:
	for i in range(maxi(minimo, massimo)):
		var da := Time.get_ticks_usec()
		await get_tree().process_frame
		if _caduta != "" or (i >= minimo and Time.get_ticks_usec() - da < 60000):
			return


func _accedi(server: String, utente: String, password: String, registra: bool) -> void:
	if stato != "soglia" or _aspetto:
		return
	_server = Rete.ospite_web() if OS.has_feature("web") else Rete.pulisci_indirizzo(server)
	_utente = utente.strip_edges()
	_pass = password
	_registra = registra
	_esci()
	accesso.avviso("")
	_in_attesa("Si bussa alla porta dei Regni…")
	Rete.connetti(_server)


## Partita in solitaria: avvia il server che sta accanto all'eseguibile e ci si collega appena risponde.
func _gioca_solo() -> void:
	if stato != "soglia" or _aspetto:
		return
	_esci()
	_solo = true
	_solo_registrato = false
	_solo_da = Time.get_ticks_msec()
	accesso.avviso("")
	_in_attesa("Si desta il mondo…", 0.0)      # la prima volta può metterci parecchio: la pazienza sta in _riprova_solo
	Solo.avvia()
	Rete.connetti(Solo.indirizzo())


## Il server interno non ha (ancora) risposto: di solito sta finendo di avviarsi, e allora si riprova.
func _riprova_solo() -> void:
	if Solo.acceso_da_altri:
		# il mondo di prima si è spento proprio adesso: tocca a noi
		if not Solo.avvia():
			_solo_fallito()
			return
	elif not Solo.in_piedi():
		# il processo non c'è più: porta presa da un altro programma (si prova la successiva) oppure non parte proprio
		if not Solo.porta_successiva() or not Solo.avvia():
			_solo_fallito()
			return
	elif Time.get_ticks_msec() - _solo_da > 45000:
		_solo_fallito()
		return
	var questo := _tentativo
	await get_tree().create_timer(0.4).timeout
	if questo == _tentativo:
		Rete.connetti(Solo.indirizzo())


func _solo_fallito() -> void:
	_esci()
	Solo.porta = Solo.PORTA
	_risposta()
	accesso.avviso("Il mondo non si avvia. Controlla che la cartella «server_locale» sia accanto al gioco (va estratto tutto lo zip) e che l'antivirus non abbia bloccato node.exe.\nDettagli: %s" % Solo.cartella_salvataggi().path_join("server.log"))


func _connesso() -> void:
	if _solo:
		Rete.manda({"t": "login", "user": Solo.UTENTE, "pass": Solo.PASSWORD})
		return
	Rete.manda({"t": "register" if _registra else "login", "user": _utente, "pass": _pass})


## Si chiude con il server (non si cambia schermata: quello lo fa chi chiama).
func _esci() -> void:
	Rete.chiudi()
	_tentativo += 1
	_dentro = false
	_solo = false
	_torno = false


## «Cambia account» dalla scelta, o «Annulla» mentre ci si collega: si torna alla porta, il collegamento si chiude.
func _torna_alla_porta() -> void:
	if stato != "soglia":
		return
	_esci()
	_risposta()
	accesso.porta()


## Il collegamento è caduto, o il server tace da troppo.
func _disconnesso() -> void:
	if _solo and not _dentro:
		_riprova_solo()
		return
	var testo := _che_cosa_dire()
	_esci()
	match stato:
		"soglia":
			_risposta()
			if accesso.schermata != "porta":
				accesso.porta()
			accesso.avviso(testo)
		"mondo":
			_caduta = testo
			_torna_alla_soglia()
		_:
			_caduta = testo             # l'andata (o il ritorno) se ne accorge al passo dopo
			if gioco != null and not gioco.costruito:
				gioco.smetti()


func _che_cosa_dire() -> String:
	if Rete.motivo != "":
		return "Collegamento chiuso. " + Rete.motivo
	var riparte := ": il personaggio riparte dall'ultimo salvataggio." if gioco != null and gioco.me != null else "."
	if _solo:
		return "Il mondo si è fermato. Premi di nuovo Gioca" + riparte
	if OS.has_feature("web"):
		return "Collegamento perduto: riprova fra poco o ricarica la pagina." if _dentro else "Il server non risponde: riprova fra poco o ricarica la pagina."
	if _dentro:
		return "Collegamento perduto con il server %s. Riprova a entrare%s" % [_server, riparte]
	return "Il server %s non risponde. Chi ospita la partita deve averlo acceso (npm start)." % _server


func _su_personaggi(m: Dictionary) -> void:
	personaggi = m.get("list", [])
	quanti_max = int(m.get("max", 4))
	_elenco = true
	if stato != "soglia":
		return                 # lo mostra chi sta tornando (_torna_alla_soglia)
	_risposta()
	if _arg.has("solo") and _solo and not _torno:
		# prova automatica del pacchetto: alla prima partita crea il personaggio, poi entra
		if personaggi.is_empty():
			Rete.manda({"t": "create", "name": String(_arg.solo), "cls": "lama", "kd": Dati.KINGDOMS.keys()[0], "sex": "m"})
		else:
			var chi: Dictionary = personaggi[0]
			for c in personaggi:
				if String(c.name) == String(_arg.solo):
					chi = c
			_vai_nel_mondo(int(chi.id))
		return
	if _arg.has("auto") and not _torno:
		var parti := String(_arg.auto).split(":")
		var voluto := parti[2] if parti.size() > 2 else ""
		for c in personaggi:
			if String(c.name) == voluto or voluto.is_empty():
				_vai_nel_mondo(int(c.id))
				return
	_mostra_scelta()


func _mostra_scelta() -> void:
	accesso.scelta(personaggi, quanti_max, _scelto_id if not _voce(_scelto_id).is_empty() else _ultimo_giocato())
	if Rete.copia_diversa:
		accesso.avviso(COPIA_DIVERSA, false)


## Un personaggio dell'elenco ({} se non c'è più).
func _voce(id: int) -> Dictionary:
	for c in personaggi:
		if int(c.id) == id:
			return c
	return {}


func _ultimo_giocato() -> int:
	var id := 0
	var quando := -1.0
	for c in personaggi:
		if float(c.get("ult", 0)) > quando:
			quando = float(c.get("ult", 0))
			id = int(c.id)
	return id


# ------------------------------------------------------------------ la soglia
## All'avvio il velo è già chiuso: dietro si caricano le figure e si costruisce la scena, poi si apre sulla porta.
func _apri_la_soglia() -> void:
	_stendi_velo("Regni di Giada")
	velo.mostra(true)
	await velo.chiuso
	await _metti_soglia()
	accesso.porta()
	await _fotogrammi(3, 8)
	Suoni.musica("tema_soglia", 0.1)      # niente salita: il brano comincia da un silenzio
	_apri_velo()


func _metti_soglia() -> void:
	Personaggio.prepara(["base_uomo", "base_donna", "eroe_anim"])
	var q := 0.1
	while true:
		velo.avanza(q, "La luna sale sul lago")
		await _fotogrammi(2)                  # prima si ridisegna il velo, poi si carica la prossima figura
		if Personaggio.arrivati():
			break
		q = minf(q + 0.15, 0.4)
	velo.avanza(0.45, "Qualcuno aspetta davanti all'anello")
	await _fotogrammi(2)
	soglia = Soglia.crea()
	add_child(soglia)
	accesso.soglia = soglia
	velo.avanza(0.85, "")
	await get_tree().process_frame


func _togli_soglia() -> void:
	if soglia != null:
		soglia.queue_free()
	soglia = null
	accesso.soglia = null
	await get_tree().process_frame      # al fotogramma dopo ha rimesso a posto il sole e l'aria: il gioco li trova com'erano


func _stendi_velo(dove: String) -> void:
	velo = Velo.new()
	velo.luogo = dove
	add_child(velo)
	velo.resta(get_tree().root.content_scale_factor)


## La grandezza dell'interfaccia scelta nelle impostazioni vale nel mondo; le schermate d'ingresso restano a misura intera.
## Si cambia solo a velo chiuso.
func _grandezza(nel_mondo: bool) -> void:
	Impostazioni.scala_interfaccia(nel_mondo)
	if velo != null:
		velo.resta(get_tree().root.content_scale_factor)


func _apri_velo() -> void:
	if gioco != null:
		gioco.velato = false           # d'ora in poi chi entra in vista nasce un poco per volta (gioco.gd)
	velo.togli()                       # si dissolve e si toglie da sé
	velo = null
	# da quando si comincia a vedere, l'ora e il tempo che fa tornano a cambiare piano (vedi _vai_nel_mondo)
	get_tree().create_timer(0.45).timeout.connect(func() -> void: Cielo.subito = _arg.has("cielo_subito"))


# ------------------------------------------------------------------ dalla soglia al mondo
func _vai_nel_mondo(id: int) -> void:
	if stato != "soglia" or not _dentro or _aspetto or _voce(id).is_empty():
		return
	stato = "andata"
	_caduta = ""
	_fermo = 0
	_scelto_id = id
	var da := Time.get_ticks_msec()
	var chi := _voce(id)
	accesso.chiudi()
	_stendi_velo(String(chi.get("zona", "")))
	if soglia != null:
		soglia.varca()
		await soglia.varcata
	velo.mostra(soglia == null)
	await velo.chiuso
	await _togli_soglia()
	if _caduta != "":
		_torna_alla_soglia()
		return
	gioco = Gioco.new()
	gioco.partenza = String(chi.get("kd", ""))
	# l'ultimo pezzetto della barra è per l'arrivo: la prima volta che si disegnano gli abitanti ci vuole ancora un momento
	gioco.avanzamento.connect(func(quanto: float, testo: String) -> void: velo.avanza(quanto * 0.92, testo))
	add_child(gioco)
	if not await gioco.pronto:
		gioco = null                   # si toglie da sé
		_torna_alla_soglia()
		return
	var costruito := Time.get_ticks_msec()
	Cielo.subito = true                # chi arriva trova il cielo com'è, senza vederlo cambiare davanti agli occhi
	Rete.manda({"t": "play", "id": id})
	velo.avanza(0.94, "Un ultimo passo")
	if not await _finche(func() -> bool: return gioco.me != null, PAZIENZA, "Il server non ha fatto entrare %s. Riprova." % String(chi.get("name", ""))):
		_torna_alla_soglia()
		return
	_grandezza(true)
	# le prime entità arrivano subito dopo; in un posto deserto non ce ne sono, e non si aspetta a lungo
	await _finche(func() -> bool: return gioco.ents.size() > 1, 1.5)
	# quello che costa solo la prima volta si paga qui, dietro il velo: le specie che vivono in questa mappa e l'aura della classe (gioco.gd, `prepara_una`)
	gioco.prepara_aure()
	while _caduta == "" and gioco != null and gioco.prepara_una():
		velo.avanza(minf(0.999, velo.quanto + 0.001))
		await get_tree().process_frame
	await _fotogrammi(3, 8)
	if _caduta != "":
		_torna_alla_soglia()
		return
	stato = "mondo"
	Suoni.fondo("", 4.0)                  # il vento del caricamento cede il posto a quello del mondo
	_apri_velo()
	if _arg.has("tempi"):
		print("TEMPI ", gioco.tempi)
		print("TEMPI dal clic al mondo pronto %d ms, da lì all'apertura del velo %d ms; il fotogramma più lungo %d ms, col velo a %s" % [costruito - da, Time.get_ticks_msec() - costruito, _fermo, _fermo_a])
	if (_arg.has("comandi") or _arg.has("foto")) and not _arg.has("ingresso") and not _copione_partito:
		_copione_partito = true
		_prova_automatica()


## `enter`: il personaggio è nel mondo. Va accolto subito, perché nello stesso fotogramma arriva anche il resto (vita, vicini…).
func _su_entra(m: Dictionary) -> void:
	if stato != "andata" or gioco == null or not gioco.costruito:
		return
	var da := Time.get_ticks_usec()
	gioco.entra(m)
	gioco.tempi["entra"] = snappedf((Time.get_ticks_usec() - da) / 1000.0, 0.1)
	if Rete.copia_diversa and gioco.hud != null:
		gioco.hud.riga_chat(COPIA_DIVERSA, Color(1.0, 0.72, 0.35))
	velo.avanza(0.97)
	# chi era in una Prova o nell'Arena riparte da un'altra parte («Terre di Confine» qui vale per ogni posto senza un nome:
	# allora resta quello, più preciso, dell'elenco dei personaggi)
	var zona := gioco.nome_zona()
	if not zona in ["", "Terre di Confine"]:
		velo.dove(zona)


# ------------------------------------------------------------------ dal mondo alla soglia
## Dal menu del gioco: si torna alla scelta senza rifare l'accesso. Il personaggio esce subito dal mondo (`scelta`: il server
## lo salva e risponde con `chars`), il resto si smonta dietro il velo.
func cambia_personaggio() -> void:
	if stato != "mondo":
		return
	_caduta = ""
	_torno = true
	_elenco = false
	Rete.manda({"t": "scelta"})
	_torna_alla_soglia()


func _torna_alla_soglia() -> void:
	stato = "ritorno"
	if gioco != null:
		gioco.process_mode = Node.PROCESS_MODE_DISABLED        # senza server il mondo è fermo: si ferma anche qui
		Engine.time_scale = 1.0                                # (il fermo-immagine di un colpo può essere a metà)
	if velo == null:
		_stendi_velo("")
		velo.mostra(false, false)
		await velo.chiuso
	_grandezza(false)
	velo.daccapo("La soglia dei Regni")
	velo.avanza(0.0, "Il sentiero si richiude alle spalle")
	if gioco != null:
		gioco.queue_free()
		gioco = null
	Rete.togli_gestori()
	_ascolta()
	await _togli_soglia()
	if not _arg.has("auto") or _arg.has("soglia") or _torno:
		await _metti_soglia()
	if _dentro:
		await _finche(func() -> bool: return _elenco, PAZIENZA, _che_cosa_dire())
	var avviso := _caduta
	stato = "soglia"
	_caduta = ""
	if _dentro and avviso == "":
		_mostra_scelta()
	else:
		accesso.porta()
		accesso.avviso(avviso)
	await _fotogrammi(3, 8)
	if soglia != null:
		Suoni.musica("tema_soglia", 0.1)
	if velo != null:
		_apri_velo()


# ------------------------------------------------------------------ prove automatiche (immagini senza intervento)
func _attendi(sec: float) -> void:
	await get_tree().create_timer(sec, true, false, true).timeout


func _riprendi(nome: String, quanti: int) -> void:
	for k in range(quanti):
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s_%04d.jpg" % [String(_arg.get("foto", ".")), nome, k], 0.92)


## scheda nome [secondi]: quanto va svelto il gioco su un computer vero, con una scheda video. Avviare con --disable-vsync, sennò si misura lo
## schermo: fotogrammi al secondo, l'uno per cento peggiore, millisecondi della scheda e del processore che le prepara il lavoro.
func _misura_scheda(nome: String, secondi: float) -> void:
	var vista := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vista, true)
	for _k in range(10):
		await get_tree().process_frame
	var tempi := PackedFloat32Array()
	var scheda := 0.0
	var prepara := 0.0
	var fine := Time.get_ticks_usec() + int(secondi * 1e6)
	var da := Time.get_ticks_usec()
	while Time.get_ticks_usec() < fine:
		await get_tree().process_frame
		var ora := Time.get_ticks_usec()
		tempi.append((ora - da) / 1000.0)
		da = ora
		scheda += RenderingServer.viewport_get_measured_render_time_gpu(vista)
		prepara += RenderingServer.viewport_get_measured_render_time_cpu(vista)
	RenderingServer.viewport_set_measure_render_time(vista, false)
	var n := tempi.size()
	var somma := 0.0
	for t in tempi:
		somma += t
	tempi.sort()
	print("SCHEDA %s: %.0f fotogrammi al secondo, 1%% peggiore %.1f ms, il più lento %.1f ms, scheda %.2f ms, preparazione %.2f ms, %d disegni, %.2f milioni di triangoli, %s qualità %d" % [nome,
			n * 1000.0 / somma, tempi[int(n * 0.99)], tempi[n - 1], scheda / n, prepara / n,
			int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1e6, get_window().size, Impostazioni.qualita])


## clic testo: un clic vero, col puntatore e col dito che resta giù qualche fotogramma, sul primo pulsante visibile che comincia così.
## A differenza di «clicca», che fa scattare il pulsante da sé, passa da dove passa il mouse: si accorge di chi copre o annulla il clic.
func _clic_vero(testo: String) -> void:
	for b: BaseButton in get_tree().root.find_children("*", "BaseButton", true, false):
		if not b.is_visible_in_tree() or b.disabled or not String(b.get("text")).begins_with(testo):
			continue
		var scattato := [false]
		b.pressed.connect(func() -> void: scattato[0] = true, CONNECT_ONE_SHOT)
		var dove := get_window().get_final_transform() * b.get_global_rect().get_center()
		var mm := InputEventMouseMotion.new()
		mm.position = dove
		mm.global_position = dove
		Input.parse_input_event(mm)
		await _fotogrammi(2)
		var sopra := get_viewport().gui_get_hovered_control()
		for giu in [true, false]:
			var mb := InputEventMouseButton.new()
			mb.button_index = MOUSE_BUTTON_LEFT
			mb.pressed = giu
			mb.position = dove
			mb.global_position = dove
			Input.parse_input_event(mb)
			await _fotogrammi(4)
		if scattato[0]:
			print("clic «%s»: scattato" % testo)
		else:
			printerr("copione: il clic su «%s» non è scattato; sotto il puntatore c'era %s" % [testo, sopra])
		return
	printerr("copione: nessun pulsante «%s»" % testo)


## puntatore [che]: passa col puntatore su ogni pulsante che si vede e dice quali sono coperti da qualcos'altro: chi gioca li vede e non riesce a premerli.
func _puntatore(che: String) -> void:
	var quanti := 0
	var coperti := 0
	var schermo := get_viewport().get_visible_rect()
	for b: BaseButton in get_tree().root.find_children("*", "BaseButton", true, false):
		if not is_instance_valid(b) or not b.is_visible_in_tree() or b.disabled or b.mouse_filter == Control.MOUSE_FILTER_IGNORE or b.modulate.a < 0.05:
			continue
		var c := b.get_global_rect().get_center()
		var si_vede := schermo.has_point(c)
		var su := b.get_parent()
		while su != null and si_vede:                          # in un elenco che scorre può essere più in su o più in giù di quello che si vede
			if su is Control and su.clip_contents and not su.get_global_rect().has_point(c):
				si_vede = false
			su = su.get_parent()
		if not si_vede:
			continue
		quanti += 1
		var mm := InputEventMouseMotion.new()
		mm.position = get_window().get_final_transform() * c
		mm.global_position = mm.position
		Input.parse_input_event(mm)
		await _fotogrammi(2)
		var sopra := get_viewport().gui_get_hovered_control()
		if is_instance_valid(b) and sopra != b and not (sopra != null and b.is_ancestor_of(sopra)):
			coperti += 1
			printerr("copione: puntatore %s: «%s» (%s) è coperto da %s" % [che, b.get("text") if b.get("text") else b.tooltip_text, b.get_path(), sopra.get_path() if sopra != null else "niente"])
	print("puntatore %s: %d pulsanti, %d coperti" % [che, quanti, coperti])


func _foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	var cartella := String(_arg.get("foto", "user://"))
	get_viewport().get_texture().get_image().save_png(cartella.path_join(nome + ".png"))
	print("foto: ", nome)


func _senza_veli() -> void:
	while velo != null or get_children().any(func(n: Node) -> bool: return n is Velo):
		await get_tree().process_frame


## Copione dalla prima schermata (--ingresso): i passi di copione_soglia.gd (aspetta, scrivi, premi, scheda, foto…), quelli di
## `_passo_del_giro` qui sotto e:
##   mondo          aspetta di essere nel mondo, col velo aperto   ·   gioco voce   una voce del copione di gioco («gioco /level 30»)
const CopioneSoglia := preload("res://script/copione_soglia.gd")
func _ingresso() -> void:
	for riga in String(_arg.ingresso).split(";"):
		var p := riga.strip_edges().split(" ", false, 1)
		if p.is_empty():
			continue
		var resto := p[1] if p.size() > 1 else ""
		if p[0] == "mondo":
			await _passo_del_giro("finche", "mondo")
		elif p[0] == "gioco":
			await _voce_del_copione(resto)
		elif not await _passo_del_giro(p[0], resto):
			if not await CopioneSoglia.passo(self, soglia, accesso, String(_arg.get("foto", ".")), p[0], resto):
				printerr("copione: passo sconosciuto «%s»" % riga)
			if p[0] == "aspetta":
				await _senza_veli()
	print("prova finita")
	get_tree().quit()


## Il giro fra soglia e mondo, per tutti e due i copioni:
##   accedi utente password · registra utente password · crea nome classe regno m|f · entra nome      come dai pulsanti
##   cambia_personaggio · indietro                  dal menu del gioco · dalla scelta alla porta («Cambia account»)
##   cade                                           il collegamento si spezza (come se il server si spegnesse)
##   clicca testo                                   preme il pulsante che si vede e comincia così («clicca Cambia personaggio»)
##   finche soglia|andata|mondo|ritorno [0-1]       aspetta di essere lì; per l'andata, con la barra almeno a quel punto
##   segna testo                                    lo scrive nel registro (gli script esterni aspettano quella riga)
##   avviso                                         scrive nel registro dove si è e gli avvisi che si leggono sulla schermata
##   conta testo                                    nodi, oggetti, gestori, sole e aria di adesso: tornando alla soglia devono
##                                                  essere ogni volta gli stessi
func _passo_del_giro(cosa: String, resto: String) -> bool:
	var p := resto.split(" ", false)
	match cosa:
		"accedi", "registra": _accedi(Impostazioni.server, p[0], p[1], cosa == "registra")
		"crea": _chiedi({"t": "create", "name": p[0], "cls": p[1], "kd": p[2], "sex": p[3], "asp": Aspetto.di_classe(p[1], p[3] == "f")})
		"entra":
			for c in personaggi:
				if String(c.name) == resto:
					_vai_nel_mondo(int(c.id))
			if stato != "andata":
				printerr("copione: «entra %s» non ha avuto effetto (si è in «%s»)" % [resto, stato])
		"cambia_personaggio": cambia_personaggio()
		"indietro": _torna_alla_porta()
		"cade":
			Rete.chiudi()
			_disconnesso()
		"clicca":
			for b: BaseButton in get_tree().root.find_children("*", "BaseButton", true, false):
				if b.is_visible_in_tree() and not b.disabled and String(b.get("text")).begins_with(resto):
					b.pressed.emit()
					return true
			printerr("copione: nessun pulsante «%s»" % resto)
		"finche":
			var quanto := float(p[1]) if p.size() > 1 else 0.0
			var fine := Time.get_ticks_msec() + 900000
			while stato != p[0] or (velo != null and velo.quanto < quanto):
				if Time.get_ticks_msec() > fine:
					printerr("copione: non si è mai arrivati a «%s» (si è in «%s»)" % [resto, stato])
					return true
				await get_tree().process_frame
			if p[0] in ["soglia", "mondo"]:
				await _senza_veli()
		"segna": print("segna: ", resto)
		"avviso":
			var scritte := accesso.find_children("*", "Label", true, false).filter(func(l: Label) -> bool: return l.is_visible_in_tree() and l.text.length() > 18)
			print("AVVISO %s/%s: %s" % [stato, accesso.schermata, " | ".join(scritte.map(func(l: Label) -> String: return l.text))])
		"conta":
			var gestori := 0
			for l: Array in Rete._gestori.values():
				gestori += l.size()
			var sole: DirectionalLight3D = $Sole
			var aria: Environment = $Ambiente.environment
			print("CONTA %s: %d nodi, %d orfani, %d oggetti, %d risorse, %d gestori, %d posatoi, %.0f MB video, tempo %.2f, sole %.2f %s, aria %.2f nebbia %.4f, figli %s" % [resto,
					int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
					int(Performance.get_monitor(Performance.OBJECT_COUNT)), int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)), gestori,
					Scenografia.posatoi.size(), Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, Engine.time_scale,
					sole.light_energy, sole.rotation_degrees.round(), aria.ambient_light_energy, aria.fog_density,
					", ".join(get_children().map(func(n: Node) -> String: return n.get_script().get_global_name() if n.get_script() != null else n.get_class()))])
		"censo": _censo(resto)
		_: return false
	return true


## Copione `combatti secondi`: gioca da sé, come farebbe chi ha preso la mano: colpi base, il finale quando è preparato, i lampi, le mosse appena sono pronte, il nemico più vicino. Per i filmati.
## Nelle incursioni chi combatte da sé esce dai segni a terra, e sta fermo quando Tegata si volta: così nei filmati gioca come una persona. Vero = adesso pensa a salvarsi.
func _si_salva() -> bool:
	var inc: Incursione = gioco.incursione
	if inc == null:
		return false
	if inc is IncursioneTegata and (inc as IncursioneTegata).sta_guardando(300.0):
		gioco.intento = {}
		return true
	var x: float = gioco.me.x - inc.position.x
	var z: float = gioco.me.z - inc.position.z
	if inc.pericolo(x, z) <= 0.0:
		return false
	var r: Array = gioco.cripta.pianta.stanze[0].r
	var meglio := INF
	var dove := Vector2(x, z)
	for i in range(-10, 11):
		for j in range(-10, 11):
			var p := Vector2(x + i * 1.6, z + j * 1.6)
			if p.x < float(r[0]) + 1.0 or p.x > float(r[2]) - 1.0 or p.y < float(r[1]) + 1.0 or p.y > float(r[3]) - 1.0:
				continue
			var voto := inc.pericolo(p.x, p.y) * 40.0 + p.distance_to(Vector2(x, z)) - p.y * 0.12
			if voto < meglio:
				meglio = voto
				dove = p
	gioco.intento = {"tipo": "muovi", "x": inc.position.x + dove.x, "z": inc.position.z + dove.y}
	return true


func _combatti(secondi: float, fermo := false) -> void:
	var fino: float = gioco.ora() + secondi * 1000.0
	var T := {}                                    # posto nella barra → tecnica (shared/data.js, `posto`)
	for sid: String in Dati.SKILLS:
		var q: Dictionary = Dati.SKILLS[sid]
		if String(q.get("cls", "")) == gioco.classe and q.has("posto") and not q.get("mount", false) and Dati.della_via(q, gioco.io.get("via")) and gioco.livello_tecnica(sid) > 0:
			T[String(q.posto)] = sid
	var via := String(gioco.io.get("via", "")) if gioco.io.get("via") != null else ""
	var pronta := func(sid: String) -> bool:
		if sid == "" or float(gioco.ricariche.get(sid, {}).get("fine", 0.0)) > gioco.ora() or (String(gioco.lancio.get("sid", "")) == sid and float(Segreti.tecnica(sid).get("cd", 0.0)) > 0.0):
			return false
		var costa := float(Dati.SKILLS[sid].get("cost", 0))
		return (costa * float(gioco.io.get("rmax", 0)) / 100.0 if String(gioco.io.get("rt", "")) == "mana" else costa) <= float(gioco.io.get("res", 0)) + 0.5
	while gioco != null and gioco.ora() < fino:
		await get_tree().process_frame
		if gioco.me != null and not gioco.me.morto and _si_salva():          # prima la pelle
			continue
		if gioco.me == null or gioco.me.morto or not gioco.coda.is_empty() or gioco.gcd_fine - gioco.ora() > 40.0 or float(gioco.lancio.get("fine", 0.0)) - Rete.giro - gioco.ora() > 40.0 or not gioco._chiesta.is_empty():
			continue
		if not gioco.ostile(gioco.bersaglio) or gioco.bersaglio.morto:
			gioco.bersaglio = gioco.ostile_vicino()
		var b: Entita = gioco.bersaglio
		if b == null:
			continue
		if fermo and Vector2(b.x - gioco.me.x, b.z - gioco.me.z).length() - b.raggio > maxf(9.0, float(gioco.io.get("range", 2.6))):
			gioco.bersaglio = null                     # troppo lontano: ci pensa quando arriva
			continue
		var vicini := 0
		for e: Entita in gioco.ents.values():
			if e.tipo == "m" and not e.morto and gioco.ostile(e) and Vector2(e.x - b.x, e.z - b.z).length() < 5.0:
				vicini += 1
		var sua := String(Anime.impugnata(gioco).get("tec", ""))          # la tecnica che l'arma leggendaria cambia, appena è pronta
		var fin := String(T.get("finale", ""))
		var quanto: int = gioco.mano.preparato(b)
		if sua != "" and not sua in [fin, T.get("colpo", ""), T.get("area", "")] and pronta.call(sua):
			gioco.usa_tecnica(sua)
			await get_tree().create_timer(0.3).timeout
		elif via == "ossario" and T.has("mossa") and quanto < 4 and int(gioco.io.get("pts", 0)) >= 2 and pronta.call("evoca_servi"):
			gioco.usa_tecnica("evoca_servi")
		elif fin != "" and pronta.call(fin) and (gioco.mano.accende(fin) or (quanto >= (3 if vicini >= 3 else 5) and via != "trapasso") or (via == "trapasso" and gioco.me.hp < gioco.me.mhp * 0.6)):
			gioco.usa_tecnica(fin)
		else:
			gioco.usa_tecnica(String(T.get("area" if vicini >= 3 and pronta.call(String(T.get("area", ""))) else "colpo", "")))
		await get_tree().create_timer(0.08).timeout          # la risposta del server: sennò la stessa tecnica parte due volte


## Copione: chi fa i disegni. Per famiglia (la classe con uno script più vicina e il nome della parte): quanti oggetti, quante superfici disegnate, quante di quelle
## fanno ombra entro la distanza delle ombre, quanti triangoli a pieno dettaglio. Conta quello che è nel cono della telecamera e dentro la sua distanza di vista
## (per l'ombra, anche quello che sta alle spalle): una stima per difetto, ma i rapporti fra le famiglie sono quelli veri.
func _censo(nome: String) -> void:
	var cam := get_viewport().get_camera_3d()
	var occhio := cam.global_position
	var piani := cam.get_frustum()
	var ombre_fino: float = ($Sole as DirectionalLight3D).directional_shadow_max_distance
	var conti := {}
	var per_tipo := {}            # quanto pesa una figura di ogni specie: quante ce ne sono, pezzi in vista, pezzi che fanno ombra
	for n: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
		if not n.is_visible_in_tree():
			continue
		var scatola := n.global_transform * n.get_aabb()
		var lontano := maxf(0.0, occhio.distance_to(scatola.get_center()))
		var fuori := lontano - scatola.size.length() * 0.5
		if n.visibility_range_end > 0.0 and lontano > n.visibility_range_end + n.visibility_range_end_margin:
			continue
		var dentro := true
		for pi: Plane in piani:
			if pi.is_point_over(scatola.get_center()) and pi.distance_to(scatola.get_center()) > scatola.size.length() * 0.5:
				dentro = false
				break
		var ombra := n.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and fuori < ombre_fino
		if not dentro and not ombra:
			continue
		var pezzi := 1
		var tri := 0
		var forma: Mesh = null
		if n is MeshInstance3D:
			forma = (n as MeshInstance3D).mesh
		elif n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh != null:
			forma = (n as MultiMeshInstance3D).multimesh.mesh
		if forma == null and (n is MeshInstance3D or n is MultiMeshInstance3D):
			continue                                            # nodi rimasti vuoti dopo la fusione
		if forma != null:
			pezzi = forma.get_surface_count()
			for q in range(pezzi):
				if forma is ArrayMesh:
					var ind := (forma as ArrayMesh).surface_get_array_index_len(q)
					tri += (ind if ind > 0 else (forma as ArrayMesh).surface_get_array_len(q)) / 3
			if n is MultiMeshInstance3D:
				tri *= maxi((n as MultiMeshInstance3D).multimesh.visible_instance_count, 0) if (n as MultiMeshInstance3D).multimesh.visible_instance_count >= 0 else (n as MultiMeshInstance3D).multimesh.instance_count
		var chi := ""
		var su: Node = n
		while su != null and su != self and chi.is_empty():
			if su.get_script() != null:
				chi = String(su.get_script().get_global_name())
				if chi.is_empty():
					chi = String(su.get_script().resource_path).get_file()
			su = su.get_parent()
		var parte := String(n.name).rstrip("0123456789@").get_slice("@", 1) if String(n.name).begins_with("@") else String(n.name).rstrip("0123456789")
		if parte == "MeshInstance3D" or parte == "MultiMeshInstance3D":      # senza nome: chi lo tiene, la forma, il materiale
			var genitori := ""
			var sopra := n.get_parent()
			for q in range(3):
				if sopra == null or sopra == self:
					break
				genitori = String(sopra.name).rstrip("0123456789@").trim_prefix("@") + "/" + genitori
				sopra = sopra.get_parent()
			var m: Material = n.material_override
			if m == null and forma != null and forma.get_surface_count() > 0:
				m = forma.surface_get_material(0)
			parte = "%s%s %s" % [genitori, forma.get_class() if forma != null else "?", (m as ShaderMaterial).shader.resource_path.get_file() if m is ShaderMaterial and (m as ShaderMaterial).shader != null else ("standard" if m != null else "-")]
		var chiave := "%s / %s%s" % [chi, parte, " (molti)" if n is MultiMeshInstance3D else ""]
		var c: Array = conti.get_or_add(chiave, [0, 0, 0, 0])
		c[0] += 1
		c[1] += pezzi if dentro else 0
		c[2] += pezzi if ombra else 0
		c[3] += tri if dentro else 0
		var figura := n as Node
		while figura != null and figura != self and not figura is Entita:
			figura = figura.get_parent()
		if figura is Entita:
			var e := figura as Entita
			var t: Dictionary = per_tipo.get_or_add("%s %s" % [e.tipo, e.info.get("ty", e.info.get("role", e.nome))], {"chi": {}, "sup": 0, "ombra": 0, "pezzi": {}})
			t.chi[e.id] = true
			t.sup += pezzi if dentro else 0
			t.ombra += pezzi if ombra else 0
			if t.chi.size() == 1:
				t.pezzi[parte] = int(t.pezzi.get(parte, 0)) + pezzi
	var righe := conti.keys()
	righe.sort_custom(func(a, b) -> bool: return conti[a][1] + conti[a][2] > conti[b][1] + conti[b][2])
	var somma := [0, 0, 0, 0]
	for k in righe:
		for q in range(4):
			somma[q] += conti[k][q]
	print("CENSO %s: %d oggetti, %d superfici in vista, %d fanno ombra, %d triangoli" % ([nome] + somma))
	for k in righe.slice(0, 44):
		print("CENSO %s   %5d ogg %5d sup %5d ombra %8d tri   %s" % [nome, conti[k][0], conti[k][1], conti[k][2], conti[k][3], k])
	for k in per_tipo:
		var t: Dictionary = per_tipo[k]
		print("CENSO %s   SPECIE %s: %d, in vista %d, ombra %d; una: %s" % [nome, k, t.chi.size(), t.sup, t.ombra, t.pezzi])


## Copione di gioco (--comandi): voci separate da «;». Una voce che inizia con «/» è un comando di chat; le altre:
## dici testo (come scritto in chat) · attendi N · reale N · aspetta_oggetto id · finche_vuoto raggio · finche_oggetti N raggio · foto nome · tecnica id · suprema · bersaglio · visuale yaw pitch distanza · attacca · guarda · butta id...
## e i passi del giro fra soglia e mondo (`_passo_del_giro`); tornati alla soglia, anche quelli di copione_soglia.gd (aspetta…).
var _copione_partito := false
func _prova_automatica() -> void:
	_copione_partito = true
	await _attendi(1.5)
	for voce in String(_arg.get("comandi", "attendi 2;foto prova")).split(";"):
		if not voce.strip_edges().is_empty():
			await _voce_del_copione(voce.strip_edges())
	print("prova finita")
	get_tree().quit()


## I fotogrammi in cui il processore ha lavorato di più nei prossimi secondi, e quando: per quello che pesa solo la prima volta (un modello che si apre, una forma che si costruisce).
func _misura_scatto(nome: String, secondi: float) -> void:
	var cpu := func() -> float:
		var f := FileAccess.open("/proc/self/schedstat", FileAccess.READ)
		return float(f.get_line().get_slice(" ", 0)) / 1e6 if f != null else Time.get_ticks_usec() / 1000.0
	var da := Time.get_ticks_msec()
	var prima: float = cpu.call()
	var tutti: Array = []
	while Time.get_ticks_msec() - da < secondi * 1000.0:
		await get_tree().process_frame
		var ora: float = cpu.call()
		tutti.append([ora - prima, Time.get_ticks_msec() - da])
		prima = ora
	tutti.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	print("SCATTO %s: %s" % [nome, ", ".join(tutti.slice(0, 5).map(func(v: Array) -> String: return "%.0f ms a %d" % v))])


## `rete nome [secondi]`: come si gioca con quella linea (tools/banco/passamano.mjs ne imita una vera). Colpi dati e presi, danni, abbattuti, che cosa il server ha rifiutato, e
## quante volte ha rimesso indietro chi giocava: `pos` è anche l'arrivo di uno scatto, «indietro» è quando riporta dove si era già passati negli ultimi due secondi.
func _misura_rete(nome: String, secondi: float) -> void:
	var c := {"pos": 0, "indietro": 0, "metri": 0.0, "dati": 0, "danni": 0.0, "presi": 0, "subiti": 0.0, "caduti": 0, "rifiutate": 0, "err": {}}
	var orme: Array = []                               # dove si è stati: [millesimi, punto]
	var conta := func(m: Dictionary) -> void:
		if gioco == null or gioco.me == null:
			return
		match String(m.get("t", "")):
			"pos":
				var qui := Vector2(float(m.x), float(m.z))
				var io := Vector2(gioco.me.x, gioco.me.z)
				c.pos += 1
				if qui.distance_to(io) > 0.25 and orme.any(func(q: Array) -> bool: return Time.get_ticks_msec() - int(q[0]) > 60 and (q[1] as Vector2).distance_to(qui) < 0.3):
					c.indietro += 1
					c.metri += qui.distance_to(io)
			"err": c.err[String(m.get("m", ""))] = int(c.err.get(String(m.get("m", "")), 0)) + 1
			"skfail": c.rifiutate += 1
			"fx":
				if String(m.get("k", "")) == "hit" and m.has("v"):
					if m.get("s") != null and not m.s is Array and int(m.s) == gioco.mio_id:
						c.dati += 1
						c.danni += float(m.v)
					elif m.get("d") != null and not m.d is Array and int(m.d) == gioco.mio_id:
						c.presi += 1
						c.subiti += float(m.v)
			"gain": c.caduti += 1
	Rete.messaggio.connect(conta)
	var da := Time.get_ticks_msec()
	while Time.get_ticks_msec() - da < secondi * 1000.0:
		await get_tree().process_frame
		if gioco != null and gioco.me != null:
			orme.append([Time.get_ticks_msec(), Vector2(gioco.me.x, gioco.me.z)])
			while Time.get_ticks_msec() - int(orme[0][0]) > 2000:
				orme.pop_front()
	Rete.messaggio.disconnect(conta)
	print("RETE %s: danni al secondo %.0f (%d colpi), subiti %.0f (%d), premi %d, rifiutate %d, riportato indietro %d volte (%.1f m) su %d arrivi; errori %s" % [nome, c.danni / secondi, c.dati, c.subiti / secondi, c.presi, c.caduti,
			c.rifiutate, c.indietro, c.metri, c.pos, c.err])


## `pipeline nome`: quante ne ha compilate la scheda dall'ultima volta che lo si è chiesto. Sono le soste che la prima volta di un effetto fa su un computer vero, e il
## processore da solo non le mostra: quelle nate con una forma o una superficie nuova, e quelle che al momento di disegnare mancavano ancora (le peggiori).
var _pipe := [0, 0, 0]
func _conta_pipeline(nome: String) -> void:
	var ora := [Performance.PIPELINE_COMPILATIONS_MESH, Performance.PIPELINE_COMPILATIONS_SURFACE, Performance.PIPELINE_COMPILATIONS_DRAW].map(func(q: int) -> int: return int(Performance.get_monitor(q)))
	print("PIPELINE %s: forme %d, superfici %d, mancanti al disegno %d" % [nome, ora[0] - _pipe[0], ora[1] - _pipe[1], ora[2] - _pipe[2]])
	_pipe = ora


const ANCHE_FUORI := ["attendi", "reale", "stat", "foto", "ripresa", "premi", "mouse"]      # voci che valgono anche senza un mondo
var _ronda: Array = []          # [centro, raggio]: si sta camminando in tondo (voce `ronda`)
func _in_tondo() -> void:
	while not _ronda.is_empty() and gioco != null and gioco.me != null:
		var v: Vector2 = Vector2(gioco.me.x, gioco.me.z) - _ronda[0]
		var a := atan2(v.x, v.y) + 0.5
		gioco.intento = {"tipo": "muovi", "x": _ronda[0].x + sin(a) * float(_ronda[1]), "z": _ronda[0].y + cos(a) * float(_ronda[1])}
		await get_tree().process_frame

## Fermare il giro del disegno non basta: da Godot 4.4 un fotogramma con qualcosa da liberare si disegna lo stesso, e col mondo intero dentro (un secondo e mezzo senza scheda video). Quindi si spegne anche il mondo.
func _buio(si: bool) -> void:
	RenderingServer.render_loop_enabled = not si
	RenderingServer.viewport_set_disable_3d(get_viewport().get_viewport_rid(), si)


func _gira(yaw: float, pitch: float, distanza: float, sec: float) -> void:
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(gioco, "yaw", yaw, sec)
	t.tween_property(gioco, "pitch", pitch, sec)
	t.tween_property(gioco, "distanza", distanza, sec)


func _voce_del_copione(v: String) -> void:
	var p := v.split(" ")
	if Incontri.traccia:
		print("%.1f  %s   [%.0f s veri]" % [Gesti.ora() / 1000.0, v, Time.get_ticks_msec() / 1000.0])
	if await _passo_del_giro(p[0], v.substr(p[0].length()).strip_edges()):
		return
	if stato != "mondo" and not p[0] in ANCHE_FUORI:
		if not await CopioneSoglia.passo(self, soglia, accesso, String(_arg.get("foto", ".")), p[0], v.substr(p[0].length()).strip_edges()):
			printerr("copione: «%s» saltata, non si è nel mondo" % v)
		return
	if v.begins_with("/"):
		Rete.manda({"t": "chat", "m": v})
		for i in range(int(_arg.get("attesa_comandi", "3"))):
			await get_tree().process_frame
		return
	match p[0]:
		"dici":
			# come scritto in chat da chi gioca e mandato con Invio: passa da dove passano le sue righe (hud.gd), comandi come /segnala compresi
			gioco.hud._manda_chat(v.substr(5))
			await _attendi(0.3)
		"attendi": await _attendi(float(p[1]))
		"relitto":
			# relitto elmo|tavola|campana distanza altezza [gira]: la visuale davanti a quello che resta dei tre (relitti.gd)
			var rel: Relitti = gioco.apparizioni._relitti if gioco.apparizioni != null else null
			if rel != null and rel._punti.has(p[1]):
				var qui_r: Vector3 = rel._punti[p[1]]
				var verso_r := (Vector3(Dati.gioco.villaggi[rel.kid].x, 0, Dati.gioco.villaggi[rel.kid].z) - Vector3(qui_r.x, 0, qui_r.z)).normalized().rotated(Vector3.UP, float(p[4]) if p.size() > 4 else 0.0)
				gioco.occhio_libero = [qui_r + verso_r * float(p[2]) + Vector3(0, float(p[3]), 0), qui_r + Vector3(0, float(p[3]) * 0.75, 0)]
				print("RELITTO %s %s" % [p[1], qui_r])
		"tieni_parola":          # tieni_parola 0: alla domanda di Tegata, il dito resta giù sulla prima parola (0 No, 1 Sì) finché non vale
			var fin: Finale = (gioco.incursione as IncursioneTegata).finale if gioco.incursione is IncursioneTegata else null
			if fin != null:
				fin._premuta = int(p[1])
		"stat":
			# misura del peso: dodici fotogrammi. Il tempo è la media; disegni e triangoli sono quelli dell'ultimo, e in fondo la punta: un'esplosione dura meno di così
			var t0 := Time.get_ticks_usec()
			var punta := [0, 0]
			for _k in range(12):
				await get_tree().process_frame
				punta[0] = maxi(punta[0], int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
				punta[1] = maxi(punta[1], int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
			var ms := (Time.get_ticks_usec() - t0) / 12000.0
			print("STAT %s: %.0f ms/fotogramma, %d disegni, %d triangoli, %d oggetti, %d nodi, punta %d disegni e %d triangoli" % [p[1] if p.size() > 1 else "",
					ms, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
					int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
					int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)),
					int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), punta[0], punta[1]])
		"scheda": await _misura_scheda(p[1] if p.size() > 1 else "", float(p[2]) if p.size() > 2 else 4.0)
		"tempi":
			# quanto lavora il filo principale a ogni fotogramma, senza contare le attese: così il numero vale anche col container pieno di altri programmi.
			# Da leggere nel gioco senza disegno; per sapere quali funzioni pesano c'è MISURA=1 (tools/banco/ingresso.sh)
			var cpu := func() -> float:
				var f := FileAccess.open("/proc/self/schedstat", FileAccess.READ)          # (solo Linux: altrove il tempo dell'orologio)
				return float(f.get_line().get_slice(" ", 0)) / 1e6 if f != null else Time.get_ticks_usec() / 1000.0
			var freno := Engine.max_fps
			Engine.max_fps = 60                                                # chi è lontano si aggiorna tot volte al secondo: conta quanti fotogrammi si fanno
			for _k in range(10):
				await get_tree().process_frame
			var prima: float = cpu.call()
			for _k in range(240):
				await get_tree().process_frame
			print("TEMPI %s: %.2f ms di processore a fotogramma, %d entità" % [p[1] if p.size() > 1 else "", (float(cpu.call()) - prima) / 240.0, gioco.ents.size()])
			Engine.max_fps = freno
		"rete": _misura_rete(p[1], float(p[2]) if p.size() > 2 else 20.0)          # rete nome [secondi]: che cosa è passato sul filo mentre si giocava; non aspetta
		"pipeline": _conta_pipeline(p[1] if p.size() > 1 else "")
		"scatto": _misura_scatto(p[1], float(p[2]) if p.size() > 2 else 3.0)          # scatto nome [secondi]: non aspetta, la voce dopo (una tecnica) parte subito
		"foto": await _foto(p[1])
		"musica":
			# musica: scrive che cosa suona · musica ora: finisce il silenzio (sennò fra un brano e l'altro passano minuti)
			if p.size() > 1:
				gioco.regia._attesa = 0.0
			print("MUSICA «%s» momento «%s» luogo «%s» boss %d silenzio %.0f s" % [Suoni.che_musica(), Suoni.che_momento(), gioco.regia.luogo, gioco.regia.boss, gioco.regia._attesa])
		"ripresa":
			# ripresa nome fotogrammi: un'immagine per fotogramma (nome_0000.jpg…) nella cartella delle foto, da montare con
			# ffmpeg; intanto il gioco va avanti. Con --fixed-fps 30 ogni immagine è un trentesimo di secondo di gioco.
			if Engine.get_write_movie_path() != "":          # FILM=1 in gioco.sh: si sta già girando tutto, col suono; qui si segna il pezzo
				print("RIPRESA %s %d %s" % [p[1], Engine.get_process_frames(), p[2]])
			else:
				_riprendi(p[1], int(p[2]))
		"vicino":
			# vicino x z: aspetta (fino a 15 minuti veri) che il personaggio sia entro 4 m dal punto (dopo un /tp, col server lento)
			var lim4 := Time.get_ticks_msec() + 900000
			while Time.get_ticks_msec() < lim4 and Vector2(gioco.me.x - float(p[1]), gioco.me.z - float(p[2])).length() > 4.0:
				await get_tree().process_frame
		"suoni": Suoni.racconta = p.size() < 2 or p[1] != "0"        # nel registro, uno per uno, i suoni di colpi e tecniche
		"nastro":      # nastro nome … nastro: quello che si sente fra i due, in nome.wav nella cartella delle foto (vale anche con CIECO=1)
			Suoni.registra(String(_arg.get("foto", ".")).path_join(p[1] + ".wav") if p.size() > 1 else "")
		"tecnica": gioco.usa_tecnica(p[1])
		"combatti": await _combatti(float(p[1]) if p.size() > 1 else 6.0, "fermo" in p)          # combatti [secondi] [fermo]: combatte da sé; `fermo` aspetta chi arriva invece di corrergli incontro
		"combatti_via": _combatti(float(p[1]) if p.size() > 1 else 6.0, "fermo" in p)                    # … senza fermare il copione: intanto si fotografa o si riprende
		"premi", "mouse":
			# premi codice [maiusc] [ctrl] [alt]  ·  mouse indice [maiusc]…: un comando vero, come dalla tastiera o dal mouse
			var evento: InputEventWithModifiers
			if p[0] == "premi":
				var ek := InputEventKey.new()
				ek.physical_keycode = int(p[1]) as Key
				ek.keycode = int(p[1]) as Key
				evento = ek
			else:
				var em := InputEventMouseButton.new()
				em.button_index = int(p[1]) as MouseButton
				em.position = Vector2(8, 8)
				evento = em
			evento.shift_pressed = "maiusc" in p
			evento.ctrl_pressed = "ctrl" in p
			evento.alt_pressed = "alt" in p
			evento.set("pressed", true)
			Input.parse_input_event(evento)
			await get_tree().process_frame
			await get_tree().process_frame
			var su := evento.duplicate()
			su.set("pressed", false)
			Input.parse_input_event(su)
			await get_tree().process_frame
		"tieni":
			# tieni codice[,codice…] secondi: tasti veri tenuti giù insieme (87 = W, 49 = 1), per provare i colpi che si ripetono e quelli dati correndo
			var giu: Array = Array(p[1].split(","))
			for su_giu in [true, false]:
				for c in giu:
					var tk := InputEventKey.new()
					tk.physical_keycode = int(c) as Key
					tk.pressed = su_giu
					Input.parse_input_event(tk)
				if su_giu:
					await get_tree().create_timer(float(p[2])).timeout
		"clic": await _clic_vero(" ".join(p.slice(1)))
		"topo":                  # topo x y: il puntatore in quel punto (in pixel della finestra), per le descrizioni che compaiono da sole
			for k in 2:
				var tm := InputEventMouseMotion.new()
				tm.position = Vector2(float(p[1]) + k, float(p[2]))
				tm.global_position = tm.position
				Input.parse_input_event(tm)
				await _fotogrammi(2)
		"puntatore": await _puntatore(" ".join(p.slice(1)))
		"primi":                 # che cosa dice adesso la striscia dei primi passi, e quali sono fatti
			var pp: PrimiPassi = gioco.hud.passi
			print("PRIMI %s: %s%s, fatti %s" % [p[1] if p.size() > 1 else "", String(PrimiPassi.PASSI[pp._ora].id) if pp._ora >= 0 else "-", " (si legge)" if pp.visible else "",
				PrimiPassi.PASSI.filter(func(q: Dictionary) -> bool: return pp._ha_fatto(String(q.id))).map(func(q: Dictionary) -> String: return String(q.id))])
		"mappa": gioco.mappa.apri_chiudi()
		"diario": gioco.missioni.apri_chiudi()
		"imprese": gioco.altolivello.apri_imprese()
		"esci_prova": Rete.manda({"t": "tleave"})
		"spendi":
			# spendi vit|str|dex|int N: spende N punti statistica (per le prove con personaggi alzati con /level)
			for _k in range(int(p[2])):
				Rete.manda({"t": "stat", "s": p[1]})
		"casata": gioco.casata.copione(p)            # casata.gd
		"mercato": gioco.mercato.copione(p)          # mercato.gd
		"mestieri": gioco.raccolta.copione(p)        # raccolta.gd
		"sociale": await gioco.sociale.copione(p)   # scambio, deposito, amici, tasti (sociale.gd)
		"missione":
			# missione accetta|consegna id: risponde al dialogo delle missioni aperto («*» = la prima voce del dialogo)
			var mid := p[2]
			var chiave := "consegne" if p[1] == "consegna" else "offerte"
			var scade := Time.get_ticks_msec() + 300000
			while Time.get_ticks_msec() < scade and (gioco.missioni._ultimo_dialogo.get(chiave, []) as Array).is_empty():
				await get_tree().process_frame
			if mid == "*":
				var voci: Array = gioco.missioni._ultimo_dialogo.get("consegne" if p[1] == "consegna" else "offerte", [])
				mid = String(voci[0].id) if not voci.is_empty() else ""
			gioco.missioni.colloquio.rispondi(mid, p[1] == "consegna")
			gioco.missioni._ultimo_dialogo = {}
		"finestra": gioco.hud.finestre.apri_chiudi(p[1])
		"guardaroba":                                # guardaroba 0-4 (la scheda) | prova z s ombra4 | prova au - corvi | dimmi (che cosa si porta, si prova, si è salvato)
			var gua: FinestraGuardaroba = gioco.hud.finestre.guardaroba
			match p[1]:
				"prova": gua.scegli(p[2], p[3] if p[2] in ["z", "a", "t"] else "", p[4])
				"dimmi": print("guardaroba: porta ", gua.ap, " · prova ", gua.prova, " · salvati ", gua.compl, " · trovate ", gua.ho.size())
				_: gua.vai_a(int(p[1]))
		"registro":              # registro [pagina]: la finestra della firma, dalla Viandante più vicina
			if p.size() > 1 and gioco.registro.visible:
				gioco.registro._pagina = p[1]
				gioco.registro._riempi()
				return
			for e: Entita in gioco.ents.values():
				if e.tipo == "n" and String(e.info.get("role", "")) == "guida" and Vector2(e.x - gioco.me.x, e.z - gioco.me.z).length() < 9.0:
					Rete.manda({"t": "inc", "a": "apri", "npc": e.id})
					break
		"png":
			# il PNG di quel ruolo più vicino
			var vicino: Entita = null
			for e: Entita in gioco.ents.values():
				if e.tipo == "n" and String(e.info.get("role", "")) == p[1]:
					if vicino == null or Vector2(e.x - gioco.me.x, e.z - gioco.me.z).length() < Vector2(vicino.x - gioco.me.x, vicino.z - gioco.me.z).length():
						vicino = e
			if vicino != null:
				Rete.manda({"t": "npc", "id": vicino.id})
		"vai_png":
			# vai_png ruolo: teletrasporto GM accanto al PNG di quel ruolo più vicino (poi `png ruolo`, `prova key`, `prova open id`)
			# dopo un viaggio i PNG arrivano un po' alla volta: si aspetta che ci sia (fino a tre minuti veri)
			var meta_png: Entita = null
			var lim6 := Time.get_ticks_msec() + 180000
			while meta_png == null and Time.get_ticks_msec() < lim6:
				for e: Entita in gioco.ents.values():
					if e.tipo == "n" and String(e.info.get("role", "")) == p[1]:
						if meta_png == null or Vector2(e.x - gioco.me.x, e.z - gioco.me.z).length() < Vector2(meta_png.x - gioco.me.x, meta_png.z - gioco.me.z).length():
							meta_png = e
				if meta_png == null:
					await get_tree().process_frame
			if meta_png != null:
				Rete.manda({"t": "chat", "m": "/tp %.1f %.1f" % [meta_png.x + 1.4, meta_png.z + 1.4]})
		"sella": Rete.manda({"t": "mount"})
		"viaggio":
			# viaggio selva|distesa|arena|torna: con la Guida dei Sentieri o l'Araldo più vicino
			for e: Entita in gioco.ents.values():
				if e.tipo == "n" and String(e.info.get("role", "")) in ["guida", "araldo"] and Vector2(e.x - gioco.me.x, e.z - gioco.me.z).length() < 8.0:
					Rete.manda({"t": "viaggio", "npc": e.id, "a": "torna" if p[1] == "torna" else "vai", "m": p[1]})
					break
		"interrompi":
			# aspetta che il bersaglio inizi un lancio (fino a 20 s), fotografa la barra e poi usa l'interruzione
			var scade := Time.get_ticks_msec() + 20000
			while Time.get_ticks_msec() < scade and not (gioco.bersaglio != null and gioco.lanci_nemici.has(gioco.bersaglio.id)):
				await get_tree().process_frame
			await _foto(p[2] + "_lancio")
			gioco.usa_tecnica(p[1])
		"accetta":
			# aspetta (fino a 5 minuti veri) che arrivi l'invito, poi lo accetta come il pulsante del riquadro
			var fino := Time.get_ticks_msec() + 300000
			while not gioco.hud.riq_invito.visible and Time.get_ticks_msec() < fino:
				await get_tree().process_frame
			Rete.manda({"t": "preply", "ok": true})
			gioco.hud.riq_invito.visible = false
		"scegli":
			gioco.hud.finestre.scelta = int(p[1])
			gioco.hud.finestre.aggiorna()
		"potenzia": gioco.hud.finestre._potenzia(false)
		"travasa":
			# travasa: alla fucina aperta, l'anima della seconda arma leggendaria della borsa nella prima, coi pulsanti veri; nel registro com'erano e come sono
			var fuc: Fucina = gioco.hud.finestre.fabbro
			var due: Array = range(gioco.inv.get("inv", []).size()).filter(func(i: int) -> bool: return not Anime.di(gioco.inv.inv[i]).is_empty())
			if due.size() < 2 or not fuc.visible:
				printerr("travasa: servono la fucina aperta e due armi leggendarie nella borsa")
				return
			gioco.hud.finestre.scelta = due[0]
			fuc._altra_i = due[1]
			gioco.hud.finestre.aggiorna()
			print("TRAVASO prima: %s | %s | %s" % [Oggetti.nome(gioco.inv.inv[due[0]]), Oggetti.nome(gioco.inv.inv[due[1]]), fuc._detta.text])
			for _volta in range(2):          # il pulsante chiede conferma
				await _attendi(0.3)
				fuc._travasa.pressed.emit()
			await _attendi(1.0)
			print("TRAVASO dopo: %s | %s | %s" % [Oggetti.nome(gioco.inv.inv[due[0]]), gioco.inv.inv[due[1]], fuc._esito.text])
		"usa":
			# fra più copie dello stesso oggetto si usa quella più potenziata
			var lista: Array = gioco.inv.get("inv", [])
			var scelta := -1
			for j in range(lista.size()):
				if lista[j] is Dictionary and String(lista[j].id) == p[1]:
					if scelta < 0 or int(lista[j].get("up", 0)) > int(lista[scelta].get("up", 0)):
						scelta = j
			if scelta >= 0:
				Rete.manda({"t": "use", "i": scelta})
		"chiudi": gioco.hud.finestre.chiudi_tutto()
		"raccogli": gioco._raccogli()
		"ricompense": gioco._su_dg_reward({"got": ["Essenza Celeste x3", "Gemma Perfetta di Rubino", "Pietra dell'Affinamento x2", "Tomo della Tecnica", "9.000 tael"]})
		"reale":
			# reale N: aspetta N secondi veri (il server, sotto carico, risponde con molto ritardo rispetto ai fotogrammi)
			var fine := Time.get_ticks_msec() + int(float(p[1]) * 1000.0)
			while Time.get_ticks_msec() < fine:
				await get_tree().process_frame
		"finche_vuoto":
			# finche_vuoto raggio: aspetta (fino a 3 minuti veri) che non resti nessun oggetto a terra entro il raggio (raccolti)
			var lim3 := Time.get_ticks_msec() + 180000
			while Time.get_ticks_msec() < lim3:
				var restano := 0
				for e: Entita in gioco.ents.values():
					if e != null and e.tipo == "d" and Vector2(e.x - gioco.me.x, e.z - gioco.me.z).length() <= float(p[1]):
						restano += 1
				if restano == 0:
					break
				await get_tree().process_frame
		"aspetta_oggetto":
			# aspetta_oggetto id: aspetta (fino a 3 minuti veri) che l'oggetto sia nell'inventario
			var lim2 := Time.get_ticks_msec() + 180000
			while Time.get_ticks_msec() < lim2:
				var trovato := false
				for q in gioco.inv.get("inv", []):
					if q is Dictionary and String(q.id) == p[1]:
						trovato = true
				if trovato:
					break
				await get_tree().process_frame
		"finche_oggetti":
			# finche_oggetti N raggio: aspetta (fino a 3 minuti veri) che N oggetti a terra siano visibili entro il raggio dal personaggio
			var lim := Time.get_ticks_msec() + 180000
			while Time.get_ticks_msec() < lim:
				var quanti := 0
				for e: Entita in gioco.ents.values():
					if e != null and e.tipo == "d" and Vector2(e.x - gioco.me.x, e.z - gioco.me.z).length() <= float(p[2]):
						quanti += 1
				if quanti >= int(p[1]):
					break
				await get_tree().process_frame
		"butta":
			# butta id [id ...]: getta a terra una copia (la più potenziata) di ciascun oggetto, per provare gli oggetti caduti.
			# Aspetta (fino a 3 minuti) che l'oggetto compaia nell'inventario.
			for k in range(1, p.size()):
				var sc := -1
				var limite := Time.get_ticks_msec() + 180000
				while sc < 0 and Time.get_ticks_msec() < limite:
					var lis: Array = gioco.inv.get("inv", [])
					for j in range(lis.size()):
						if lis[j] is Dictionary and String(lis[j].id) == p[k]:
							if sc < 0 or int(lis[j].get("up", 0)) > int(lis[sc].get("up", 0)):
								sc = j
					if sc < 0:
						await get_tree().process_frame
				if sc >= 0:
					Rete.manda({"t": "drop", "i": sc})
		"togli":
			# togli body|head|feet|weapon: rimette nel primo posto libero dell'inventario quel pezzo dell'equipaggiamento
			var libero: int = (gioco.inv.get("inv", []) as Array).find(null)
			if libero >= 0:
				Rete.manda({"t": "mv", "a": {"k": "e", "i": p[1]}, "b": {"k": "i", "i": libero}})
		"prova":
			for e: Entita in gioco.ents.values():
				if e.tipo == "n" and String(e.info.get("role", "")) == "custode":
					Rete.manda({"t": "trial", "npc": e.id, "a": p[1], "p": p[2] if p.size() > 2 else "cripta"})
					break
		"stile":   # stile 0|1|2: sempre giorno, sempre notte, giorno e notte (come la scelta delle Impostazioni, senza salvare)
			Impostazioni.stile = int(p[1])
			gioco.cambia_stile()
		"vedi":    # con --cieco=1: da qui in poi si disegna
			_buio(false)
		"buio":    # da qui a `vedi` non si disegna: fra una ripresa e l'altra si prepara la scena in un attimo
			_buio(true)
		"antico":  # il tasto F8: la Cripta com'è oggi, antica, come nel 1997
			gioco.cambia_antico()
		"prova_tp":
			# prova_tp x z: dentro una Prova, teletrasporto GM in coordinate della pianta (shared/prove.js)
			if gioco.cripta != null:
				Rete.manda({"t": "chat", "m": "/tp %.1f %.1f" % [gioco.cripta.origine.x + float(p[1]), gioco.cripta.origine.y + float(p[2])]})
		"prova_occhio":
			# prova_occhio x su z tx tsu tz: visuale libera in coordinate della pianta (come `occhio`, dentro una Prova)
			if gioco.cripta != null and p.size() >= 7:
				var o2: Vector2 = gioco.cripta.origine
				gioco.occhio_libero = [Vector3(o2.x + float(p[1]), float(p[2]), o2.y + float(p[3])), Vector3(o2.x + float(p[4]), float(p[5]), o2.y + float(p[6]))]
			else:
				gioco.occhio_libero = []
		"finche_prova":   # aspetta (fino a 5 minuti veri) di essere dentro una Prova
			var fino_p := Time.get_ticks_msec() + 300000
			while gioco.cripta == null and Time.get_ticks_msec() < fino_p:
				await get_tree().process_frame
		"impara": Rete.manda({"t": "skup", "s": p[1]})
		"cammina":
			_ronda = []
			gioco.intento = {"tipo": "muovi", "x": float(p[1]), "z": float(p[2])}
		"ronda":        # ronda x z raggio: cammina in tondo attorno a quel punto senza fermarsi, finché non arriva un altro `cammina`
			_ronda = [Vector2(float(p[1]), float(p[2])), float(p[3])]
			_in_tondo()
		"quando":       # quando segue [secondi]: aspetta che un incontro mandi quel messaggio (al massimo tanti secondi): quello che dipende dal caso non si riprende a tempo
			var gia := int(Incontri.arrivati.get(p[1], 0))
			var entro := Gesti.ora() + int(float(p[2]) * 1000.0 if p.size() > 2 else 15000.0)
			while int(Incontri.arrivati.get(p[1], 0)) == gia and Gesti.ora() < entro:
				await get_tree().process_frame
		"metti":        # metti Nodo proprietà valore (metti Sole shadow_enabled false): per provare al volo quanto pesa una cosa
			for n in get_tree().root.find_children(p[1], "", true, false):
				n.set_indexed(p[2], str_to_var(p[3]))
				print("  messo: ", n.get_path(), " ", p[2], " ", n.get_indexed(p[2]))
		"nitido": get_viewport().scaling_3d_scale = float(p[1])          # nitido 0.75: il mondo disegnato più piccolo e ingrandito, l'interfaccia no. Senza scheda video un filmato all'aperto costa quasi la metà
		"piante":       # piante 90: quel che sta più lontano di così non si disegna. Per filmare in fretta senza scheda video, dove la foschia lo nasconde comunque
			for n: GeometryInstance3D in gioco.find_children("*", "GeometryInstance3D", true, false):
				if n.visibility_range_end > float(p[1]):
					n.visibility_range_end = float(p[1])
		"verso":        # verso giusto | sbagliato [metri]: cammina da quello che in un incontro si dovrebbe scegliere, o da un altro (incontri.gd, `mira`)
			var q: Vector3 = gioco.incontri.mira(p[1] == "giusto")
			if q != Vector3.INF:
				var fin := (q - Vector3(gioco.me.x, q.y, gioco.me.z)).limit_length(maxf(0.0, Vector2(q.x - gioco.me.x, q.z - gioco.me.z).length() - (float(p[2]) if p.size() > 2 else 0.0)))          # coi metri ci si ferma prima: per fotografarlo bisogna non starci sopra
				_ronda = []
				gioco.intento = {"tipo": "muovi", "x": gioco.me.x + fin.x, "z": gioco.me.z + fin.z}
		"sta":          # sta x z: come `cammina`, ma contando dal centro della sala di un'incursione
			if gioco.incursione != null:
				gioco.intento = {"tipo": "muovi", "x": gioco.incursione.position.x + float(p[1]), "z": gioco.incursione.position.z + float(p[2])}
		"suprema": gioco.usa_suprema()
		"bersaglio":
			gioco.bersaglio = gioco.ostile_vicino()
			if gioco.bersaglio != null:
				gioco.me.guarda(gioco.bersaglio)
		"finche_gruppo":   # finche_gruppo N: aspetta (fino a 5 minuti veri) un gruppo di almeno N membri
			var fino_g := Time.get_ticks_msec() + 300000
			while gioco.gruppo.get("members", []).size() < int(p[1]) and Time.get_ticks_msec() < fino_g:
				await get_tree().process_frame
		"finche_vita":   # finche_vita < 50 | > 60: aspetta (fino a 5 minuti veri) che la propria vita in % passi la soglia
			var fino_v := Time.get_ticks_msec() + 300000
			while Time.get_ticks_msec() < fino_v:
				var pv := float(gioco.io.get("hp", 0)) / maxf(1.0, float(gioco.io.get("mhp", 1))) * 100.0
				if (p[1] == "<" and pv < float(p[2])) or (p[1] == ">" and pv > float(p[2])):
					break
				await get_tree().process_frame
		"finche_avviso":   # finche_avviso TIPO [FRAZIONE] [FOTOGRAMMI]: aspetta un avviso a terra (0 pericolo, 1 riparo, 2 pozza) a cui sia passata almeno quella parte del tempo
			for _f in range(int(p[3]) if p.size() > 3 else 900):
				var c_e := false
				for a: AvvisoTerra in AvvisoTerra.vivi:
					if is_instance_valid(a) and a.tipo == int(p[1]) and a.quanto() >= (float(p[2]) if p.size() > 2 else 0.0):
						c_e = true
				if c_e:
					break
				await get_tree().process_frame
		"finche_cura":   # aspetta (fino a 5 minuti veri) un balzo della propria vita di oltre il 15% (una cura, non la rigenerazione)
			var fino_c := Time.get_ticks_msec() + 300000
			var prima := float(gioco.io.get("hp", 0))
			while Time.get_ticks_msec() < fino_c:
				var ora_v := float(gioco.io.get("hp", 0))
				if ora_v - prima > 0.15 * float(gioco.io.get("mhp", 1)):
					break
				prima = ora_v
				await get_tree().process_frame
		"seleziona":   # seleziona nome: un'entità (compagno, PNG...) per nome
			for e: Entita in gioco.ents.values():
				if e.nome == p[1]:
					gioco.bersaglio = e
		"attacca":
			if gioco.bersaglio != null:
				gioco.intento = {"tipo": "attacco", "id": gioco.bersaglio.id}
		"visuale":
			gioco.yaw = float(p[1])
			gioco.pitch = float(p[2])
			gioco.distanza = float(p[3])
		"sparisci":      # chi gioca e i riquadri non si vedono più: per fotografare gli altri
			gioco.hud.visible = false
			gioco.me.visible = false
		"gira":          # gira yaw pitch distanza secondi: la visuale ci arriva piano, mentre il copione va avanti
			_gira(float(p[1]), float(p[2]), float(p[3]), float(p[4]))
		"inquadra":     # inquadra giusto|sbagliato pitch distanza secondi [lato]: si volta verso quello che in un incontro si dovrebbe scegliere, o verso un altro, tenendolo di fianco a chi gioca
			var q: Vector3 = gioco.incontri.mira(p[1] == "giusto")
			if q != Vector3.INF:
				_gira(gioco.yaw + wrapf(atan2(gioco.me.x - q.x, gioco.me.z - q.z) + (float(p[5]) if p.size() > 5 else 0.3) - gioco.yaw, -PI, PI), float(p[2]), float(p[3]), float(p[4]))
		"primopiano":    # primopiano yaw distanza altezza mira: la visuale libera davanti a quello che in un incontro si dovrebbe scegliere, dovunque sia capitato (`occhio` senza numeri la toglie)
			var q: Vector3 = gioco.incontri.mira(true)
			if q != Vector3.INF:
				gioco.occhio_libero = [q + Vector3(sin(float(p[1])) * float(p[2]), float(p[3]), cos(float(p[1])) * float(p[2])), q + Vector3(0, float(p[4]), 0)]
		"appare":        # appare omote|nanashi|kotoba|tutti [battuta]: la scena, senza passare dal server
			gioco.apparizioni._su_appare({"chi": p[1], "b": [[" ".join(p.slice(2)), 5.0, "kotoba" if p[1] == "tutti" else p[1]]] if p.size() > 2 else []})
		"interfaccia":   # interfaccia 0 | 1: la nasconde, per le foto del solo mondo (la passata finale sta sotto lo zero e resta)
			for c in gioco.find_children("*", "CanvasLayer", true, false):
				if (c as CanvasLayer).layer >= 0:
					(c as CanvasLayer).visible = p[1] != "0"
		"occhio":
			# occhio x su z tx tsu tz: visuale libera per le foto; le quote sono metri sopra il terreno in quel punto. Senza numeri: torna normale
			if p.size() >= 7:
				var da := Vector3(float(p[1]), 0, float(p[3]))
				var verso := Vector3(float(p[4]), 0, float(p[6]))
				da.y = Dati.altezza(da.x, da.z) + float(p[2])
				verso.y = Dati.altezza(verso.x, verso.z) + float(p[5])
				gioco.occhio_libero = [da, verso]
			else:
				gioco.occhio_libero = []
		"interfaccia":          # interfaccia 0 | 1: toglie o rimette tutto quello che sta sopra la scena (ritratti, manifesti)
			gioco.hud.radice.visible = p.size() > 1 and p[1] == "1"
			if gioco.incursione != null:
				gioco.incursione._strato.visible = p.size() > 1 and p[1] == "1"
		"dietro":        # dietro [di lato] [pitch distanza]: la visuale alle spalle di chi gioca
			gioco.yaw = gioco.me.r + PI + (float(p[1]) if p.size() > 1 else 0.0)
			if p.size() > 3:
				gioco.pitch = float(p[2])
				gioco.distanza = float(p[3])
