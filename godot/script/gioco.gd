class_name Gioco
extends Node3D
## La partita: riceve lo stato dal server, muove il proprio personaggio, gestisce visuale, bersagli e tecniche.
## Il server resta autoritativo: qui si mandano intenzioni (`move`, `atk`, `skill`) e si mostra quello che risponde.
##
## Nasce un pezzo per volta (il mondo dura un paio di secondi e intanto il velo deve muoversi):
##   gioco = Gioco.new(); gioco.avanzamento.connect(velo.avanza); add_child(gioco)
##   if await gioco.pronto: …        ora si può chiedere al server di entrare (`play`); falso = nel frattempo si è
##                                   chiamata `smetti()` e il nodo si toglie da sé
## Finché non è pronto il ramo è fermo (process_mode): nessuno dei suoi pezzi lavora con gli altri ancora mancanti.
## Uscendo rimette a posto ciò che non è suo: luce e ambiente della scena, tempo, uniformi, statiche (vedi _exit_tree).

signal avanzamento(quanto: float, testo: String)
signal pronto(riuscito: bool)

const MODELLI := ["base_uomo", "base_donna", "eroe_anim", "animali", "mostri", "destrieri", "creatura_mannaro"]      # si caricano uno per volta (Personaggio.prepara)

var costruito := false
var tempi := {}                    # quanto è durato ogni pezzo della costruzione (millisecondi di lavoro)
var _smesso := false
var _scena_prima := {}             # luce e ambiente come li ha trovati
var mondo: Mondo
var hud: Hud
var fx: Effetti
var cam: Camera3D
var segno_bersaglio: SegnoBersaglio
var _ondate: Array = []            # chi ha appena chiamato rinforzi: {quando, chi}: i nemici che compaiono lì attorno arrivano da lui

var mio_id := 0
var classe := "lama"
var regno := ""
var io: Dictionary = {}            # ultimo messaggio `me`
var inv: Dictionary = {}           # ultimo messaggio `inv`: { inv: [...], eq: {...} }
var ents: Dictionary = {}          # id → Entita
var me: Entita = null
var bersaglio: Entita = null
var gm := false                 # chi gioca è Game Master: ha il pannello «Prova tutto»
var pvp := false
var pvp_min := 1

var yaw := 0.0
var pitch := 0.42
var distanza := 13.0
var _trascina := false
var _dist_vista := 13.0

var autocorsa := false            # corsa automatica (tasto «autocorsa»): si va avanti da soli
var intento: Dictionary = {}       # { tipo: "muovi" | "attacco" | "tecnica", ... }
var prossimo_attacco := 0.0
const ANTICIPO := 80.0             # di quanti millesimi una tecnica in coda parte prima di essere pronta: il server la accetta fino a 150 prima, il resto è per la linea che balla
var ultimo_invio := 0.0
var arrivi := 0                    # l'ultimo spostamento deciso dal server di cui si è saputo: si ridice con ogni passo (server/world.js, eccoQui)
var _decidono: Array[float] = []   # quando si chiudono gli avvisi aperti: in quell'istante parte un passo, senza aspettare il prossimo
var _chiesta := {}                 # la tecnica mandata al server che non ha ancora risposto: {sid, prima, fino}
var inviata := Vector3.ZERO
var ricariche: Dictionary = {}     # id tecnica → { fine, durata } in millisecondi
var gcd_fine := 0.0
var gcd_durata := 1000.0
var lancio: Dictionary = {}
var stordito_fino := 0.0
var lento_fino := 0.0
var mano: Mano = null             # quello che dice se si gioca bene la propria Via: lampo, catene di scoppi, botte, lumi (mano.gd)
var _fermo_immagine := 0.0
var _fermo_su := ""                # la tecnica potente appena lanciata: il fotogramma si ferma quando arriva il suo colpo
var cripta: Cripta = null
var occhio_libero: Array = []      # [da, verso]: visuale libera per le foto (copione `occhio x y z tx ty tz`; `occhio` la toglie)
var cielo: Cielo                    # ora del giorno e tempo che fa (li manda il server), particelle del meteo
var tenebra: Tenebra                # l'aria del mondo: cielo, luce, nebbia e passata finale secondo ora, zona e tempo
var prova: Dictionary = {}         # ultimo stato della Prova del Sigillo (messaggio `dg`)
var gruppo: Dictionary = {}        # ultimo messaggio `party`
var raccolta: Raccolta             # i mestieri: i nodi nel mondo, la lucciola, lo stato (raccolta.gd)
var _stacco := {}                  # la visuale che si allontana da sola per un momento (`stacco`)
var incontri: Incontri             # le missioni in cui succede qualcosa (incontri.gd)
var campana: CampanaBorgo          # la campana del villaggio, per chi ha finito la storia (campana.gd)
var mercato: Mercato               # la finestra del Mercato delle Lanterne (mercato.gd)
var casata: Casata                 # la propria casata, e gli stendardi dei tre villaggi (casata.gd)
var cofani: Dictionary = {}        # ultimo messaggio `cofani`: i sigilli della settimana, e quelli dei cofani da aprire
var marchi_miei: Dictionary = {}       # id del nemico → { n, resto }: i Marchi che ho inciso io (Ombra)
var ultima_tecnica := ""               # ultima tecnica di rotazione usata (Flusso: ripeterla lo spezza)
var registro: RegistroTre            # la finestra dove si firma
var incursione: Incursione = null    # lo scontro con un Esattore, quando ci si è dentro (incursione.gd)
var detto_caduto := ""               # … e che cosa dice la schermata a chi è a terra
var falo_morte := ""                 # il fuoco a cui si può rinascere (dal messaggio `dead`; "" = nessuno)
var effetti_bersagli: Dictionary = {}   # id → { nome effetto: millisecondi di fine } (ferite, veleni, marchi, stordimenti)
var lanci_nemici: Dictionary = {}  # id → { nome, fine, durata }: lanci in corso di mostri e giocatori nemici (da interrompere)
var soffio_fino := 0.0             # fin quando il prossimo colpo parte lanciato (giganti.gd)
var saltati: Dictionary = {}       # id di un boss → fin quando lo si insegue da lontano
var scoppio: Dictionary = {}       # la tecnica che aspetta che la terra attorno al boss abbia finito di scoppiare: {sid, id, quando}
var voglia: Dictionary = {}        # la tecnica premuta correndo verso un nemico ancora un passo troppo lontano: {sid, id, fino}
var in_lotta := {}                 # id del nemico → quando ha dato o preso l'ultimo colpo con noi
var _spinta := 0.0                 # un colpo ci ha appena portati via
var _apre := 0.0
var _orma := Vector3.INF
var _orme := 0
var tenendo := false               # la tecnica la sta chiedendo il tasto tenuto premuto, non un clic
var _tenuto_i := -1
var _tenuto_da := 0.0
var _ripetuto := 0.0
var _vado := Vector2.ZERO          # da che parte si sta camminando coi tasti
var coda: Dictionary = {}          # tecnica premuta poco prima che fosse pronta: { sid, quando }
var attacco_auto_id := 0           # nemico su cui l'attacco automatico continua anche camminando (WASD)
var morto_da := 0.0
var _amb_fuori: Environment = null
var _amb_cripta: Environment = null
var _amb_prove: Dictionary = {}     # id della Prova → Environment
var _dg_inizio: Dictionary = {}     # il messaggio con cui il server ha aperto la Prova: serve a rifarne le stanze quando si cambia stile (F8)
var _dentro := false
var mappa: MappaGrande = null      # mappa grande delle zone (tasto M)
var viaggi: Viaggi = null           # finestra dei viaggi e classifica dell'arena (viaggi.gd)
var missioni: Missioni = null       # diario, elenco a lato e segni sopra i PNG (missioni.gd)
var regia: RegiaMusicale = null     # la musica dei luoghi e dei boss (regia_musicale.gd)
var lotta: SuoniLotta = null        # che cosa si sente quando si combatte (suoni_lotta.gd)
var creature: SuoniCreature = null  # le voci delle creature, i passi, gli oggetti (suoni_creature.gd)
var altolivello: AltoLivello = null # boss del mondo, imprese e titoli, onori dell'arena (altolivello.gd)
var contatore: Contatore = null     # contatore dei danni (contatore.gd)
var apparizioni: Apparizioni = null # i tre Esattori che compaiono nella storia (apparizioni.gd)
var sociale: Sociale = null         # scambio, deposito, amici, tasti (sociale.gd)
var terra: TerraLontana = null      # la mappa lontana in cui si trova il personaggio (terra_lontana.gd)
var _zona_amb := "-"                # ambiente in uso: "" mondo dei regni, "cripta" o id della mappa
var _amb_mappe: Dictionary = {}
var _sole_base: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_DISABLED
	_ricorda_scena()
	_costruisci()


## Chi se ne va mentre si costruisce: ci si ferma al primo respiro, si avvisa (`pronto` falso) e il nodo si toglie.
func smetti() -> void:
	_smesso = true
	if mondo != null:
		mondo.annulla = true
	if costruito:
		queue_free()


## I pezzi della partita dopo il mondo: [funzione, testo per chi aspetta, peso (millisecondi misurati)]. L'ordine conta:
## Tenebra cerca l'acqua del mondo, i pannelli vanno dentro l'interfaccia, i messaggi si ascoltano quando c'è tutto.
func _passi() -> Array:
	return [
		[_fai_interfaccia, "Si srotolano le mappe", 100.0],
		[_fai_aria, "Il cielo prende il suo colore", 10.0],
		[_fai_suoni, "Si alza il vento", 15.0],
		[_fai_pannelli, "Qualcuno appende gli incarichi del giorno", 90.0],
		[_fai_luci, "Le lucciole aspettano la sera", 40.0],
		[_ascolta, "", 5.0]]


const PESO_MONDO := 1700.0
const PESO_MODELLI := 450.0         # senza i due corpi, che di solito ha già caricato la soglia
const PESO_FOTOGRAMMA := 150.0       # uno dei primi fotogrammi: la scheda video prepara i colori di ciò che vede

func _costruisci() -> void:
	var passi := _passi()
	var totale := PESO_MONDO + PESO_MODELLI + PESO_FOTOGRAMMA * (1 + Mondo.NUOVI.size())
	for p in passi:
		totale += float(p[2])
	Personaggio.prepara(MODELLI)
	mondo = Mondo.new()
	add_child(mondo)
	mondo.avanzamento.connect(func(quanto: float, testo: String) -> void: avanzamento.emit(quanto * PESO_MONDO / totale, testo))
	var bene: bool = await mondo.costruisci()
	tempi = mondo.tempi
	var fatto := PESO_MONDO
	for p in passi:
		if not bene or _smesso:
			return _finisci(false)
		avanzamento.emit(fatto / totale, p[1])
		var da := Time.get_ticks_usec()
		(p[0] as Callable).call()
		tempi[(p[0] as Callable).get_method().trim_prefix("_")] = snappedf((Time.get_ticks_usec() - da) / 1000.0, 0.1)
		fatto += float(p[2])
		bene = await mondo.respira()
	var modelli := 0.0
	while not _smesso:
		avanzamento.emit((fatto + modelli) / totale, "Gli abitanti escono di casa")
		await get_tree().process_frame               # prima si ridisegna il velo, poi si carica il prossimo
		if Personaggio.arrivati():
			break
		modelli = minf(modelli + PESO_MODELLI / 4.0, PESO_MODELLI)
	fatto += PESO_MODELLI
	# i primi fotogrammi si disegnano qui, prima di entrare: ogni cosa nuova che appare ferma tutto il tempo di preparare i
	# suoi shader, e il personaggio non deve stare intanto nel mondo senza che chi gioca lo veda. Prima il cielo e l'aria da
	# soli, poi il mondo un gruppo per volta: il velo si ferma poco e spesso, invece di una volta sola e a lungo
	var gruppi := [[]]
	for g: Array in mondo.gruppi:
		gruppi.append(g.filter(func(n: Node) -> bool: return n is Node3D and n.visible))
		for n: Node3D in gruppi[-1]:
			n.hide()
	if not _smesso:
		_guarda_il_borgo()
	for g: Array in gruppi:
		if _smesso:
			return _finisci(false)
		avanzamento.emit(fatto / totale, "Il mondo si desta")
		for n: Node3D in g:
			n.show()
		await get_tree().process_frame
		fatto += PESO_FOTOGRAMMA
	_finisci(not _smesso)


func _finisci(bene: bool) -> void:
	if bene:
		costruito = true
		process_mode = Node.PROCESS_MODE_INHERIT
		avanzamento.emit(1.0, "")
	pronto.emit(bene)
	if not bene:
		if cam != null and cam.get_parent() == null:
			cam.free()                   # la visuale entra nella scena solo alla fine: qui è ancora di nessuno
		queue_free()


func _fai_interfaccia() -> void:
	fx = Effetti.new()
	add_child(fx)
	cam = Camera3D.new()             # entra nella scena solo alla fine (_guarda_il_borgo): finché non c'è una visuale il mondo non si disegna
	cam.far = 620.0
	cam.fov = 60.0
	hud = Hud.new()
	hud.gioco = self
	add_child(hud)
	mano = Mano.new()
	mano.gioco = self
	add_child(mano)


func _fai_aria() -> void:
	cielo = Cielo.new()
	cielo.gioco = self
	add_child(cielo)
	tenebra = Tenebra.new()
	tenebra.gioco = self
	add_child(tenebra)


func _fai_suoni() -> void:
	var voci_ambiente := AmbienteSonoro.new()      # vento, pioggia, grilli, gufo, lupo, campana (ambiente_sonoro.gd)
	voci_ambiente.gioco = self
	add_child(voci_ambiente)
	regia = RegiaMusicale.new()                    # quale musica, e quando (regia_musicale.gd)
	regia.gioco = self
	add_child(regia)
	lotta = SuoniLotta.new()
	lotta.gioco = self
	add_child(lotta)
	creature = SuoniCreature.new()
	creature.gioco = self
	add_child(creature)
	Suoni.prepara_lotta()


func _fai_pannelli() -> void:
	viaggi = Viaggi.new()
	viaggi.gioco = self
	hud.radice.add_child(viaggi)
	missioni = Missioni.new()
	missioni.gioco = self
	hud.radice.add_child(missioni)
	missioni.aggancia()
	altolivello = AltoLivello.new()
	altolivello.gioco = self
	hud.radice.add_child(altolivello)
	altolivello.aggancia()
	sociale = Sociale.new()
	sociale.gioco = self
	hud.radice.add_child(sociale)
	sociale.aggancia()
	casata = Casata.new()          # casata.gd
	casata.gioco = self
	add_child(casata)
	casata.aggancia()
	mercato = Mercato.new()        # mercato.gd
	hud.finestre.aggiungi(mercato)
	raccolta = Raccolta.new()      # raccolta.gd
	raccolta.gioco = self
	add_child(raccolta)
	raccolta.aggancia()
	campana = CampanaBorgo.new()   # campana.gd
	campana.gioco = self
	add_child(campana)
	campana.aggancia()
	incontri = Incontri.new()   # incontri.gd
	incontri.gioco = self
	add_child(incontri)
	incontri.aggancia()
	contatore = Contatore.new()
	contatore.gioco = self
	hud.radice.add_child(contatore)
	apparizioni = Apparizioni.new()
	apparizioni.gioco = self
	add_child(apparizioni)
	mappa = MappaGrande.new()
	hud.finestre.aggiungi(mappa)
	hud.radice.move_child(hud.finestre, -1)          # le finestre stanno sopra a tutti i riquadri, gli annunci sopra alle finestre
	hud.radice.move_child(hud.momenti, -1)


## Funghi, cristalli e banchi di nebbia (tenebra.gd li semina la prima volta che si mostra una zona) e le zampe che stringono il bersaglio.
func _fai_luci() -> void:
	_ambiente("")
	segno_bersaglio = SegnoBersaglio.new()
	add_child(segno_bersaglio)


func _ascolta() -> void:
	for t_msg in ["me", "r", "v", "specie", "skfail", "fx", "cd", "cast", "castend", "pos", "guarda", "aspetta", "dead", "sys", "chat", "notice", "err", "inv", "st", "gain", "kicked", "dg_start", "dg", "dg_end", "dg_reward", "party", "pinv", "dot", "inc", "segreto", "cofani"]:
		Rete.su(t_msg, Callable(self, "_su_" + t_msg))


## La visuale si accende davanti a una porta del borgo più vicino a chi sta per arrivare: lì c'è un po' di tutto.
var partenza := ""                   # il regno di chi entra (principale.gd)
func _guarda_il_borgo() -> void:
	add_child(cam)
	cam.make_current()
	var kid: String = partenza if Dati.KINGDOMS.has(partenza) else String(Dati.KINGDOMS.keys()[0])
	var da := Dati.nel_villaggio(kid, 0.0, 34.0)
	var a := Dati.nel_villaggio(kid, 0.0, 0.0)
	cam.position = Dati.suolo(da.x, da.y) + Vector3(0, 7.0, 0)
	cam.look_at(Dati.suolo(a.x, a.y) + Vector3(0, 2.0, 0))


# ------------------------------------------------------------------ ciò che non è della partita
func _ricorda_scena() -> void:
	var radice := get_tree().current_scene
	var we: WorldEnvironment = radice.get_node_or_null("Ambiente") if radice != null else null
	var sole: DirectionalLight3D = radice.get_node_or_null("Sole") if radice != null else null
	if we != null:
		_scena_prima["ambiente"] = we.environment
	if sole != null:
		_scena_prima["sole"] = {}
		for k in ["visible", "global_transform", "light_color", "light_energy", "shadow_opacity", "light_volumetric_fog_energy"]:
			_scena_prima.sole[k] = sole.get(k)


## Uscendo (cambio di personaggio, collegamento perduto) tutto torna com'era: la partita dopo deve partire da capo.
func _exit_tree() -> void:
	Engine.time_scale = 1.0
	Suoni.eco("")
	Personaggio.vento = Vector2.ZERO
	Scenografia.posatoi.clear()
	Scenografia.cupi.clear()
	RenderingServer.global_shader_parameter_set(&"notte", 0.0)
	RenderingServer.global_shader_parameter_set(&"bagnato", 0.0)
	Tenebra.buio = 0.0
	var radice := get_tree().current_scene
	var we: WorldEnvironment = radice.get_node_or_null("Ambiente") if radice != null else null
	var sole: DirectionalLight3D = radice.get_node_or_null("Sole") if radice != null else null
	if we != null and _scena_prima.has("ambiente"):
		we.environment = _scena_prima.ambiente
	if sole != null and _scena_prima.has("sole"):
		for k in _scena_prima.sole:
			sole.set(k, _scena_prima.sole[k])


## Primo messaggio dopo `play`: chi sono e dove.
func entra(m: Dictionary) -> void:
	mio_id = int(m.id)
	classe = String(m.cls)
	regno = String(m.kd)
	gm = int(m.get("gm", 0)) == 1
	pvp = int(m.get("pvp", 0)) == 1
	pvp_min = int(m.get("pvpMin", 1))
	var info := {"id": m.id, "k": "p", "n": m.name, "cls": m.cls, "kd": m.kd, "sx": m.get("sx", "m"), "asp": m.get("asp"), "x": m.x, "z": m.z, "r": 0.0, "hp": 1, "mhp": 1}
	me = Entita.da_info(info, true)
	add_child(me)
	var c: Dictionary = Dati.costanti.CENTER
	yaw = atan2(me.x - float(c.x), me.z - float(c.z))
	me.r = yaw + PI
	arrivi = int(m.get("n", 0))
	_su_specie({"l": m.get("sp", [])})
	hud.presenta()
	hud.passi.comincia(m)
	hud.riga_chat(Tasti.sostituisci("Benvenut" + ("a" if String(m.get("sx", "m")) == "f" else "o") + " nei Regni di Giada. {avanti}{sinistra}{indietro}{destra} per muoverti, tasto destro per girare la visuale, {bersaglio} per il bersaglio, {barra_1}-{barra_10} per le tecniche, {amici} per gli amici."), Hud.ORO)
	if gm:
		hud.riga_chat(Tasti.sostituisci("Sei Game Master: {prova_tutto} apre «Prova tutto», con ogni luogo, boss, Prova e regola a portata di clic."), Hud.ORO)


func ora() -> float:
	return AlPasso.ora if AlPasso.ora >= 0.0 else float(Time.get_ticks_msec())


func nome_zona() -> String:
	if me == null:
		return ""
	var lontana := Mappe.nome_zona(me.x, me.z)
	if lontana != "":
		return lontana
	if me.x > float(Dati.costanti.DUNGEON_X):
		if incursione != null:
			return String(incursione.dati.nome)
		return String(cripta.definizione.name) if cripta != null else String(Dati.gioco.DUNGEON.name)
	return MappaGrande.zona_mondo(me.x, me.z)


# ------------------------------------------------------------------ messaggi dal server
func _su_me(m: Dictionary) -> void:
	io = m
	Segreti.aggiorna(io, classe)          # le tecniche come le usa chi gioca
	if me != null and me.lvl != int(io.get("lvl", 1)):          # di sé il server manda lo stato, non l'aggiornamento degli altri
		me.lvl = int(io.get("lvl", 1))
		DragoFedele.cura(me)
	io["_t"] = ora()
	io["_su_t"] = io["_t"]
	io["_se_t"] = io["_t"]
	if me != null:
		me.hp = float(m.hp)
		me.mhp = float(m.mhp)
		me.lvl = int(m.lvl)
		var era := me.morto
		me.morto = int(m.get("dead", 0)) == 1
		if me.morto and not era:
			me.corpo.muori()
		elif era and not me.morto:
			me.corpo.rialza()
		var lv_destriero := 0
		if int(m.get("mounted", 0)) == 1 and m.get("horse") is Dictionary:
			lv_destriero = maxi(1, int(m.horse.lvl))
		me.in_sella(lv_destriero)
		hud.aggiorna_io(io, me.nome)


func _su_r(m: Dictionary) -> void:
	for k in ["hp", "res", "pts", "sl", "su", "sums", "se", "sems"]:
		if m.has(k):
			io[k] = m[k]
	if m.has("se"):
		io["_se_t"] = ora()
	if m.has("sums"):
		io["_su_t"] = ora()
	if me != null:
		me.hp = float(io.get("hp", 0))
		hud.aggiorna_io(io, me.nome)


func _su_inv(m: Dictionary) -> void:
	inv = m
	if hud != null:
		hud.barra.conta(inv.get("inv", []))      # pozioni e pergamene sulla barra: la borsa arriva anche da sola
	if me == null:
		return
	hud.finestre.aggiorna()
	var eq: Dictionary = m.get("eq", {})
	_nuova_arma(eq.get("weapon"))
	var aspetto := {}
	for coppia in [["w", "weapon"], ["b", "body"], ["h", "head"], ["f", "feet"]]:
		var pezzo = eq.get(coppia[1])
		aspetto[coppia[0]] = pezzo.id if pezzo is Dictionary else null
	for coppia in [["w", "weapon"], ["b", "body"], ["h", "head"]]:
		var pezzo = eq.get(coppia[1])
		aspetto[coppia[0] + "u"] = int(pezzo.get("up", 0)) if pezzo is Dictionary else 0
		aspetto[coppia[0] + "r"] = int(pezzo.get("r", 0)) if pezzo is Dictionary else 0
	me.cambia_aspetto(aspetto)


## Impugnata un'altra arma: i tasti si rivestono, e se è leggendaria si presenta (non appena si entra nel mondo).
var _arma_di_prima: Variant = null
func _nuova_arma(s) -> void:
	var questa := "%s/%s" % [s.get("id", ""), s.get("an", "")] if s is Dictionary else "-"
	if questa == _arma_di_prima:
		return
	var entrato := _arma_di_prima == null
	_arma_di_prima = questa
	hud.barra.imposta(barra(), io)
	if not entrato and not Anime.di(s).is_empty():
		_annuncia_arma(Anime.di(s))


func _su_v(m: Dictionary) -> void:
	var caduti: Array[Entita] = []
	for i in m.get("a", []):
		if _puo_aspettare(i):
			_culla[int(i.id)] = [i, null]
			continue
		var e := _nasce(i)
		if e.tipo == "d":
			caduti.append(e)
	for u in m.get("u", []):
		var id2 := int(u[0])
		var e2: Entita = ents.get(id2)
		if e2 != null:
			e2.aggiorna(u)
		elif _culla.has(id2):
			_culla[id2][1] = u               # l'ultimo dice tutto: si applica quando nasce
	for i in caduti.size():
		_butta(caduti[i], i)
	for id in m.get("r", []):
		_culla.erase(int(id))
		lanci_nemici.erase(int(id))
		in_lotta.erase(int(id))
		var e3: Entita = ents.get(int(id))
		if e3 != null:
			if bersaglio == e3:
				bersaglio = null
			if e3.oggetto != null:
				_porta_via(e3)
			e3.queue_free()
			ents.erase(int(id))


## Chi entra in vista nasce un poco per volta. Costruire una figura costa qualche millesimo, e correndo, o con uno scatto, ne arrivano anche dieci nello stesso
## messaggio (duecento in mezzo alle terre di confine): tutte insieme fermavano il gioco per un fotogramma lungo, proprio nel pieno dell'azione. Compaiono a cento
## metri, e qualche fotogramma di ritardo laggiù non lo vede nessuno; il più vicino nasce per primo. Subito nascono le cose a terra, chi cambia aspetto, chi è già
## vicino, e tutto quanto finché il velo è steso. Chi è in culla e serve a qualcosa (un colpo, un lancio che lo nomina) nasce in quel momento: `_ent`.
const NASCE_SUBITO := 16.0            # metri da chi gioca
const NASCITE := 4000.0               # quanto di un fotogramma si può spendere, in milionesimi di secondo
var velato := true                    # il velo è ancora steso (lo toglie principale.gd)
var _culla := {}                      # id → [che cosa ne ha detto il server, l'ultimo aggiornamento arrivato intanto]


func _puo_aspettare(i: Dictionary) -> bool:
	return not velato and me != null and String(i.get("k", "")) in ["m", "n", "p"] and not ents.has(int(i.id)) \
			and Vector2(float(i.x) - me.x, float(i.z) - me.z).length() > NASCE_SUBITO


func _nasce(i: Dictionary) -> Entita:
	var id := int(i.id)
	if ents.has(id):
		(ents[id] as Entita).queue_free()
	var e := Entita.da_info(i)
	ents[id] = e
	add_child(e)
	e.desta()
	if e.tipo == "n" and String(i.get("role", "")) == "custode":
		Cofani.accanto(e, self)          # i tre cofani stanno accanto a Yun (cofani.gd)
	if e.tipo == "m" and not e.morto and not _ondate.is_empty():
		_arriva(e)
	return e


func _dalla_culla(id: int) -> Entita:
	var i: Dictionary = _culla[id][0]
	var u: Variant = _culla[id][1]
	_culla.erase(id)
	if u == null:
		return _nasce(i)
	i.x = u[1]                           # intanto ha camminato, o è caduto: nasce com'è adesso
	i.z = u[2]
	i.r = u[3]
	i.hp = u[4]
	i["dead"] = u[7]
	var e := _nasce(i)
	e.aggiorna(u)
	return e


func _fai_nascere(dt: float) -> void:
	if not _specie.is_empty():           # appena arrivati in un'altra mappa: prima le specie che ci vivono, poi le figure costano poco
		prepara_una()
		return
	var da := Time.get_ticks_usec()
	var tetto := maxf(NASCITE, dt * 150000.0)      # a fotogrammi lenti se ne spende di più, sennò non finirebbero mai
	while not _culla.is_empty() and Time.get_ticks_usec() - da < tetto:
		var chi := 0
		var md := INF
		for id: int in _culla:
			var c: Array = _culla[id]
			var d := Vector2(float(c[0].x if c[1] == null else c[1][1]) - me.x, float(c[0].z if c[1] == null else c[1][2]) - me.z).length_squared()
			if d < md:
				md = d
				chi = id
		_dalla_culla(chi)


## La prima creatura di una specie costa da venti a centocinquanta millesimi (il suo modello, le sue texture, le ossa), le altre tre o quattro. Le specie della mappa
## le dice il server (`sp` entrando, `specie` cambiando mappa) e se ne prepara una per fotogramma: dietro il velo, o appena arrivati. Quello che si è caricato resta.
static var _pronte := {}              # specie già viste in questa partita
var _specie: Array = []               # quelle che mancano


func _su_specie(m: Dictionary) -> void:
	for ty in m.get("l", []):
		if Dati.MOBS.has(String(ty)) and not _pronte.has(String(ty)) and not String(ty) in _specie:
			_specie.append(String(ty))


## Ne prepara una. Vero finché ne restano.
func prepara_una() -> bool:
	while not _specie.is_empty():
		var ty := String(_specie.pop_front())
		if _pronte.has(ty):
			continue
		_pronte[ty] = true
		var d: Dictionary = Dati.MOBS[ty]
		Entita.da_info({"id": 0, "k": "m", "ty": ty, "n": "", "lvl": int(d.get("lvl", 1)), "x": 0.0, "z": 0.0, "r": 0.0, "hp": 1, "mhp": 1}).free()
		break
	return not _specie.is_empty()


## L'aura della classe: accesa la prima volta in mezzo a una lotta erano sessanta millesimi (corvi, spade, veli). Si costruisce una volta dietro il velo.
func prepara_aure() -> void:
	for sid in Dati.SKILLS:
		var sk: Dictionary = Dati.SKILLS[sid]
		if sk.get("aura", false) and String(sk.get("cls", "")) == classe:
			var a := Tecniche.aura(String(sk.get("buff", sid)), Guardaroba.di(me.info) if me != null else {})
			if a != null:
				a.free()


## Un oggetto appena comparso: balza fuori da chi è appena andato giù lì accanto, o dalle mani di chi l'ha posato, e si ferma al suo posto; se non c'è nessuno era già lì, con la lanterna aperta.
## Si guarda dopo aver letto tutto il messaggio: la notizia della morte arriva insieme al bottino, ma più in fondo.
func _butta(e: Entita, quale: int) -> void:
	var adesso := Gesti.ora()
	var da := Vector3.INF
	var fra := 0.0
	var md := 3.6
	for o: Entita in ents.values():
		var d := Vector2(e.x - o.x, e.z - o.z).length()
		if o.tipo == "m" and d < md and adesso - o.caduto < 1500:
			md = d
			da = o.petto()
			fra = maxf(0.0, (o.caduto - adesso) / 1000.0) + 0.24
	if da == Vector3.INF:
		md = 1.7
		for o: Entita in ents.values():
			var d := Vector2(e.x - o.x, e.z - o.z).length()
			if o.tipo == "p" and not o.morto and d < md:
				md = d
				da = o.petto()
	var suo := int(e.info.get("own", 0)) if e.info.get("own") != null else 0
	if suo != 0 and suo != mio_id and not (gruppo.get("members", []) as Array).any(func(q) -> bool: return int(q.get("id", 0)) == suo):
		e.oggetto.riservato(20.0)
	e.set_meta("prende", ora() + fra * 1000.0 + 850.0)      # prima si vede che cos'è, poi parte (_segue_bottino)
	if da == Vector3.INF:
		return
	var qui := e.global_position
	var rar := e.rarita
	var suono := e.oggetto.suono()
	e.oggetto.toccata = func() -> void:
		if me == null or Vector2(qui.x - me.x, qui.z - me.z).length() > 30.0:
			return
		fx.fumo(qui + Vector3(0, 0.18, 0), Color(0.55, 0.49, 0.40), 5, 0.24, 0.6, 0.5, 0.3)
		Suoni.qui(suono, qui, -15.0, randf_range(1.05, 1.3), 1)
		if rar >= 3:
			Suoni.qui("stelle", qui, -2.0 if rar >= 4 else -5.0, 0.9 if rar >= 4 else 1.1)
		elif rar == 2:
			Suoni.suona("bottino_grado1", -12.0, 1.1)
	e.oggetto.salta(da, fra + 0.08 * quale)


## Il bottino non ferma la corsa: le cose comuni (materiali, pozioni, gemme, pezzi senza lanterna) volano da sé a chi le ha guadagnate, appena gli passa vicino. Quello che ha la lanterna
## aspetta: quello è un momento, non una pulizia. Si sceglie nelle Impostazioni (0 a mano, 1 le cose comuni, 2 tutto). Ciò che uno posa apposta resta dov'è.
const CALAMITA := 7.5
var _calamita_poi := 0.0
func _segue_bottino(t: float) -> void:
	if t < _calamita_poi or Impostazioni.bottino == 0 or int(io.get("dead", 0)) == 1:
		return
	_calamita_poi = t + 150.0
	for e: Entita in ents.values():
		if e.tipo != "d" or e.oggetto == null or t < float(e.get_meta("prende", 0.0)):
			continue
		var it: Dictionary = Dati.ITEMS.get(String(e.info.get("it", "")), {})
		if Impostazioni.bottino == 1 and e.rarita > (2 if it.get("stack", false) else 0):
			continue
		var suo := int(e.info.get("own", 0)) if e.info.get("own") != null else 0
		if suo == 0 or (suo != mio_id and not (gruppo.get("members", []) as Array).any(func(q) -> bool: return int(q.get("id", 0)) == suo)):
			continue
		if Vector2(e.x - me.x, e.z - me.z).length() > CALAMITA:
			continue
		e.set_meta("prende", t + 3000.0)                     # se non arriva (borsa piena) si riprova più tardi
		Rete.manda({"t": "pick", "id": e.id, "da": 1})
		return                                               # una alla volta: si vedono arrivare in fila


## Un oggetto che non c'è più: chi gli sta addosso l'ha raccolto, e la cosa gli vola in mano; senza nessuno lì vicino è scaduto. Quelli lontani spariscono e basta.
func _porta_via(e: Entita) -> void:
	if me == null or Vector2(e.x - me.x, e.z - me.z).length() > 70.0:
		return
	var chi: Entita = null
	var md := CALAMITA + 0.8
	for o: Entita in ents.values():
		if o.tipo != "p" or o.morto:
			continue
		var d := Vector2(e.x - o.x, e.z - o.z).length() - (0.6 if o == me else 0.0)
		if d < md:
			md = d
			chi = o
	e.oggetto.preso(chi, fx)


## Un nemico comparso mentre qualcuno chiamava rinforzi: non spunta dal nulla. Da un obelisco balza fuori della pietra, attorno a un boss si tira su da terra (o esce dal fumo, se è uno spirito).
func _arriva(e: Entita) -> void:
	var adesso := ora()
	var da: Entita = null
	var meglio := 26.0
	for i in range(_ondate.size() - 1, -1, -1):
		var o: Dictionary = _ondate[i]
		if adesso - float(o.quando) > 1500.0 or not is_instance_valid(o.chi):
			_ondate.remove_at(i)
			continue
		var chi: Entita = o.chi
		var d := Vector2(e.x - chi.x, e.z - chi.z).length()
		if chi != e and d < meglio:
			meglio = d
			da = chi
	if da == null:
		return
	if Dati.MOBS.get(String(da.info.get("ty", "")), {}).get("stone", false):
		fx.balza_fuori(e, da)
	else:
		fx.sorge(e)


func _ent(id) -> Entita:
	if id == null or id is Array:              # (`legame` in `d` ha un elenco)
		return null
	if int(id) == mio_id:
		return me
	if _culla.has(int(id)):
		return _dalla_culla(int(id))
	return ents.get(int(id))


## Dove nascono i numeri di un colpo: sopra la testa, ma non oltre l'altezza degli occhi di chi gioca. Sopra un boss di sei metri
## finivano dietro il suo riquadro.
func _sopra(d: Entita) -> Vector3:
	var p := d.testa()
	p.y = minf(p.y, d.global_position.y + 2.7)
	return p


## La testa del maglio è arrivata a terra dopo un attacco normale (Personaggio.batte): sassi, polvere, il tonfo e un tremito, tanto più forti quanto più chi
## lo porta è grande e vicino. Il colpo grosso ha lo schianto suo (`slam`).
func _ferro_a_terra(s: Entita) -> void:
	if not is_instance_valid(s) or s.corpo == null or s.morto or me == null:
		return
	var lontano := s.global_position.distance_to(me.global_position)
	if lontano > 45.0:
		return
	var grande := s.corpo.scale.x
	lotta.tonfo(_sassi_del_ferro(s, 0.45), grande)
	fx.scuoti(0.13 * grande * clampf(1.6 - lontano / (4.0 + 3.0 * grande), 0.0, 1.0))


## Dove arriva il ferro saltano sassi e polvere: oggetti veri, mai cerchi disegnati. Rende il punto a terra.
func _sassi_del_ferro(s: Entita, quanto: float) -> Vector3:
	var ferro := s.corpo.ferro()
	var qui := Dati.suolo(ferro.x, ferro.z)
	var grande := s.corpo.scale.x
	fx.schegge(qui, int(18.0 * quanto), 3.0 + 2.0 * quanto + 2.0 * grande * quanto)
	fx.polvere(qui, (1.2 + 0.7 * grande) * lerpf(0.6, 1.0, quanto), int(16.0 * quanto))
	return qui


## Il colpo non viene dal ferro ma da uno scoppio, o dal potere di un'arma: se uccide, il corpo vola via da lì (sbalzo.gd).
func _scagliato(d: Entita, da: Vector3, forza: float) -> void:
	if d.corpo is Personaggio and d.tipo == "m":
		(d.corpo as Personaggio).colpito_da = Vector3(da.x, d.position.y, da.z)
		(d.corpo as Personaggio).colpito_forza = clampf(forza / 1.3, 0.6, 2.2)
		d.spinta = [forza, 0.0, 1.15]


## Quando arriva quello che il server ha appena detto di `d`: insieme all'ultimo colpo che sta volando verso di lui.
func _in_volo(d: Entita) -> float:
	return clampf((d.colpo_in_volo - Gesti.ora()) / 1000.0, 0.0, 1.6)


## Chi cade carico scoppia addosso agli altri (scoppi.gd).
func _scoppia(m: Dictionary) -> void:
	var s := _ent(m.get("s"))
	var d := _ent(m.get("d"))
	if me == null or s == null:
		return
	var piedi := Dati.suolo(float(m.x), float(m.z)) if d == null else Vector3(float(m.x), d.global_position.y, float(m.z))
	var alto := d.alta() if d != null else 1.8
	Scoppi.morto(fx, String(m.get("g", "statica")), piedi, alto, int(m.get("n", 1)), float(m.get("r", 4.5)), s)
	lotta.scoppio(s, piedi + Vector3(0, 1, 0), String(m.get("g", "statica")))
	if s == me:
		mano.scoppiato(piedi + Vector3(0, alto, 0))


## Il colpo finale non era pronto: la lama scivola via, e chi l'ha dato perde il passo.
func _a_vuoto(chi: int, su: int) -> void:
	var s := _ent(chi)
	if me == null or s == null:
		return
	var d := _ent(su)
	var p := d.petto() if d != null else s.petto()
	fx.scintille(p, Color(0.62, 0.66, 0.75), 14, 5.0, 0.4)
	lotta.a_vuoto_finale(s, p)
	if s.corpo is Personaggio:
		(s.corpo as Personaggio).inciampa(false)
	if s == me:
		mano.scossa()
		mano.spiega("vuoto")
		hud.numero(_sopra(d if d != null else s) + Vector3(0, 0.7, 0), "A VUOTO", Color(0.66, 0.70, 0.80), 1.1)


## Il nemico appena caduto lì: i suoi lumi escono con lui.
func _caduto_in(x: float, z: float) -> Entita:
	var meglio: Entita = null
	var md := 3.0
	for e: Entita in ents.values():
		if e.tipo == "m" and (e.morto or e.hp <= 0.0):
			var q := Vector2(e.x - x, e.z - z).length()
			if q < md:
				md = q
				meglio = e
	return meglio


## Un colpo deciso dal server. Chi l'ha dato fa il gesto; quello che se ne vede e se ne sente (numero, scintille, sobbalzo, suono)
## aspetta che l'arma arrivi davvero: la lama a metà del suo giro, la freccia in fondo al volo, la tecnica quando lo dice la sua regia.
func _su_colpo(m: Dictionary, s: Entita, d: Entita) -> void:
	var v := int(m.get("v", 0))
	var fra := 0.0
	var veleno := int(m.get("dot", 0)) == 1
	if contatore != null and s != null and v > 0:
		contatore.colpo(s, v, String(m.get("sk", "")))
	if d == me and bersaglio == null and ostile(s) and int(m.get("miss", 0)) != 1:
		bersaglio = s
	if s != null and d != null and d.corpo is Personaggio:
		(d.corpo as Personaggio).colpito_da = s.position
		if d.tipo == "m" and v > 0 and not veleno:
			d.spinta = Sbalzo.di(Dati.SKILLS.get(String(m.get("sk", "")), {}), s)
			(d.corpo as Personaggio).colpito_forza = clampf(float(d.spinta[0]) / 1.3, 0.6, 2.2)
	var servi := Servi.di(s) if String(m.get("sk", "")) == "evoca_servi" and int(m.get("i", 0)) > 0 else null
	if servi != null and d != null:
		fra = servi.colpisci(int(m.i), d)          # il colpo è di uno scheletro: arriva quando ci arriva lui
	elif s != null and s.corpo != null and not veleno:
		var come := int(m.get("a", 0))               # 1 corpo a corpo, 2 freccia, 3 magia; 0 = una tecnica o la botta di un boss
		if come > 0:
			if s != me:
				s.guarda(d)
				s.corpo.ritmo = s.ritmo_attacchi()
				if not s.corpo.impegnato():
					if s.corpo.batte_col_ferro():
						s.corpo.batte = _ferro_a_terra.bind(s)
					lotta.gesto(s, s.corpo.attacca())
				creature.attacca(s, d)
			fra = s.corpo.manca_al_colpo()
			if come >= 2:
				if s != me:
					fra = minf(fra, 0.5)            # la freccia parte quando il gesto lascia la corda, non prima
				fra += fx.tiro(s, d, come == 3, fra)
		else:
			var sk := String(m.get("sk", ""))
			if sk.begins_with("anima_") or sk.begins_with("segreto_"):          # il potere di un'arma leggendaria, o un Segreto: il server lo dice quando arriva davvero (anime.gd l'ha già fatto volare)
				_scagliato(d, s.position, 2.4)
			elif sk == "scoppio":                          # chi è caduto carico è scoppiato: il colpo aspetta il suo scoppio, detto un istante prima
				fra = s.scoppio_fra if Gesti.ora() - s.scoppio_quando < 80 else 0.0
				_scagliato(d, s.scoppio_dove, 2.8)
			else:
				fra = lotta.arrivo(sk, s, d) + s.corpo.colpo_dopo(sk, int(m.get("i", 0)))
				s.colpo_fra = lotta.aspetta(sk, s)
				s.colpo_quando = Gesti.ora()
	if fra > 0.02:
		d.colpo_in_volo = Gesti.ora() + int(fra * 1000.0)      # conta l'ultimo: se uccide è lui, e chi muore non aspetta in piedi un attacco normale partito prima
		get_tree().create_timer(fra).timeout.connect(_colpo_arrivato.bind(m, _sopra(d)))
	else:
		d.colpo_in_volo = Gesti.ora()
		_colpo_arrivato(m, _sopra(d))


## `dove` = dove stava chi l'ha preso quando il colpo è partito: se intanto è sparito, il numero si legge lì.
func _colpo_arrivato(m: Dictionary, dove: Vector3) -> void:
	if me == null:
		return
	var s := _ent(m.get("s"))
	var d := _ent(m.get("d"))
	var id := int(m.get("d", 0))
	if d != null:
		dove = _sopra(d)
	var v := int(m.get("v", 0))
	if m.has("sa"):                         # un Segreto si è messo in mezzo: uno scheletro, un'ombra (segreti.gd lo fa vedere)
		hud.numero(dove, {"posto_tuo": "al posto tuo", "non_cero": "non c'eri"}.get(String(m.sa), "salvo"), Color(0.62, 1.0, 0.86), 1.1, "salvo%d" % id)
		return
	if int(m.get("miss", 0)) == 1:
		hud.numero(dove, "immagine" if m.has("im") else "schivato", Color(0.78, 0.64, 1.0) if m.has("im") else Color(0.8, 0.8, 0.8), 0.8, "schivato%d" % id)
		if m.has("im") and d != null:
			Passi.immagine_colpita(fx, s, d)
		lotta.a_vuoto(s, d)
		return
	var critico := int(m.get("c", 0)) == 1
	var veleno := int(m.get("dot", 0)) == 1
	var mio := s == me
	var segreto := String(m.get("sk", "")).begins_with("segreto_")       # quello che fa un Segreto della Via
	var anima := segreto or String(m.get("sk", "")).begins_with("anima_")          # o il potere di un'arma leggendaria
	var scoppiato := String(m.get("sk", "")) == "scoppio"               # non è il ferro: è chi gli è caduto accanto, carico
	var colore := Color(1.0, 0.95, 0.8) if mio else Color(0.85, 0.85, 0.85)
	if d == me:
		colore = Color(1.0, 0.35, 0.3)
	elif critico:
		colore = Color(1.0, 0.8, 0.25)
	if veleno:
		colore = Color(0.75, 0.9, 0.45) if mio else Color(0.7, 0.7, 0.7)
	elif int(m.get("ve", 0)) == 1:          # sotto il velo di una Lanterna: il colpo entra a metà, e si vede
		colore = Color(0.72, 0.62, 1.0)
	elif anima and mio and d != me:
		colore = (Color(0.45, 0.95, 0.80) if segreto else IconeOggetti.colore_rarita(4)).lerp(Color.WHITE, 0.45 if critico else 0.15)          # i colpi dell'arma leggendaria hanno il suo colore; quelli dei Segreti, la giada
	if d == me and v == 0 and int(m.get("ab", 0)) > 0:
		hud.numero(dove, "assorbito", Color(0.6, 0.95, 0.8), 0.8, "assorbito")
	elif mio or d == me or v > 0:
		# i propri colpi si leggono uno per uno; quelli subiti, i veleni e i colpi degli altri si sommano
		var insieme := ""
		if d == me:
			insieme = "subiti"
		elif veleno:
			insieme = "dot%d" % id
		elif not mio:
			insieme = "altri%d" % id
		elif anima:                                  # arrivano a raffica (i corvi, la luce della luna, chi è legato): un totale che cresce
			insieme = "anima%d" % id
		if int(m.get("mz", 0)) == 1:          # una testa che cade: il numero vero sarebbe solo la vita che gli restava
			hud.numero(dove + Vector3(0, 0.5, 0), "DECAPITATO", Color(1.0, 0.18, 0.12), 1.35 if mio else 0.9, "teste%d" % int(m.get("s", 0)), "DECAPITATI ×%d")
		elif mio and scoppiato and d != me:          # la catena: un totale solo per tutto il branco
			mano.di_catena(dove, v)
		else:
			hud.numero(dove, str(v) + ("!" if critico and insieme == "" else ""), colore, 1.35 if critico and insieme == "" else (0.8 if veleno else 1.0), insieme)
	if veleno or d == null:
		return
	if scoppiato or anima:                        # la voce e la luce sono quelle dello scoppio (_scoppia) o del potere (anime.gd)
		creature.colpito(d, critico, mio)
		if d.corpo != null and d != me and not d.morto:
			d.corpo.colpito()
		return
	lotta.colpo(s, d, String(m.get("sk", "")), v, critico, int(m.get("ab", 0)))
	creature.colpito(d, critico, mio)
	fx.colpo(d, critico)
	if s != null and s.corpo != null and s.corpo.da_vicino() and Vector2(s.x - d.x, s.z - d.z).length() < 4.0 + d.raggio + (2.0 * s.corpo.scale.x if s.corpo.famiglia_arma != "" else 0.0):
		s.corpo.ferma_sul_colpo((0.045 if int(m.get("a", 0)) > 0 else 0.06) + (0.03 if critico else 0.0))
	if d.corpo != null and d != me and not d.morto:
		d.corpo.colpito()
	if mio and critico:
		fx.scuoti(0.25)
	if mio and _fermo_su == String(m.get("sk", "")):
		# le tecniche potenti tengono il fotogramma nell'istante in cui arrivano, una volta sola per lancio
		_fermo_su = ""
		_fermo_immagine = 0.09


func _marchi(m: Dictionary) -> void:
	var s := _ent(m.get("s"))
	var d := _ent(m.get("d"))
	if d == null or me == null:
		return
	var tipo := String(m.get("ti", ""))
	if tipo != "" and s != null:                     # Statica, frecce piantate, fili d'anime (segni_via.gd)
		SegniVia.metti(fx, s, d, tipo, int(m.get("n", 0)), float(m.get("ms", 14000)))
		return
	d.marchi(int(m.get("n", 0)), float(m.get("ms", 14000)))
	var boom := int(m.get("boom", 0))
	if s != null:
		lotta.marchi(s, d, int(m.get("n", 0)), boom)
	if boom > 0:
		fx.esplosione_marchi(d, boom)
		if s == me:
			hud.numero(_sopra(d) + Vector3(0, 0.6, 0), "ESECUZIONE  ✦×%d" % boom, Color(1.0, 0.3, 0.4), 1.0 + 0.12 * boom, "esecuzioni", "ESECUZIONI ×%d")
			_fermo_immagine = maxf(_fermo_immagine, 0.05 + 0.025 * boom)


## Uno scatto: il server ha già messo chi scatta all'arrivo; la corsa fin lì la fa vedere Effetti.scatto.
func _scatto(s: Entita, sk: Dictionary, m: Dictionary, aspetta: float) -> void:
	if s != me:
		s.bx = float(m.tx)
		s.bz = float(m.tz)
		s.x = s.bx
		s.z = s.bz
	fx.scatto(s, sk, m, aspetta)


## Il colpo porterebbe in mezzo a uno scoppio, e attorno al boss non c'è un posto pulito: parte da solo appena è passato (server/giganti.js).
func _su_aspetta(m: Dictionary) -> void:
	_non_parte(String(m.s))
	scoppio = {"sid": String(m.s), "id": int(m.get("id", 0)), "quando": ora() + maxf(0.0, float(m.ms) - Rete.giro) + 40.0}
	if String(intento.get("tipo", "")) == "attacco":            # e intanto non ci si cammina dentro
		intento = {}


## La tinta di un mostro, schiarita: la sabbia in cui si disfa, i petali.
func _tinta_di(e: Entita) -> Color:
	var c := Color.hex((int(Dati.MOBS.get(String(e.info.get("ty", "")), {}).get("color", 0x9a7a50)) << 8) | 0xff)
	return Color.from_hsv(c.h, minf(c.s, 0.55), maxf(c.v, 0.62))


## Gli effetti e i suoni di una tecnica, quando il gesto è arrivato al punto giusto.
func _regia_tecnica(sk: Dictionary, chi: int, su: int, m: Dictionary) -> void:
	var s := _ent(chi)
	if me == null or s == null:
		return
	if m.has("vu"):                    # a vuoto: il gesto c'è, la forza no
		m = m.duplicate()
		m["l"] = 1
	fx.tecnica(sk, s, _ent(su), m)
	lotta.tecnica(sk, s, _ent(su), m)
	if m.has("vu"):
		get_tree().create_timer(maxf(0.01, lotta.arrivo_nudo(String(sk.id), s) + 0.02)).timeout.connect(_a_vuoto.bind(chi, su))


## Le entità con questi id, quelle che si vedono.
func _tutti(ids: Array) -> Array:
	return ids.map(func(i) -> Entita: return _ent(i)).filter(func(e) -> bool: return e != null)


func _su_fx(m: Dictionary) -> void:
	var s := _ent(m.get("s"))
	var d := _ent(m.get("d"))
	if raccolta != null and raccolta.effetto(m, s):          # mestieri: chi raccoglie, chi beve, i talismani (raccolta.gd)
		return
	match String(m.get("k", "")):
		"hit":
			if d != null:
				if (s == me or d == me) and mano != null:
					mano.ultimo = ora()
				if s == me and d.tipo == "m":
					in_lotta[d.id] = ora()
				elif d == me and s != null and s.tipo == "m":
					in_lotta[s.id] = ora()
				_su_colpo(m, s, d)
		"auto":
			if s != null and s != me and s.corpo != null and not s.corpo.impegnato():
				s.corpo.attacca()
		"wave":
			# un obelisco evoca un'ondata di nemici
			if s != null and s.corpo != null and s.corpo.has_method("ondata"):
				s.corpo.call("ondata")
			if s != null:
				creature.evoca(s)
				_ondate.append({"quando": ora(), "chi": s})
		"sk":
			if s == null:
				return
			var sk: Dictionary = Dati.SKILLS.get(String(m.get("sk", "")), {})
			if sk.is_empty():
				return
			if m.has("ra") or m.has("on"):             # un Segreto l'ha allargata, o le ha dato un'ondata in più
				sk = sk.duplicate()
				sk["radius"] = float(m.get("ra", sk.get("radius", 3.0)))
				sk["waves"] = int(m.get("on", sk.get("waves", 1)))
			if d != null and d != s:
				s.guarda(d)
			var aspetta := 0.0
			if s.corpo != null:
				if s.corpo is Personaggio:
					(s.corpo as Personaggio).incatena(String(sk.id))
				aspetta = lotta.aspetta(String(sk.id), s)
				if int(m.get("sc", 0)) == 1 and d != null:                          # il finale su un boss in ginocchio: gli sale addosso
					if s != me:
						s.bx = float(m.tx)
						s.bz = float(m.tz)
						s.x = s.bx
						s.z = s.bz
					Giganti.scala(fx, s, d, m, lotta.segno_di(String(sk.id), s))
					lotta.passo(String(sk.get("cls", "")), s, m)
				elif m.has("fx") and m.has("tx") and int(m.get("tira", 0)) != 1:      # (l'Uncino sposta chi è preso, non chi lancia)
					_scatto(s, sk, m, aspetta)
					if int(m.get("pa", 0)) == 1:
						Passi.porta(fx, s, d, _tutti(m.get("st", [])), String(sk.get("cls", "")), Dati.via_di(io if s == me else s.info), m)
						lotta.passo(String(sk.get("cls", "")), s, m)
						if s == me:
							_spinta = 1.0
				if m.has("so"):                             # le schegge del «per un soffio» vanno col colpo
					Giganti.parte(s, _ent(m.so), lotta.segno_di(String(sk.id), s))
					if s == me:
						soffio_fino = 0.0
				if int(m.get("ally", 0)) != 1:             # chi riceve l'aura o lo scudo di un altro non fa il gesto
					s.corpo.tecnica(String(sk.id), String(sk.get("fx", "")) in ["slash", "spin", "dash", "quake", "arrow", "rain"])
			if aspetta > 0.02:
				get_tree().create_timer(aspetta).timeout.connect(_regia_tecnica.bind(sk, s.id, int(m.get("d", 0)), m))
			else:
				_regia_tecnica(sk, s.id, int(m.get("d", 0)), m)
			if m.has("la"):                                   # presa col lampo acceso: le ali partono col colpo
				AliLampo.parte(fx, s, d, mano.via_di(s), lotta.segno_di(String(sk.id), s))
				lotta.lampo_preso(s)
			if s == me and int(m.get("ally", 0)) != 1:
				hud.passi.usata(sk)
			if s == me and sk.has("ruolo"):
				ultima_tecnica = String(sk.id)
			if s == me:
				_fermo_su = String(sk.id) if String(sk.get("ruolo", "")) == "potente" else ""
				if sk.get("sup", false):
					get_tree().create_timer(aspetta + SuoniLotta.fine_suprema(sk)).timeout.connect(func() -> void: _fermo_immagine = 0.16)
		"heal":
			if d != null and int(m.get("v", 0)) > 0 and int(m.get("q", 0)) != 1:
				hud.numero(_sopra(d), "+" + str(int(m.v)), Color(0.4, 1.0, 0.5))
				if d == me:
					lotta.cura()
		"die":
			if d != null and d.corpo != null:
				d.morto = true
				d.cadi()
				regia.caduto(d)
				if d == bersaglio:
					var lui := d.id                      # il numero, non l'entità: fra otto decimi può non esserci più
					get_tree().create_timer(0.8).timeout.connect(func() -> void:
						if is_instance_valid(bersaglio) and bersaglio.id == lui:
							bersaglio = null)
		"lvl":
			if s != null:
				var ultima := int(m.get("u", 0)) == 1
				fx.salita_livello(s, ultima)
				if s == me:
					Suoni.momento("momento_livello")
					if ultima:
						stacco(7.4)
		"stun":
			if d != null:
				d.afflizione("__stordito", float(m.get("ms", 1000)))
				_segna_effetto(d.id, "__stordito", float(m.get("ms", 1000)))
		"servi":
			# l'esercito della Via dell'Ossario (server/servi.js): quelli che si rialzano, che cadono, che scoppiano addosso a qualcuno
			if s != null:
				var preda := _ent(m.get("su_di"))
				var fra := lotta.aspetta("fauci_tomba", s) if preda != null else 0.0
				if fra > 0.02:
					var suoi := s.id
					var presa := preda.id
					get_tree().create_timer(fra).timeout.connect(func() -> void:
						if _ent(suoi) != null:
							Servi.messaggio(fx, _ent(suoi), m, _ent(presa)))
				else:
					Servi.messaggio(fx, s, m, preda)
				if m.has("su"):
					lotta.servi(s, (m.su as Array).size())
		"anima":
			Anime.succede(fx, m)          # il potere di un'arma leggendaria (anime.gd)
		"drago":
			DragoFedele.scende(fx, s, d.global_position if d != null else Vector3(float(m.x), Dati.altezza(float(m.x), float(m.z)), float(m.z)), float(m.ms))
		"segreto":
			Segreti.succede(fx, m)        # quello che un Segreto della Via ha di suo da mostrare (segreti.gd)
		"scoppio":
			# chi è caduto carico scoppia: un istante dopo essere caduto, e i colpi che ne vengono lo aspettano (_su_colpo)
			if s != null:
				var manca := _in_volo(d) if d != null else 0.0
				var fra := manca + float(Dati.gioco.MANO.scoppio.fra) / 1000.0 if manca > 0.0 else 0.0
				s.scoppio_fra = fra
				s.scoppio_quando = Gesti.ora()
				s.scoppio_dove = Vector3(float(m.x), 0, float(m.z))
				if fra > 0.02:
					get_tree().create_timer(fra).timeout.connect(_scoppia.bind(m))
				else:
					_scoppia(m)
		"barcolla":
			# una zona a terra l'ha preso in pieno: per un attimo non lancia niente, e lo Slancio se n'è andato
			if s != null:
				lotta.barcolla(s)
				fx.barcolla(s)
				if s.corpo is Personaggio:
					(s.corpo as Personaggio).inciampa(true)
				if s == me:
					mano.scossa()
					if not m.has("altro"):
						mano.spiega("botta")
		"lume":
			# una brace di vita o di risorsa: esce quando il corpo cade, non prima
			if int(m.get("preso", 0)) == 1:
				mano.lumi.preso(int(m.id))
			else:
				var chi_cade := _caduto_in(float(m.x), float(m.z))
				get_tree().create_timer(maxf(0.02, _in_volo(chi_cade) if chi_cade != null else 0.0)).timeout.connect(mano.lumi.nasce.bind(m))
		"raccolto":
			# un osso, o un'anima, che resta di chi è morto e va a chi lo raccoglie
			if s != null:
				var dove := Dati.suolo(float(m.x), float(m.z)) + Vector3(0, 0.8, 0)
				TecnicheMorte.raccoglie(fx, dove, s, TecnicheMorte.VERDE if String(m.get("a", "")) == "osso" else ViaOssa.ANIMA, 1.8)
		"riportato":
			if d != null:
				ViaOssa.riportato(fx, d)
				lotta.riportato(d)
		"marchi":
			# Marchi dell'Ombra su un nemico: si vedono addosso a lui; `boom` = l'Esecuzione li ha fatti esplodere
			if d != null:
				if s == me:
					if int(m.get("n", 0)) > 0:
						marchi_miei[d.id] = {"n": int(m.n), "resto": float(m.get("ms", 14000)) / 1000.0}
					else:
						marchi_miei.erase(d.id)
				# il segno si posa (o scoppia) quando l'arma arriva: il server lo dice subito dopo il colpo che l'ha inciso
				var fra := s.colpo_fra if s != null and Gesti.ora() - s.colpo_quando < 60 else 0.0
				if fra > 0.02:
					get_tree().create_timer(fra).timeout.connect(_marchi.bind(m))
				else:
					_marchi(m)
		"terra":
			# frecce della Via dell'Arco piantate per terra (vie_arco.gd)
			if s != null:
				ViaArco.a_terra(fx, s.id, m)
		"laccio":
			ViaArco.laccio(fx, m, _tutti(m.get("a", [])))
			if float(m.get("ms", 0)) <= 0.0 and s != null:
				lotta.laccio(s, _tutti(m.get("a", [])))
		"contagio":
			ViaArco.contagio(fx, m, _tutti(m.get("a", [])))
		"unico":
			# il potere di un pezzo unico degli Esattori (unici_fx.gd; regole in server/unici.js)
			UniciFx.potere(fx, m, s, d)
			lotta.unico(m, s, d)
		"pietre":
			# le pietre che girano attorno a chi segue la Via della Montagna (vie_lama.gd)
			if s != null:
				ViaLama.Pietre.di_quante(s, int(m.get("n", 0)))
		"tornano":                         # le pietre della Frana rotolano indietro (server/vie.js)
			if s != null:
				ViaLama.tornano(fx, s, Dati.suolo(float(m.x), float(m.z)), int(m.get("n", 1)))
				lotta.pietre_tornano(s)
		"risveglio":
			if s != null:
				lotta.risveglio(s, String(m.get("a", "")))
				var chi := s.id
				get_tree().create_timer(SuoniLotta.RISVEGLIO_FRA).timeout.connect(func() -> void:
					if _ent(chi) != null:
						fx.risveglio(_ent(chi), String(m.get("a", "")), float(m.get("ms", 12000))))
		"aff":
			# effetto messo su qualcuno (veleno, ferita, rallentamento, marchio...): si vede addosso a lui finché dura
			if d != null:
				d.afflizione(String(m.get("a", "")), float(m.get("ms", 1000)))
		"flusso":
			if s == me and int(m.get("rotto", 0)) == 1:
				hud.numero(me.testa() + Vector3(0, 0.4, 0), "Flusso spezzato", Color(0.75, 0.6, 0.95), 0.9)
		"post":
			if d != null:
				hud.numero(_sopra(d) + Vector3(0, 0.5, 0), "SQUILIBRATO", Color(1.0, 0.85, 0.3), 1.5, "squilibrati", "SQUILIBRATI ×%d")
				if incursione != null and d.corpo != null and d.corpo.has_meta("colosso"):
					incursione._su_gesto({"g": "barcolla", "ms": float(m.get("ms", 4000))})      # un Esattore non si inginocchia: barcolla
				else:
					Giganti.cede(fx, d, float(m.get("ms", 4000)))
				fx.scuoti(0.4)
				lotta.squilibrio(d)
				_segna_effetto(d.id, "__squilibrato", float(m.get("ms", 4000)))
		"cast":
			if s != null and s != me and s.corpo != null:
				s.corpo.prepara_lancio(float(m.get("ms", 1000)))
				lotta.raccoglie(s, float(m.get("ms", 1000)))
		"castend":
			if s != null and s != me and s.corpo != null:
				s.corpo.smetti()
		"legame":                          # chi tiene insieme un branco delle Prove, e chi tiene (legame.gd)
			if s != null:
				var a := (m.get("d", []) as Array).map(func(q: Variant) -> Entita: return _ent(q)).filter(func(q: Variant) -> bool: return q != null)
				var nuovo := s.get_node_or_null("legame") == null
				if Legame.metti(self, s, String(m.ti), a, float(m.get("ms", 4000))) != null and nuovo and not a.is_empty():
					lotta.lega(s)
		"soffio":                          # è uscita da un segno a terra nell'ultimo istante: il colpo dopo la porta sul boss da lontano, più forte
			if s != null:
				Giganti.soffio(fx, s, float(m.get("ms", 5000)), Dati.via_di(io if s == me else s.info))
				lotta.soffio(s)
				if s == me:
					soffio_fino = ora() + float(m.get("ms", 5000)) - Rete.giro
					hud.numero(me.testa() + Vector3(0, 0.5, 0), "per un soffio", Color(1.0, 0.92, 0.72), 1.25)
					_fermo_immagine = maxf(_fermo_immagine, 0.07)
					_spinta = 1.0
		"spegni":                          # un segno a terra che non scoppierà più: il boss è andato a terra
			for a in AvvisoTerra.vivi.duplicate():
				if is_instance_valid(a) and a.tipo != AvvisoTerra.POZZA and Vector2(a.position.x - float(m.x), a.position.z - float(m.z)).length() < 1.0:
					a.smetti()
		"mprepara":                        # un boss si raccoglie per andare altrove
			if s != null:
				Giganti.prepara(s, float(m.ms), float(m.tot), String(m.get("c", "")))
				creature.lancio(s)
		"balzo" when m.has("ms"):          # e ci va
			if s != null:
				Giganti.salta(fx, s, m, _tinta_di(s))
				lotta.salta(s, String(m.get("c", "")))
				saltati[s.id] = ora() + float(m.ms) + float(Dati.gioco.GIGANTI.salto.insegui) - Rete.giro
		"balzo":                           # chi tiene insieme il branco salta alle spalle degli altri
			if s != null:
				var da := Vector2(float(m.x), float(m.z))
				s.bx = float(m.tx)
				s.bz = float(m.tz)
				s.x = s.bx
				s.z = s.bz
				s.scatta(da, 0.42, 2.2)
				fx.fumo(Dati.suolo(da.x, da.y) + Vector3(0, 0.6, 0), Color(0.10, 0.09, 0.13), 7, 0.6, 0.7, 1.1, 0.6)
				lotta.lega(s)
		"riaccende":                       # un Lume richiama i caduti: il filo va fin dove stanno, e quando finisce si rialzano
			if s != null:
				var posti := (m.get("p", []) as Array).map(func(q: Array) -> Vector3: return Dati.suolo(float(q[0]), float(q[1])))
				var l := Legame.metti(self, s, "riaccende", posti, float(m.get("ms", 4000)) + 200.0, "richiamo")
				if l != null:
					l.finche_lancia = true
					_ondate.append({"quando": ora() + float(m.get("ms", 4000)), "chi": s})
					lotta.lega(s)
		"mcast":
			if s != null:
				var ms := float(m.get("ms", 2000))
				var si_decide := decide_fra(ms)                  # chi interrompe quando la barra non è ancora piena deve fare in tempo
				lanci_nemici[s.id] = {"nome": String(m.get("n", "Lancio")), "fine": ora() + si_decide, "durata": si_decide}
				if s.corpo != null:
					s.corpo.carica_colpo(ms, float(m.get("r", 0)) > 0.0)
					lotta.fischio_carica(s, ms / 1000.0)
					var pietre := SegnoTerra.di(s.corpo)
					if pietre != null:
						pietre.carica(ms)
				if float(m.get("r", 0)) > 0.0:
					# lancio ad area: la terra che si apre dice da dove togliersi (o chi interrompere)
					lanci_nemici[s.id]["avviso"] = AvvisoTerra.apri(fx, s.global_position, float(m.r), si_decide)
				fx.bagliore(s.testa(), Color(1.0, 0.5, 0.2), 1.6, 0.4)
				creature.lancio(s)
		"mcastend":
			if s != null:
				var aperto: Variant = (lanci_nemici.get(s.id, {}) as Dictionary).get("avviso")
				lanci_nemici.erase(s.id)
				if int(m.get("int", 0)) == 1:
					if is_instance_valid(aperto):
						(aperto as AvvisoTerra).smetti()
					hud.numero(_sopra(s) + Vector3(0, 0.4, 0), "INTERROTTO", Color(0.5, 0.85, 1.0), 1.3)
					fx.scintille(s.testa(), Color(0.5, 0.85, 1.0), 16, 5.0, 0.4)
					lotta.interrotto(s)
					if s.corpo != null:
						s.corpo.smetti()
						var pietre := SegnoTerra.di(s.corpo)
						if pietre != null:
							pietre.smetti()
		"slam":
			var colpito := Dati.suolo(float(m.x), float(m.z))
			var dentro := float(m.get("in", 0))
			var largo := dentro if dentro > 0.0 else float(m.get("r", 5))
			AvvisoTerra.colpo(fx, colpito, largo, dentro, m.has("trap"))
			# la botta si sente da vicino: le trappole in fondo al corridoio non fanno tremare la visuale
			var vicino := clampf(1.0 - (Vector2(colpito.x - me.x, colpito.z - me.z).length() - largo) / 24.0, 0.0, 1.0) if me != null else 1.0
			fx.scuoti((0.28 if m.has("trap") else 0.5 + minf(largo, 14.0) * 0.012) * vicino)
			if vicino > 0.0 and dentro <= 0.0:
				fx.schianto_polvere(colpito, largo, m.has("trap"))
			lotta.schianto(colpito, largo)
			if s != null and s.corpo != null and s.corpo.batte_col_ferro() and s.corpo.impegnato():
				_sassi_del_ferro(s, 1.0)                                       # l'arma lunga si è piantata a terra
			if s != null and s.corpo != null and not s.corpo.impegnato():       # chi lo caricava sta già calando il colpo
				s.corpo.attacca()
		"warn":
			# la terra si apre (avviso_terra.gd); `in` = l'anello di un boss da cui NON uscire: dentro i denti di giada si è al sicuro, fuori brucia tutto
			var minaccia := Dati.suolo(float(m.x), float(m.z))
			creature.avviso(minaccia, float(m.get("r", 4)), m.has("trap"))
			AvvisoTerra.apri(fx, minaccia, float(m.get("r", 4)), decide_fra(float(m.get("ms", 2000))), AvvisoTerra.RIPARO if int(m.get("in", 0)) == 1 else AvvisoTerra.PERICOLO, m.has("trap"))
			if m.has("trap") and cripta != null:      # la cosa che colpirà si muove davvero: il maglio cala, lo sfiato avvampa
				cripta.scatta(String(m.trap), float(m.get("ms", 2000)) / 1000.0)
		"hazard":
			# pozza ardente (boss e braci della Prova): crosta che arde, e fiamme finché dura
			var pz := Dati.suolo(float(m.x), float(m.z))
			AvvisoTerra.apri(fx, pz, float(m.get("r", 3)), float(m.get("ms", 6000)), AvvisoTerra.POZZA)
			lotta.pozza(pz)
		"tp":
			if s != null:
				fx.colonna(s.global_position, Color(0.55, 0.82, 1.0), 1.2, 12.0, 1.0)
				creature.viaggio(s)
		"aura":
			# aura di classe accesa o spenta (a = id dell'effetto, vuoto = spenta)
			if s != null:
				s.info["au"] = String(m.get("a", ""))
				if s.corpo != null:
					s.corpo.metti_aura(String(m.get("a", "")))
				lotta.aura(s, String(m.get("a", "")))
		"luogo":
			# qualcosa è successo in un luogo (server/luoghi.js): un fuoco scelto, un braciere acceso, un'offerta, il custode
			if s == null:
				return
			var p0 := s.global_position
			var freddo := Color(0.3, 0.95, 0.8)
			match String(m.get("a", "")):
				"falo":
					fx.bagliore(p0 + Vector3(0, 1.3, 0), Color(1.0, 0.6, 0.25), 3.2, 0.6)
					fx.scintille(p0 + Vector3(0, 0.9, 0), Color(1.0, 0.7, 0.3), 28, 4.0, 1.1, 1.5, 0.16)
					Suoni.qui("fiamma", p0, 2.0, 0.9)
				"braciere":
					fx.bagliore(p0 + Vector3(0, 1.7, 0), freddo, 2.6, 0.5)
					fx.scintille(p0 + Vector3(0, 1.6, 0), freddo, 20, 3.5, 0.9, 1.0, 0.14)
					Suoni.qui("fiamma", p0, 0.0, 1.15)
					Suoni.qui("stelle", p0, -4.0, 0.85)
				"offerta":
					fx.colonna(p0, Color(1.0, 0.85, 0.5), 0.9, 6.0, 1.2)
					fx.scintille(p0 + Vector3(0, 1.2, 0), Color(1.0, 0.9, 0.6), 24, 3.0, 1.2, 1.0, 0.12)
					Suoni.qui("cura", p0, -2.0)
				"desto":
					fx.rune(p0, freddo, 6.0, 2.2)
					fx.colonna(p0, freddo, 2.2, 11.0, 1.5)
					fx.crepe(p0, freddo, 6.0, 2.6)
					fx.lampo(p0 + Vector3(0, 3, 0), freddo, 7.0, 22.0, 0.6)
					fx.polvere(p0, 4.0, 30)
					Suoni.qui("terra", p0, 2.0, 0.8, 3)
					Suoni.qui("tuono_colpo", p0, 0.0, 0.8, 3)
				"pietra":
					fx.polvere(p0, 3.0, 34)
					fx.bagliore(p0 + Vector3(0, 2.0, 0), freddo, 3.0, 0.7)
					Suoni.qui("roccia", p0, 2.0, 0.85, 3)
		"proc":
			if s == me:
				var b: Dictionary = Dati.BUFFS.get(String(m.get("b", "")), {})
				if b.has("name"):
					var lampo: bool = b.get("lampo", false)
					if not lampo or mano.da_dire(String(m.b)):          # le ali e il tasto che brucia bastano: il nome si dice le prime volte
						hud.avvisa(String(b.name))
					lotta.acceso(lampo)


## I tempi si contano da quando si è premuto, non da quando arriva la risposta: il server ha cominciato mezzo giro dopo, e mezzo giro ci metterà la prossima richiesta. Così con qualunque
## linea la tecnica dopo gli arriva appena può farla, e il ritmo è quello di chi gioca accanto al server.
func _su_cd(m: Dictionary) -> void:
	var t := ora() - Rete.giro
	var ms := float(m.get("ms", 0))
	if String(m.get("s", "")) == String(_chiesta.get("sid", "")):
		_chiesta = {}
	if ms > 0.0 or m.has("rid"):
		# rid: ricarica accorciata da un'uccisione (serie); tot = durata piena, per il quadrante del tasto
		ricariche[String(m.s)] = {"fine": t + ms, "durata": float(m.get("tot", ms))}
	var g := float(m.get("gcd", 0))
	if g > 0.0:
		gcd_fine = t + g
		gcd_durata = g


func _su_cast(m: Dictionary) -> void:
	var sk: Dictionary = Dati.SKILLS.get(String(m.get("s", "")), {})
	var ms := float(m.get("ms", 0))
	lancio = {"sid": String(m.get("s", "")), "nome": sk.get("name", "In sella..."), "fine": ora() + ms, "durata": ms, "mobile": sk.get("mobile", false)}
	_chiesta = {}
	var g := float(m.get("gcd", 0))
	if g > 0.0:
		gcd_fine = ora() - Rete.giro + g
		gcd_durata = g
	if me != null and me.corpo != null:
		me.corpo.prepara_lancio(ms)
	if not sk.is_empty():                    # (montare in sella è un lancio senza tecnica)
		lotta.raccoglie(me, ms)


func _su_castend(m: Dictionary) -> void:
	lancio = {}
	if int(m.get("ok", 0)) != 1 and me != null and me.corpo != null:
		me.corpo.smetti()
	lotta.lancio_finito(int(m.get("ok", 0)) == 1)


## Manda la tecnica, e il tempo globale parte subito: il tasto risponde alla pressione, non alla linea. Se il server dice di no si torna com'era.
func _chiedi(sk: Dictionary, m: Dictionary) -> void:
	_chiesta = {"sid": String(sk.id), "prima": -1.0, "fino": ora() + Rete.giro * 2.0 + 400.0}
	if not sk.get("offgcd", false):
		_chiesta.prima = gcd_fine
		gcd_durata = float(io.get("gcd", 1000.0))
		gcd_fine = ora() + gcd_durata
	Rete.manda(m)


func _non_parte(sid: String) -> void:
	if String(_chiesta.get("sid", "")) != sid:
		return
	if float(_chiesta.prima) >= 0.0:
		gcd_fine = float(_chiesta.prima)
	_chiesta = {}


## Il server ha detto di no. `g`: era solo presto, e di quanto (la linea ballava): la si richiede da soli, sennò chi ha premuto una volta la perde.
func _su_skfail(m: Dictionary) -> void:
	_non_parte(String(m.s))
	if m.get("g") != null and float(m.g) < 500.0 and coda.is_empty():
		coda = {"sid": String(m.s), "quando": ora() + float(m.g) - Rete.giro - ANTICIPO}


## Fra quanto si chiude un avviso che per il server scade fra `ms` (Rete.in_tempo). In quell'istante parte un passo: il server decide su dove si è adesso, non su dove si era un decimo fa.
func decide_fra(ms: float) -> float:
	var q := Rete.in_tempo(ms)
	_decidono.append(ora() + q)
	return q


func _su_pos(m: Dictionary) -> void:
	arrivi = int(m.get("n", arrivi))
	if me == null:
		return
	me.x = float(m.x)
	me.z = float(m.z)
	if m.has("r"):
		me.r = float(m.r)
	inviata = Vector3(me.x, 0, me.z)
	# uno scatto (Carica, Calcio Volante...) non deve spegnere l'attacco al bersaglio: si continua a colpire
	if String(intento.get("tipo", "")) != "attacco":
		intento = {}


## Il pannello «Prova tutto» porta davanti a qualcosa: la visuale ci si gira da sola, un poco dall'alto.
func _su_guarda(m: Dictionary) -> void:
	if me == null:
		return
	yaw = atan2(me.x - float(m.x), me.z - float(m.z))
	me.r = yaw + PI
	pitch = 0.2
	distanza = maxf(distanza, float(m.get("d", 9.0)))


func _su_dead(m: Dictionary) -> void:
	morto_da = ora()
	falo_morte = str(m.falo) if m.get("falo") != null else ""
	coda = {}
	intento = {}
	creature.cado()
	Suoni.momento("momento_caduta")
	hud.riga_chat("Sei stato sconfitto da %s." % m.get("by", "?"), Color(1.0, 0.45, 0.4))


func _su_sys(m: Dictionary) -> void:
	hud.riga_chat(String(m.get("m", "")), Color(0.75, 0.85, 0.95))


func _su_notice(m: Dictionary) -> void:
	hud.avvisa(String(m.get("m", "")))
	hud.riga_chat(String(m.get("m", "")), Hud.ORO)


func _su_err(m: Dictionary) -> void:
	hud.avvisa(String(m.get("m", "")), true)


func _su_chat(m: Dictionary) -> void:
	sociale.riga_chat(m)   # nomi cliccabili (sociale.gd)


func _su_st(m: Dictionary) -> void:
	if m.has("stun"):
		stordito_fino = ora() + float(m.stun)
	if m.has("slow"):
		lento_fino = ora() + float(m.slow)


func _su_gain(m: Dictionary) -> void:
	if m.has("exp") and me != null:
		hud.targhette.esperienza(me.testa() + Vector3(0, 0.6, 0), int(m.exp))
	if m.has("tael"):
		hud.riga_tael(int(m.tael))
		creature.monete()
	if m.has("item"):
		var rar: Dictionary = Dati.gioco.RARITIES[clampi(int(m.get("r", 0)), 0, 4)]
		var anima := Anime.di(m)
		var testo := "Hai raccolto: %s" % (m.item if anima.is_empty() else "%s (%s)" % [anima.nome, m.item])
		if not anima.is_empty():
			_annuncia_arma(anima, "arma leggendaria")
		if int(m.get("up", 0)) > 0:
			testo += " +%d" % int(m.up)
		if int(m.get("n", 1)) > 1:
			testo += " ×%d" % int(m.n)
		if int(m.get("r", 0)) > 0:
			testo += " (%s)" % rar.name
		var id_ogg := IconeOggetti.id_da_nome(String(m.item))
		var rr := IconeOggetti.rarita(id_ogg, m) if id_ogg != "" else int(m.get("r", 0))
		hud.riga_chat_oggetto(testo, IconeOggetti.colore_rarita(rr), id_ogg, rr, int(m.get("up", 0)))
		creature.raccolto(rr)


## Il nome di un'arma leggendaria in grande, e che cosa cambia.
func _annuncia_arma(a: Dictionary, sennò := "") -> void:
	var sk := String(Dati.SKILLS[a.tec].name)
	hud.momenti.arma(String(a.nome), "Cambia: %s" % sk if Anime.ascolta(a, classe, io.get("via")) else (Anime.a_chi(a, self) if sennò == "" else sennò))
	Suoni.addosso("bottino_grado4", 0.0, 0.9)


## Si è scelto un Segreto della Via: il suo nome in grande, e sotto la frase del Maestro.
func _su_segreto(m: Dictionary) -> void:
	var s: Dictionary = Segreti.tutti().get(String(m.get("id", "")), {})
	if not s.is_empty():
		hud.momenti.zona(String(s.nome), "«%s»" % s.detto)
		Suoni.addosso("stelle", -4.0, 0.85)


## Effetti che ho messo io su un bersaglio (il server li comunica con `dot`): servono per i riquadri e le targhette.
func _su_dot(m: Dictionary) -> void:
	_segna_effetto(int(m.d), String(m.s), float(m.get("ms", 0)))


func _segna_effetto(id: int, nome: String, ms: float) -> void:
	if not effetti_bersagli.has(id):
		effetti_bersagli[id] = {}
	effetti_bersagli[id][nome] = ora() + ms


## Entrando o uscendo da una Prova il server dimentica ciò che ci aveva mostrato (e non manda le rimozioni): le
## entità viste fin lì si tolgono qui, quelle ancora in vista tornano con il prossimo aggiornamento.
func _svuota_entita() -> void:
	fx.si_cambia_posto()
	for id in ents:
		var e: Entita = ents[id]
		if is_instance_valid(e):
			e.queue_free()
	ents.clear()
	_culla.clear()
	lanci_nemici.clear()
	bersaglio = null


func _su_dg_start(m: Dictionary) -> void:
	if cripta != null:
		cripta.queue_free()
	_svuota_entita()
	_dg_inizio = m
	# la pianta (variante della settimana, porte, braciere, scrigno) la decide il server: qui si disegna quella
	if incursione != null:
		incursione.queue_free()
		incursione = null
	var quale := String(m.get("dg", "cripta"))
	if SaleEsattori.ARENE.has(quale) and me != null:
		FigureEsattori.chi_gioca = me.info
	SaleEsattori.sangue = int(m.get("sa", 0)) == 1
	cripta = Cripta.crea(float(m.ox), float(m.oz), quale, m.get("pianta", {}))
	add_child(cripta)
	if SaleEsattori.ARENE.has(quale):
		incursione = IncursioneTegata.nuova(self, Vector2(float(m.ox), float(m.oz))) if quale == "tegata" else Incursione.crea(self, quale, Vector2(float(m.ox), float(m.oz)), SaleEsattori.sangue)
		add_child(incursione)
		prova = {}
		intento = {}
		_zona_amb = "-"
		return
	if not Antico.qui(cripta.id_prova):
		Tenebra.arreda_prova(cripta)          # stile notturno: funghi luminosi lungo i muri
	prova = {"kl": m.get("kl", 2), "affixes": m.get("affixes", [])}
	intento = {}
	_zona_amb = "-"                 # l'ambiente è quello di questa Prova


func _su_inc(m: Dictionary) -> void:
	if String(m.k) == "registro":
		hud.finestre.servizio(m, "Il Registro dei Tre", registro, registro.mostra.bind(m))
	elif incursione != null:
		if m.has("ms"):                      # zone, sguardi, raggi, ordini: tutto si legge un giro prima, sul tempo in cui conta
			m["ms"] = decide_fra(float(m.ms))
		incursione.messaggio(m)


func _su_dg(m: Dictionary) -> void:
	prova = m
	prova["ricevuto"] = ora()
	if cripta != null:
		cripta.aggiorna_stato(m.get("po", {}), String(m.get("rit", "")), int(m.get("tes", 0)) == 1)
		cripta.compagni = m.get("chi", [])


func _su_dg_end(_m: Dictionary) -> void:
	prova = {}
	if incursione != null:
		incursione.queue_free()
		incursione = null
	_svuota_entita()
	if cripta != null:
		cripta.queue_free()
		cripta = null


## F8: com'era prima, lo stile antico, com'era nel 1997. Stessa partita, cambia solo il vestito (antico.gd).
func cambia_antico() -> void:
	var era := Antico.modo
	Antico.modo = (era + 1) % 3
	var nome: String = ["com'era prima", "antico", "antico, come nel 1997"][Antico.modo]
	Antico.traduci_tutti(Antico.modo > 0)
	if cripta != null and cripta.id_prova in SaleAntiche.PROVE and (era > 0) != (Antico.modo > 0):              # tra i due antichi cambia solo la passata finale
		var pianta := (_dg_inizio.get("pianta", {}) as Dictionary).duplicate(true)
		var nuova := Cripta.crea(float(_dg_inizio.ox), float(_dg_inizio.oz), cripta.id_prova, pianta)
		add_child(nuova)
		nuova.aggiorna_stato(cripta.porte, cripta.ritorno, cripta.scrigno, true)
		nuova.compagni = cripta.compagni
		cripta.queue_free()
		cripta = nuova
		if Antico.modo == 0:
			Tenebra.arreda_prova(cripta)
	cambia_stile()
	hud.riga_chat("Stile: " + nome + " (F8 per cambiare)", Hud.ORO)


func _su_dg_reward(m: Dictionary) -> void:
	hud.riga_chat("Ricompense della Prova:", Hud.ORO)
	for voce in m.get("got", []):
		# «Essenza Celeste x3»: il nome senza la quantità dà l'icona dell'oggetto
		var nome := String(voce)
		var q := nome.rfind(" x")
		var id_ogg := IconeOggetti.id_da_nome(nome.substr(0, q) if q > 0 else nome)
		if id_ogg == "" and nome.ends_with("tael"):
			id_ogg = "tael"
		if id_ogg == "tael":
			hud.riga_chat_oggetto("  " + nome, Hud.ORO, "tael", 0)
		else:
			hud.riga_chat_oggetto("  " + nome, IconeOggetti.colore_rarita(IconeOggetti.rarita(id_ogg)), id_ogg, IconeOggetti.rarita(id_ogg))


## I sigilli della settimana e i cofani da aprire (server/cofani.js): li mostrano i cofani accanto a Yun, il promemoria e la finestra di Yun.
func _su_cofani(m: Dictionary) -> void:
	cofani = m
	if Cofani.nel_mondo != null and is_instance_valid(Cofani.nel_mondo):
		Cofani.nel_mondo.stato(m, false)
	if missioni != null and missioni.elenco != null:
		missioni.elenco.aggiorna()


func _su_party(m: Dictionary) -> void:
	gruppo = {} if int(m.get("none", 0)) == 1 else m
	var ora_ := (gruppo.get("members", []) as Array).map(func(q) -> int: return int(q.get("id", 0)))
	if Impostazioni.luci_altri == 1:                 # le luci si vedono solo ai compagni: chi entra o esce dal gruppo cambia
		var prima := Guardaroba.compagni
		Guardaroba.compagni = ora_
		rifai_altri(func(id: int) -> bool: return (id in prima) != (id in ora_))
	Guardaroba.compagni = ora_


## Riveste gli altri giocatori: è cambiato come li si vuole vedere (Guardaroba.davanti).
func rifai_altri(quali := Callable()) -> void:
	for id in ents:
		var e: Entita = ents[id]
		if e != me and e.tipo == "p" and (not quali.is_valid() or quali.call(int(id))):
			e._costruisci()


func _su_pinv(m: Dictionary) -> void:
	hud.invito(String(m.get("n", "?")))


## Mondo dei regni, cripta o mappa lontana: costruisce (o libera) la mappa e sceglie l'ambiente.
func _aggiorna_zona() -> void:
	var id := Mappe.mappa_a(me.x, me.z)
	if id != "" and (terra == null or terra.id != id):
		if terra != null:
			terra.queue_free()
		terra = TerraLontana.crea(id)
		add_child(terra)
	elif id == "" and terra != null:
		terra.queue_free()
		terra = null
	_ambiente(id if id != "" else ("cripta" if me.x > float(Dati.costanti.DUNGEON_X) else ""))


## Dentro la cripta: buio, nebbia scura, niente sole. Nel mondo: l'ambiente della scena.
## In una mappa lontana: cielo, nebbia e sole del suo tema (shared/mappe.js), e il mondo dei regni nascosto.
func _ambiente(zona: String) -> void:
	if zona == _zona_amb:
		return
	_zona_amb = zona
	var dentro := zona == "cripta"
	_dentro = dentro
	Suoni.eco((cripta.id_prova if cripta != null else "cripta") if dentro else "")
	var radice := get_tree().current_scene
	var we: WorldEnvironment = radice.get_node_or_null("Ambiente")
	var sole: DirectionalLight3D = radice.get_node_or_null("Sole")
	if we == null:
		return
	if _amb_fuori == null:
		_amb_fuori = we.environment
		_amb_cripta = Environment.new()
		_amb_cripta.background_mode = Environment.BG_COLOR
		_amb_cripta.background_color = Color(0.012, 0.012, 0.02)
		_amb_cripta.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		_amb_cripta.ambient_light_color = Color(0.42, 0.42, 0.6)
		_amb_cripta.ambient_light_energy = 1.3
		_amb_cripta.tonemap_mode = Environment.TONE_MAPPER_ACES
		_amb_cripta.tonemap_white = 6.0
		_amb_cripta.glow_enabled = true
		_amb_cripta.glow_intensity = 0.9
		_amb_cripta.glow_hdr_threshold = 1.0
		_amb_cripta.fog_enabled = true
		_amb_cripta.fog_light_color = Color(0.05, 0.04, 0.08)
		_amb_cripta.fog_density = 0.009
		_amb_cripta.fog_sky_affect = 1.0
	if sole != null and _sole_base.is_empty():
		_sole_base = {"colore": sole.light_color, "energia": sole.light_energy}
	if dentro:
		# ogni Prova ha la sua aria (Cripta.ambiente): buio violaceo la tomba, rosso di brace la fucina
		var idp := cripta.id_prova if cripta != null else "cripta"
		var chiave := idp + ("+antico" if Antico.qui(idp) else "") + ("+sangue" if SaleEsattori.sangue else "")
		if not _amb_prove.has(chiave):
			_amb_prove[chiave] = Cripta.ambiente(idp)
		we.environment = _amb_prove[chiave]
	elif zona != "":
		we.environment = _ambiente_mappa(zona)
	else:
		we.environment = _amb_fuori
	if sole != null:
		var aperta := dentro and cripta != null and Cripta.all_aperto(cripta.id_prova)      # il giardino: c'è la luna
		sole.visible = not dentro or aperta
		var tema: Dictionary = Mappe.definizioni().get(zona, {}).get("tema", {})
		sole.light_color = Color(String(tema.sole)) if tema.has("sole") else _sole_base.colore
		sole.light_energy = float(tema.luce) if tema.has("luce") else float(_sole_base.energia)
		if aperta:
			var luna := Cripta.luna(cripta.id_prova)
			sole.light_color = luna[0]
			sole.light_energy = luna[1]
	mondo.visible = zona == ""
	if tenebra != null:
		tenebra.zona(zona, dentro, cripta.id_prova if (dentro and cripta != null) else "", we, _amb_fuori)


## Lo stile grafico è cambiato dalle Impostazioni: si rifà l'ambiente della zona in cui si è.
func cambia_stile() -> void:
	var z := _zona_amb
	_zona_amb = "?"
	_ambiente(z)


## Ambiente di una mappa lontana: copia di quello della scena con cielo e nebbia del tema.
func _ambiente_mappa(id: String) -> Environment:
	if _amb_mappe.has(id):
		return _amb_mappe[id]
	var tema: Dictionary = Mappe.definizioni()[id].tema
	var env := _amb_fuori.duplicate() as Environment
	if env.sky != null and env.sky.sky_material is ProceduralSkyMaterial:
		env.sky = env.sky.duplicate() as Sky
		var cielo := env.sky.sky_material.duplicate() as ProceduralSkyMaterial
		cielo.sky_top_color = Color(String(tema.cielo))
		cielo.sky_horizon_color = Color(String(tema.orizzonte))
		cielo.ground_horizon_color = Color(String(tema.orizzonte))
		cielo.ground_bottom_color = Color(String(tema.suolo[0]))
		env.sky.sky_material = cielo
	env.fog_enabled = true
	env.fog_light_color = Color(String(tema.nebbia))
	env.fog_density = float(tema.densita)
	_amb_mappe[id] = env
	return env


func _su_kicked(m: Dictionary) -> void:
	hud.avvisa(String(m.get("m", "Disconnesso")), true)


# ------------------------------------------------------------------ bersagli e tecniche
func ostile(e: Entita) -> bool:
	if e == null or e == me:
		return false
	if e.tipo == "m":
		return e.hp > 0 and not e.morto
	if e.tipo == "p":
		if Mappe.in_arena(me.x, me.z) or Mappe.in_arena(e.x, e.z):
			# arena: tutti contro tutti tranne i compagni di gruppo, fuori dalle porte (zone sicure)
			return Mappe.in_arena(me.x, me.z) and Mappe.in_arena(e.x, e.z) and e.hp > 0 and not e.morto and not compagno(e) \
				and not Mappe.sicuro(me.x, me.z) and not Mappe.sicuro(e.x, e.z)
		return pvp and String(e.info.get("kd", "")) != regno and e.hp > 0 and int(io.get("lvl", 1)) >= pvp_min and e.lvl >= pvp_min
	return false


## È nel mio gruppo? (messaggio `party`: members = [{ id, ... }])
func compagno(e: Entita) -> bool:
	for q in gruppo.get("members", []):
		if int(q.get("id", 0)) == e.id:
			return true
	return false


func ostile_vicino(salta: Entita = null) -> Entita:
	var meglio: Entita = null
	var md := 30.0
	for e: Entita in ents.values():
		if e == salta or not ostile(e):
			continue
		var d := Vector2(e.x - me.x, e.z - me.z).length()
		if d < md:
			md = d
			meglio = e
	return meglio


func prossimo_bersaglio(verso: int = 1) -> void:
	var lista: Array = []
	for e: Entita in ents.values():
		if ostile(e) and Vector2(e.x - me.x, e.z - me.z).length() < 30.0:
			lista.append(e)
	if lista.is_empty():
		return
	lista.sort_custom(func(a: Entita, b: Entita) -> bool: return Vector2(a.x - me.x, a.z - me.z).length() < Vector2(b.x - me.x, b.z - me.z).length())
	var i := lista.find(bersaglio)
	# verso -1 = bersaglio precedente (dal più lontano se non ce n'è uno scelto)
	bersaglio = lista[posmod(i + verso, lista.size())] if i >= 0 or verso > 0 else lista[lista.size() - 1]


## `e`: verso chi. Dopo un «per un soffio», e verso un boss che è appena saltato altrove, un colpo che porta arriva da molto più lontano (GIGANTI, shared/data.js).
func portata(sk: Dictionary, e: Entita = null) -> float:
	var r = sk.get("range")
	var arma := float(io.get("range", 2.5)) if r == null or (r is String and r == "weapon") else float(r)
	if sk.has("porta") and e != null and e.tipo == "m" and (soffio_fino > ora() or float(saltati.get(e.id, 0.0)) > ora()):
		return maxf(arma, float(Dati.gioco.GIGANTI.soffio.porta))
	return maxf(arma, float(sk.get("porta", 0.0)))      # `porta`: il colpo ci porta da solo addosso al nemico (CORSA, shared/data.js)


## Il nemico su cui va il prossimo colpo: quello scelto finché è vivo, per quanto sia lontano; caduto lui, fra chi sta già combattendo con noi il più comodo — vicino, e dalla parte in cui si
## sta andando. Un branco che dorme non si sveglia per sbaglio (null).
func scorre_su(sk: Dictionary) -> Entita:
	var fin_qui := portata(sk) - 0.3
	if ostile(bersaglio):
		return bersaglio
	var verso := _vado if _vado != Vector2.ZERO else Vector2(sin(me.r), cos(me.r))
	var meglio: Entita = null
	var punti := INF
	for e: Entita in ents.values():
		if not ostile(e):
			continue
		var d := Vector2(e.x - me.x, e.z - me.z)
		var lontano := d.length() - e.raggio
		if lontano > fin_qui:
			continue
		if ora() - float(in_lotta.get(e.id, -INF)) > 9000.0:
			# non ci siamo ancora scambiati un colpo: vale se ci sta addosso o ci corre incontro, non se bada ai fatti suoi; un obelisco mai
			var ci_viene := e.velocita > 2.5 and Vector2(sin(e.r), cos(e.r)).dot(-d.normalized()) > 0.7
			if Dati.MOBS.get(String(e.info.get("ty", "")), {}).get("stone", false) or not (lontano < 4.5 or ci_viene):
				continue
		var p := lontano + 5.0 * (1.0 - d.normalized().dot(verso))
		if p < punti:
			punti = p
			meglio = e
	return meglio


func livello_tecnica(sid: String) -> int:
	return int(io.get("sk", {}).get(sid, 0))


## Barra rapida in uso: in sella ci sono le quattro tecniche a cavallo della propria classe.
func barra() -> Array:
	if int(io.get("mounted", 0)) != 1:
		return io.get("qb", [])
	var b: Array = []
	for sid in TecnicheDestriero.della_classe(classe):
		b.append({"k": "s", "id": sid})
	return b


func usa_tasto(i: int) -> void:
	var qb: Array = barra()
	if i >= qb.size() or not (qb[i] is Dictionary):
		return
	if qb[i].get("k") == "s":
		usa_tecnica(String(qb[i].id))
	elif qb[i].get("k") == "i":
		var lista: Array = inv.get("inv", [])
		for j in range(lista.size()):
			if lista[j] is Dictionary and lista[j].id == qb[i].id:
				Rete.manda({"t": "use", "i": j})
				return
		hud.avvisa("Non ne hai più", true)


func usa_suprema() -> void:
	for sid in Dati.SKILLS:
		var sk: Dictionary = Dati.SKILLS[sid]
		if sk.get("sup", false) and String(sk.get("cls", "")) == classe and Dati.della_via(sk, io.get("via")):
			usa_tecnica(sid)
			return
	hud.avvisa("La Tecnica Suprema arriva con la Via" if int(io.get("lvl", 1)) >= 15 else "La Tecnica Suprema si impara al livello 15", true)


func usa_tecnica(sid: String) -> void:
	var sk := Segreti.tecnica(sid)
	if sk.is_empty() or me == null or int(io.get("dead", 0)) == 1:
		return
	if int(io.get("mounted", 0)) == 1 and not sk.get("mount", false):
		hud.avvisa("Scendi da cavallo (" + Tasti.nome("cavalcatura") + ") per usare le tecniche della tua classe", true)
		return
	# coda: se la tecnica sarà pronta fra meno di mezzo secondo, parte da sola appena può (il server la accetta un po' prima, senza accorciare il ritmo; premuta mentre finisce
	# un lancio, aspetta di là e parte nell'istante in cui il lancio è finito)
	var adesso := ora()
	var libera := 0.0
	if not sk.get("offgcd", false):
		libera = maxf(gcd_fine, float(lancio.fine) - Rete.giro if not lancio.is_empty() else 0.0)
	if ricariche.has(sid):
		libera = maxf(libera, float(ricariche[sid].fine))
	if String(lancio.get("sid", "")) == sid and float(sk.get("cd", 0.0)) > 0.0:          # è quella che si sta lanciando: a lancio finito sarà in ricarica
		hud.avvisa("Tecnica in ricarica", true)
		return
	if libera > adesso + ANTICIPO:
		if libera - adesso < 500.0:
			coda = {"sid": sid, "quando": libera - ANTICIPO}
		elif ricariche.has(sid) and float(ricariche[sid].fine) > adesso + 500.0:
			hud.avvisa("Tecnica in ricarica", true)
			Suoni.suona("errore", -10.0)
		return
	coda = {}
	if not scoppio.is_empty() and String(scoppio.sid) == sid and adesso < float(scoppio.quando):
		return                             # l'ha già chiesta: parte da sola appena la terra ha finito di scoppiare
	scoppio = {}
	var tipo := String(sk.get("type", ""))
	var id_b = null
	if tipo in ["strike", "aoe_target", "debuff", "taunt", "cavalca"]:
		if sk.has("porta") or tenendo:
			var altro := scorre_su(sk)
			if altro != null:
				bersaglio = altro
		if not ostile(bersaglio):
			if tenendo:                    # il tasto tenuto premuto non va a svegliare nessuno
				return
			bersaglio = ostile_vicino()
		if bersaglio == null:
			hud.avvisa("Nessun bersaglio", true)
			return
		var d := Vector2(bersaglio.x - me.x, bersaglio.z - me.z).length() - bersaglio.raggio
		if d > portata(sk, bersaglio) - 0.25:
			intento = {"tipo": "tecnica", "id": bersaglio.id, "sid": sid}
			voglia = {"sid": sid, "id": bersaglio.id, "fino": adesso + 900.0}
			return
		voglia = {}
		me.guarda(bersaglio)
		id_b = bersaglio.id
		# le tecniche a cavallo a distanza (o che attraversano il bersaglio) si lanciano galoppando: non ci si butta in mischia
		if not (sk.get("mount", false) and (not sk.get("dash", false) or sk.has("oltre"))):
			intento = {"tipo": "attacco", "id": bersaglio.id}
	elif sk.has("porta"):                    # un colpo tutto attorno a sé che prima entra in mezzo a loro
		var chi := scorre_su(sk)
		if chi != null:
			bersaglio = chi
			id_b = chi.id
		elif tenendo:
			return
	elif bersaglio != null:
		id_b = bersaglio.id
	if float(sk.get("cast", 0.0)) > 0.0:        # fino alla risposta del server niente attacco normale: durante un lancio lo rifiuta, e il giro andrebbe perso
		prossimo_attacco = maxf(prossimo_attacco, adesso + maxf(250.0, Rete.giro + 100.0))
	if tipo == "blink":
		# Passo di Luce: nella direzione in cui guarda il personaggio (quella in cui corre, se si muove)
		_chiedi(sk, {"t": "skill", "s": sid, "id": id_b, "r": snappedf(me.r, 0.01)})
		return
	if sk.get("finale", false):                 # dove sta la visuale: chi sale addosso a un boss scende dalla parte che si vede
		_chiedi(sk, {"t": "skill", "s": sid, "id": id_b, "v": snappedf(yaw, 0.01)})
		return
	_chiedi(sk, {"t": "skill", "s": sid, "id": id_b})


# ------------------------------------------------------------------ comandi
func _unhandled_input(ev: InputEvent) -> void:
	if me == null:
		return
	if ev is InputEventMouseButton:
		if ev.button_index == MOUSE_BUTTON_RIGHT:
			_trascina = ev.pressed
		elif ev.button_index == MOUSE_BUTTON_WHEEL_UP and ev.pressed:
			distanza = maxf(4.0, distanza - 1.2)
		elif ev.button_index == MOUSE_BUTTON_WHEEL_DOWN and ev.pressed:
			distanza = minf(32.0, distanza + 1.2)
		elif ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed:
			autocorsa = false
			_clic(ev.position)
		elif ev.pressed and not hud.chat_attiva():
			_azione(Tasti.azione_evento(ev))      # tasto centrale e tasti laterali
	elif ev is InputEventMouseMotion and _trascina:
		yaw -= ev.relative.x * 0.006 * Impostazioni.sensibilita
		_stacco.clear()
		pitch = clampf(pitch + ev.relative.y * 0.005 * Impostazioni.sensibilita, 0.08, 1.35)
	elif ev is InputEventKey and ev.pressed and not ev.echo:
		if hud.chat_attiva():
			return
		# i comandi sono quelli scelti dal giocatore (tasti.gd); solo Esc resta fisso
		if ev.physical_keycode == KEY_ESCAPE:
			if not Finestra.chiudi_ultima():
				if bersaglio != null or not intento.is_empty() or autocorsa:
					bersaglio = null
					intento = {}
					autocorsa = false
				else:
					hud.finestre.apri_chiudi("menu")
			return
		_azione(Tasti.azione_evento(ev))


## Esegue un'azione dei tasti (da tastiera o dai tasti centrale e laterali del mouse).
func _azione(az: String) -> void:
	if az.is_empty():
		return
	if az.begins_with("barra_"):
		usa_tasto(int(az.substr(6)) - 1)
		return
	match az:
		"bersaglio": prossimo_bersaglio()
		"bersaglio_prec": prossimo_bersaglio(-1)
		"attacca":
			if bersaglio == null or not ostile(bersaglio):
				prossimo_bersaglio()
			if bersaglio != null and ostile(bersaglio):
				intento = {"tipo": "attacco", "id": bersaglio.id}
				autocorsa = false
		"suprema": usa_suprema()
		"autocorsa":
			autocorsa = not autocorsa
			if autocorsa:
				intento = {}
			hud.avvisa("Corsa automatica" if autocorsa else "Corsa automatica: ferma")
		"chat":
			hud.apri_chat()
			get_viewport().set_input_as_handled()
		"aiuto": hud.finestre.apri_chiudi("aiuto")
		"prova_tutto":
			if gm:
				hud.finestre.apri_chiudi("provatutto")
			else:
				hud.avvisa("Il pannello «Prova tutto» è solo per chi fa il Game Master")
		"impostazioni": hud.finestre.apri_chiudi("impostazioni")
		"schermo_intero":
			Impostazioni.schermo_intero = not Impostazioni.schermo_intero
			Impostazioni.applica()
			Impostazioni.salva()
		"stile_antico": cambia_antico()
		"mappa": mappa.apri_chiudi()
		"inventario": hud.finestre.apri_chiudi("inventario")
		"personaggio": hud.finestre.apri_chiudi("personaggio")
		"abilita": hud.finestre.apri_chiudi("abilita")
		"diario": missioni.apri_chiudi()
		"imprese": altolivello.apri_imprese()
		"contatore": contatore.apri_chiudi()
		"amici": sociale.apri_chiudi("amici")
		"casata": casata.apri_chiudi()
		"mestieri": raccolta.finestra.inverti()
		"cavalcatura": Rete.manda({"t": "mount"})
		"interagisci": _raccogli()


func _clic(p: Vector2) -> void:
	# entità più vicina al puntatore sullo schermo
	var meglio: Entita = null
	var md := 60.0
	for e: Entita in ents.values():
		var c := e.petto()
		if cam.is_position_behind(c):
			continue
		var d := cam.unproject_position(c).distance_to(p)
		if e.oggetto != null and e.oggetto.appesa():
			d = minf(d, cam.unproject_position(e.global_position + Vector3(0, e.oggetto.cartello() + 0.16, 0)).distance_to(p) + 12.0)      # vale anche la lanterna
		if d < md:
			md = d
			meglio = e
	if raccolta != null and md > 26.0 and raccolta.clic(p, cam):          # una pianta o una vena, se il clic non è proprio su qualcuno
		return
	if meglio != null:
		bersaglio = meglio
		if ostile(meglio):
			intento = {"tipo": "attacco", "id": meglio.id}
		elif meglio.tipo == "n":
			intento = {"tipo": "parla", "id": meglio.id}
		elif meglio.tipo == "d":
			intento = {"tipo": "raccogli", "id": meglio.id}
		return
	# altrimenti si cammina verso il punto del terreno
	var o := cam.project_ray_origin(p)
	var dir := cam.project_ray_normal(p)
	var t := 0.0
	while t < 200.0:
		var q := o + dir * t
		if q.y <= Dati.altezza(q.x, q.z):
			intento = {"tipo": "muovi", "x": q.x, "z": q.z}
			fx.anello(Dati.suolo(q.x, q.z), Color(1.0, 0.88, 0.55), 1.2, 0.4)
			return
		t += 0.5


## Z: raccoglie tutto quello che è a portata; se non c'è niente vicino va verso l'oggetto più vicino.
func _raccogli() -> void:
	var vicino: Entita = null
	var md := 25.0
	var presi := 0
	for e: Entita in ents.values():
		if e.tipo != "d":
			continue
		var d := Vector2(e.x - me.x, e.z - me.z).length()
		if d < 3.5:
			Rete.manda({"t": "pick", "id": e.id})
			presi += 1
		elif d < md:
			md = d
			vicino = e
	if presi == 0 and incontri != null and incontri.tocca():          # una cosa di una missione (incontri.gd)
		return
	if presi == 0 and campana != null and campana.tira():          # la corda della campana, nel villaggio
		return
	if presi == 0 and raccolta != null and (vicino == null or md > 5.0) and raccolta.prendi():          # un nodo dei mestieri a portata, o lì vicino
		return
	if presi == 0 and vicino != null:
		intento = {"tipo": "raccogli", "id": vicino.id}


func _verso(x: float, z: float, ferma: float) -> Vector2:
	var d := Vector2(x - me.x, z - me.z)
	if d.length() <= ferma:
		return Vector2.ZERO
	return d.normalized()


func _segui_intento(t: float) -> Vector2:
	if intento.is_empty():
		return Vector2.ZERO
	if intento.tipo == "muovi":
		var dir := _verso(float(intento.x), float(intento.z), 0.4)
		if dir == Vector2.ZERO:
			intento = {}
		return dir
	if intento.tipo == "nodo":          # verso una pianta o una vena (raccolta.gd)
		var dirn := _verso(float(intento.x), float(intento.z), 2.2)
		if dirn == Vector2.ZERO:
			raccolta.chiedi(int(intento.i))
			intento = {}
		return dirn
	var e: Entita = ents.get(int(intento.id))
	if e != null and intento.tipo in ["parla", "raccogli"]:
		var dir2 := _verso(e.x, e.z, 3.0)
		if dir2 == Vector2.ZERO:
			Rete.manda({"t": "npc" if intento.tipo == "parla" else "pick", "id": e.id})
			if intento.tipo == "parla":
				me.guarda(e)
			intento = {}
		return dir2
	if e == null or not ostile(e):
		intento = {}
		return Vector2.ZERO
	if not lancio.is_empty():
		return Vector2.ZERO
	var d := Vector2(e.x - me.x, e.z - me.z).length() - e.raggio
	if intento.tipo == "attacco":
		attacco_auto_id = e.id
		if d > float(io.get("range", 2.5)) - 0.25:
			return _verso(e.x, e.z, 0.0)
		me.guarda(e)
		if t >= prossimo_attacco:
			Rete.manda({"t": "atk", "id": e.id})
			prossimo_attacco = t + float(io.get("aspd", 1000))
			_colpisci()
		return Vector2.ZERO
	if intento.tipo == "tecnica":
		var sk := Segreti.tecnica(String(intento.sid))
		if d > portata(sk) - 0.25:
			return _verso(e.x, e.z, 0.0)
		var sid := String(intento.sid)
		intento = {"tipo": "attacco", "id": e.id}
		usa_tecnica(sid)
	return Vector2.ZERO


func _colpisci() -> void:
	me.corpo.ritmo = float(io.get("aspd", 1000)) / 1000.0
	if not me.corpo.impegnato():           # durante il gesto di una tecnica il colpo arriva insieme al suo (_su_colpo)
		lotta.gesto(me, me.corpo.attacca())


## Una tecnica premuta mentre si corre, un passo troppo lontano: parte da sola appena il nemico è a portata (prima il tasto andava perso).
func _voglia_in_corsa(t: float) -> void:
	if voglia.is_empty():
		return
	var e: Entita = ents.get(int(voglia.id))
	if t > float(voglia.fino) or e == null or not ostile(e):
		voglia = {}
		return
	if Vector2(e.x - me.x, e.z - me.z).length() - e.raggio <= portata(Segreti.tecnica(String(voglia.sid)), e) - 0.25:
		var sid := String(voglia.sid)
		voglia = {}
		bersaglio = e
		usa_tecnica(sid)


## Un colpo base si ripete finché si tiene premuto il suo tasto. I finali e le mosse no: quelli si decidono.
func _ripete(t: float) -> void:
	tenendo = false
	if hud.chat_attiva() or int(io.get("mounted", 0)) == 1 or int(io.get("dead", 0)) == 1 or stordito_fino > t:
		_tenuto_da = 0.0
		return
	var qb: Array = barra()
	for i in mini(qb.size(), 10):
		if not (qb[i] is Dictionary) or qb[i].get("k") != "s" or not Tasti.premuto("barra_%d" % (i + 1)):
			continue
		var sk: Dictionary = Dati.SKILLS.get(String(qb[i].id), {})
		if String(sk.get("ruolo", "")) != "accumulo":
			continue
		if _tenuto_i != i or _tenuto_da == 0.0:
			_tenuto_i = i
			_tenuto_da = t
		if t - _tenuto_da > 280.0 and coda.is_empty() and _chiesta.is_empty() and float(lancio.get("fine", 0.0)) - Rete.giro - t < ANTICIPO and gcd_fine - t < ANTICIPO and t - _ripetuto > 120.0:
			_ripetuto = t
			tenendo = true
			usa_tecnica(String(sk.id))
			tenendo = false
		return
	_tenuto_da = 0.0


## Attacco automatico che non si spegne camminando: se si è già ingaggiato il bersaglio e lo si ha a portata,
## si continua a colpirlo anche muovendosi con i tasti (il colpo prende solo la parte alta del corpo).
func _attacco_in_movimento(t: float) -> void:
	if bersaglio == null or bersaglio.id != attacco_auto_id or not ostile(bersaglio) or not lancio.is_empty():
		return
	if t < prossimo_attacco:
		return
	var d := Vector2(bersaglio.x - me.x, bersaglio.z - me.z).length() - bersaglio.raggio
	if d > float(io.get("range", 2.5)) - 0.25:
		return
	Rete.manda({"t": "atk", "id": bersaglio.id})
	prossimo_attacco = t + float(io.get("aspd", 1000))
	_colpisci()


func _process(dt: float) -> void:
	if me == null:
		return
	if not (_culla.is_empty() and _specie.is_empty()):
		_fai_nascere(dt)
	if _fermo_immagine > 0.0:
		_fermo_immagine -= dt / maxf(Engine.time_scale, 0.05)
		Engine.time_scale = 0.12 if _fermo_immagine > 0.0 else 1.0
	if Engine.get_process_frames() % 6 == 0:
		Antico.segui(ents, Antico.acceso())
		if classe == "mietitore":            # Via della Messe: chi è maturo si vede
			var soglia := 0.0
			if Dati.via_di(io) == "messe":
				soglia = float(Segreti.motore("messe").maturo)
				if io.get("buffs", []).any(func(b) -> bool: return String(b.b) == "luna_rossa"):
					soglia = float(Dati.BUFFS.luna_rossa.risveglio.maturo)
			SegniVia.maturi(ents, me, soglia, float(Segreti.motore("messe").maturoGrossi) if soglia > 0.0 else 0.0)
	var t := ora()
	if not _chiesta.is_empty() and t > float(_chiesta.fino):          # nessuna risposta: era persa, o non ne voleva
		_non_parte(String(_chiesta.sid))
	if not coda.is_empty() and t >= float(coda.quando) and _chiesta.is_empty():
		var in_coda := String(coda.sid)
		coda = {}
		usa_tecnica(in_coda)
	if not scoppio.is_empty() and t >= float(scoppio.quando):
		var chiesta := String(scoppio.sid)
		var chi: Entita = ents.get(int(scoppio.id))
		scoppio = {}
		if chi != null and ostile(chi) and int(io.get("dead", 0)) == 0:
			bersaglio = chi
			usa_tecnica(chiesta)
	_ripete(t)
	_segue_bottino(t)
	var dir := Vector2.ZERO
	var bloccato := int(io.get("dead", 0)) == 1 or stordito_fino > t
	if not bloccato:
		var avanti := 0.0
		var lato := 0.0
		if not hud.chat_attiva():
			avanti = float(Tasti.premuto("avanti")) - float(Tasti.premuto("indietro"))
			lato = float(Tasti.premuto("destra")) - float(Tasti.premuto("sinistra"))
			# corsa automatica: si va avanti da soli finché non si preme avanti o indietro (o Esc, o un clic)
			if avanti != 0.0:
				autocorsa = false
			if Tasti.premuto("ruota_sx"):
				yaw += dt * 2.2
			if Tasti.premuto("ruota_dx"):
				yaw -= dt * 2.2
		if autocorsa:
			avanti = 1.0
		if avanti != 0.0 or lato != 0.0:
			intento = {}
			dir = Vector2(-sin(yaw) * avanti + cos(yaw) * lato, -cos(yaw) * avanti - sin(yaw) * lato).normalized()
			_vado = dir
			_attacco_in_movimento(t)
			_voglia_in_corsa(t)
		else:
			_vado = Vector2.ZERO
			dir = _segui_intento(t)
	var vel := float(io.get("spd", 6.0)) * (0.5 if lento_fino > t else 1.0)
	if dir != Vector2.ZERO:
		# i lanci brevi del Mistico (Dardo, Sfera) si fanno anche camminando; gli altri si interrompono
		if not lancio.is_empty() and not lancio.get("mobile", false):
			Rete.manda({"t": "cancel"})
			lancio = {}
		var passo := vel * minf(dt, 0.1)        # con pochi fotogrammi al secondo non si scavalca il bersaglio
		var nx := me.x + dir.x * passo
		var nz := me.z + dir.y * passo
		var lontana := Mappe.mappa_a(me.x, me.z)
		if lontana != "":
			# mappe lontane: si resta nel cerchio percorribile (nell'arena: pavimento, corridoi e nicchie)
			var lim := Mappe.limita(lontana, nx, nz)
			nx = lim.x
			nz = lim.y
		elif me.x > float(Dati.costanti.DUNGEON_X):
			# nelle Prove si cammina solo in stanze e corridoi aperti, scivolando lungo i muri e attorno agli ostacoli
			if cripta != null:
				var q := cripta.passo(Vector2(me.x, me.z), Vector2(nx, nz))
				nx = q.x
				nz = q.y
		else:
			var u := Dati.risolvi_urti(nx, nz, 0.5)
			var lim := float(Dati.costanti.PLAY_LIMIT)
			nx = clampf(u.x, -lim, lim)
			nz = clampf(u.y, -lim, lim)
		me.velocita = Vector2(nx - me.x, nz - me.z).length() / maxf(dt, 1e-4)
		me.x = nx
		me.z = nz
		me.r = lerp_angle(me.r, atan2(dir.x, dir.y), minf(1.0, dt * 14.0))
	else:
		me.velocita = 0.0
	var scade := false
	for i in range(_decidono.size() - 1, -1, -1):
		if t >= _decidono[i]:
			_decidono.remove_at(i)
			scade = true
	if t - ultimo_invio > 100.0 or scade:
		if Vector2(me.x - inviata.x, me.z - inviata.z).length() > 0.05 or absf(me.r - inviata.y) > 0.1:
			Rete.manda({"t": "move", "x": snappedf(me.x, 0.01), "z": snappedf(me.z, 0.01), "r": snappedf(me.r, 0.01), "n": arrivi})
			inviata = Vector3(me.x, me.r, me.z)
		ultimo_invio = t
	_aggiorna_zona()
	_visuale(dt)
	if bersaglio != null and is_instance_valid(bersaglio):
		var fin_la := Vector2(bersaglio.x - me.x, bersaglio.z - me.z).length() - bersaglio.raggio
		segno_bersaglio.segui(bersaglio, ostile(bersaglio), fin_la <= float(io.get("range", 2.5)), dt)
	else:
		bersaglio = null
		segno_bersaglio.segui(null, false, false, dt)


## Quanto può arretrare la visuale prima di entrare in un edificio (gli ostacoli a scatola del villaggio, alti ~8 m).
func _distanza_libera(centro: Vector3) -> float:
	var dir := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
	var base := float(Dati.costanti.VILLAGE_HEIGHT)
	var t := 1.0
	while t < distanza:
		var q := centro + dir * t
		if q.y < base + 8.5:
			for o: Dictionary in Dati.ostacoli_vicini(q.x, q.z):
				if o.t != "box" or float(o.hd) < 2.0:
					continue
				var dx: float = q.x - o.x
				var dz: float = q.z - o.z
				if absf(dx) > 12.0 or absf(dz) > 12.0:
					continue
				var lx: float = dx * o.cos - dz * o.sin
				var lz: float = dx * o.sin + dz * o.cos
				if absf(lx) < o.hw + 1.6 and absf(lz) < o.hd + 1.6:
					return maxf(2.5, t - 0.6)
		t += 0.5
	return distanza


## Chi corre lanciato (`co`: lo dice il server, inCorsa): la visuale si apre un poco mentre si corre, e di più nell'istante in cui un colpo la porta via; a terra resta il segno dei passi.
func _corre(dt: float) -> void:
	_spinta = move_toward(_spinta, 0.0, dt * 3.2)
	var pieno: bool = int(io.get("co", 0)) == 1 and me.velocita > 2.0
	_apre = lerpf(_apre, 1.0 if pieno else 0.0, 1.0 - exp(-dt * 3.0))
	cam.fov = 60.0 + 4.0 * _apre + 5.0 * smoothstep(0.0, 1.0, _spinta)
	mano.visuale(cam)
	if not pieno or me.sella > 0:
		_orma = Vector3.INF
		return
	var qui := me.global_position
	if _orma == Vector3.INF or _orma.distance_to(qui) > 6.0:
		_orma = qui
	elif _orma.distance_to(qui) > 1.7:
		_orme += 1
		Passi.di_corsa(fx, me, classe, Dati.via_di(io), qui, _orma, _orme)
		_orma = qui


## Le chiome sopra chi gioca (`mi_copre_foglie`): a tredici metri la visuale sta dentro i bambù, e non si vedeva né la lotta né chi arriva. Chi cammina ha attorno quattro metri e mezzo di cielo, chi combatte otto e mezzo; e si
## aprono anche sopra il nemico scelto, che per un arciere è lontano.
var _aperte := 4.5
func _apri_foglie(dt: float) -> void:
	var chi := bersaglio if bersaglio != null and is_instance_valid(bersaglio) and ostile(bersaglio) else null
	var lotta := chi != null and Vector2(chi.x - me.x, chi.z - me.z).length() < 30.0
	for id in in_lotta:
		lotta = lotta or ora() - float(in_lotta[id]) < 6000.0
	_aperte = lerpf(_aperte, 8.5 if lotta else 4.5, 1.0 - exp(-dt * 2.5))
	RenderingServer.global_shader_parameter_set("lotta", Vector4(chi.x, chi.global_position.y + 1.1, chi.z, _aperte) if chi != null else Vector4(0.0, -1000.0, 0.0, _aperte))


## Quanti metri più indietro sta la visuale contro il boss che si combatte.
var _colosso := 0.0
func _quanto_colosso() -> float:
	if incursione != null or bersaglio == null or not is_instance_valid(bersaglio) or bersaglio.tipo != "m" or bersaglio.morto or ora() - float(in_lotta.get(bersaglio.id, -INF)) > 8000.0:
		return 0.0
	var alto := bersaglio.alta() * bersaglio.scale.y
	return clampf((alto - 3.2) * 0.6, 0.0, 2.2) if Vector2(bersaglio.x - me.x, bersaglio.z - me.z).length() < 24.0 else 0.0


## Uno stacco: per un momento che non torna più (l'ultimo livello) la visuale si allontana da sola, si abbassa e guarda in su, girandosi dove c'è posto. Chi la trascina se la riprende.
func stacco(dura: float, lontano := 12.0, basso := 0.07) -> void:
	if me == null or _dentro:
		return
	var centro := me.global_position + Vector3(0, 1.7, 0)
	var mio := [yaw, pitch, distanza]
	pitch = basso
	distanza = lontano
	# in un villaggio meglio stare dalla parte della piazza: dall'altra ci sono le mura
	var piazza := Vector2.ZERO
	for kid in Dati.KINGDOMS:
		var v: Dictionary = Dati.KINGDOMS[kid].village
		var q := Vector2(float(v.x) - me.x, float(v.z) - me.z)
		if q.length() < 60.0:
			piazza = q.normalized()
	var meglio := yaw
	var voto := -INF
	for i in range(24):
		yaw = float(mio[0]) + TAU * i / 24.0
		var quanto := _distanza_libera(centro) + 4.0 * Vector2(sin(yaw), cos(yaw)).dot(piazza) - absf(angle_difference(float(mio[0]), yaw))
		if quanto > voto:
			voto = quanto
			meglio = yaw
	yaw = mio[0]
	pitch = mio[1]
	distanza = mio[2]
	_stacco = {"t": 0.0, "dura": dura, "da": yaw, "a": meglio, "lontano": lontano, "basso": basso}


func _quanto_stacco(dt: float) -> float:
	if _stacco.is_empty():
		return 0.0
	_stacco.t += dt
	var t: float = _stacco.t
	var dura: float = _stacco.dura
	yaw = lerp_angle(float(_stacco.da), float(_stacco.a), smoothstep(0.0, 1.3, t))
	if t >= dura:
		_stacco = {}
		return 0.0
	return smoothstep(0.0, 1.0, t) * (1.0 - smoothstep(dura - 1.4, dura, t))


func _visuale(_dt: float) -> void:
	_corre(_dt)
	# mentre compare un Esattore la visuale si abbassa e guarda lui, un poco sopra la testa di chi gioca (apparizioni.gd)
	var scena := smoothstep(0.0, 1.0, apparizioni.quanto) if apparizioni != null else 0.0
	var pitch_mio := pitch
	var distanza_mia := distanza
	pitch = lerpf(pitch, 0.09, scena)
	distanza = lerpf(distanza, 17.0, scena)
	var st := _quanto_stacco(_dt)
	if st > 0.0:
		pitch = lerpf(pitch, float(_stacco.basso), st)
		distanza = lerpf(distanza, float(_stacco.lontano), st)
	if incursione != null:                    # contro un Esattore: più indietro, e lo sguardo più in alto
		distanza += incursione.arretra
	_colosso = lerpf(_colosso, _quanto_colosso(), 1.0 - exp(-_dt * 1.6))      # e contro un boss, secondo quanto è alto
	distanza += _colosso
	var qui := me.dove(true)
	var centro := Vector3(qui.x, Dati.altezza(qui.x, qui.y) + 1.7 + (1.0 if me.sella > 0 else 0.0), qui.y)
	var libera := _distanza_libera(centro)
	if _dentro:
		# nella cripta la visuale non esce dai muri: si accorcia finché resta in una stanza
		libera = distanza
		var d := Vector3(sin(yaw) * cos(pitch), 0, cos(yaw) * cos(pitch))
		var t := 1.0
		while t < distanza and cripta != null:
			var q := centro + d * t
			if not cripta.visuale_libera(q.x, q.z):
				libera = maxf(3.5, t - 0.3)
				break
			t += 0.5
	_dist_vista = minf(libera, lerpf(_dist_vista, libera, minf(1.0, _dt * 6.0)))
	var orizz := cos(pitch) * _dist_vista
	var p := centro + Vector3(sin(yaw) * orizz, sin(pitch) * _dist_vista, cos(yaw) * orizz)
	var suolo := Dati.altezza(p.x, p.z) + 0.6
	if p.y < suolo:
		p.y = suolo
	if fx.tremore > 0.0:
		var f := fx.tremore * 0.35
		p += Vector3(randf_range(-f, f), randf_range(-f, f), randf_range(-f, f))
	pitch = pitch_mio
	distanza = distanza_mia
	cam.position = p
	var mira := centro + (Vector3(0, incursione.alza, 0) if incursione != null else Vector3(0, _colosso * 0.28, 0))
	mira.y += 1.5 * st
	mira.y += me.sollevato() * 0.45           # chi sale addosso a un boss si segue con lo sguardo
	cam.look_at(mira if scena <= 0.0 else mira.lerp(apparizioni.punto, scena))
	if occhio_libero.size() == 2:          # prove e foto (copione `occhio`): la visuale sta dove le si dice
		cam.position = occhio_libero[0]
		cam.look_at(occhio_libero[1])
	Suoni.ascolta(centro if occhio_libero.size() != 2 else cam.position, cam.global_basis)
	# pilastri, alberi e legni che capitano in mezzo si aprono attorno a chi gioca (shader/traspare.gdshaderinc)
	Tenebra.chi = Vector3(centro.x, centro.y - 0.6, centro.z)
	RenderingServer.global_shader_parameter_set("chi_gioca", Vector4(centro.x, centro.y - 0.6, centro.z, 0.0 if occhio_libero.size() == 2 else 2.3))
	RenderingServer.global_shader_parameter_set("da_dove", cam.position)
	_apri_foglie(_dt)
