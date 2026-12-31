class_name Hud
extends CanvasLayer
## L'interfaccia di gioco: mette insieme i riquadri e li tiene al loro posto. Ognuno sta nel suo file:
##   quadro_io.gd (in alto a sinistra) · quadri_gruppo.gd (sotto) · quadro_nemico.gd (bersaglio e boss, in alto al centro)
##   minimappa.gd · riquadro_prova.gd (a destra) · barra_rapida.gd (in basso) · riquadro_chat.gd · menu_rapido.gd
##   targhette.gd (sopra le teste) · momenti.gd (annunci, luoghi, livelli, inviti, caduta) · finestre.gd (tutte le finestre)
## I mattoni comuni sono in pezzi.gd e finestra.gd, lo stile in stile.gd. Si prova da sola con `tools/banco/scena.sh prova_hud`.

const ORO := Stile.ORO
const RUOLI := {"accumulo": Color(0.36, 0.80, 0.46), "medio": Color(0.92, 0.76, 0.32), "potente": Color(0.92, 0.30, 0.25), "interr": Color(0.40, 0.70, 1.0), "scatto": Color(0.75, 0.55, 1.0), "pot": Color(1.0, 0.62, 0.25), "aura": Color(1.0, 0.62, 0.25), "gen": Color(0.36, 0.80, 0.46), "pesante": Color(0.92, 0.30, 0.25), "risveglio": Color(1.0, 0.85, 0.35)}
const NOMI_RUOLO := {"accumulo": "Colpo base", "medio": "Scarico", "potente": "Colpo finale", "interr": "Interruzione", "scatto": "Scatto", "pot": "Potenziamento", "aura": "Aura", "gen": "Generatore", "pesante": "Scarico pesante", "risveglio": "Risveglio"}
const BORDO := 14.0                          # quanto stanno staccati i riquadri dal bordo dello schermo


## Ruolo di una tecnica per l'interfaccia (la pietra colorata sotto il tasto, la riga nella finestra Abilità).
static func ruolo_di(sk: Dictionary) -> String:
	if sk.get("interrupt", false):
		return "interr"
	if sk.get("scatto", false):
		return "scatto"
	if sk.get("aura", false):
		return "aura"
	if sk.get("risveglio", false):
		return "risveglio"
	if sk.get("potenziamento", false):
		return "pot"
	# kit a generatore e scarichi (Ombra): chi spende risorsa per dare Punti genera, chi costa Punti scarica
	var ruolo := String(sk.get("ruolo", ""))
	if ruolo == "accumulo" and sk.has("cost") and sk.has("pts"):
		return "gen"
	if ruolo == "potente" and sk.has("ptsCost"):
		return "pesante"
	return ruolo


var gioco                                    # Gioco (non tipizzato per evitare il riferimento circolare)
var radice: Control
var targhette: Targhette
var quadro: QuadroIo
var quadro_b: QuadroNemico                   # il bersaglio
var quadro_boss: QuadroNemico
var bott_invita: Button
var gruppo: QuadriGruppo
var barra: BarraRapida
var tasti: Array = []
var minimappa: Minimappa
var riq_prova: RiquadroProva
var riq_chat: RiquadroChat
var chat: RichTextLabel
var scrivi: LineEdit
var menu: MenuRapido
var momenti: Momenti
var riq_invito: Control
var finestre: Finestre
var passi: PrimiPassi                        # per chi comincia da zero
var _zona := ""                              # dove si è
var _zona_nuova := ""
var _zona_t := 0.0
var _viste := {}                             # luogo → quando il suo nome è comparso l'ultima volta
var _caduto := false
var _misura := Vector2.ZERO


func _ready() -> void:
	radice = Control.new()
	radice.set_anchors_preset(Control.PRESET_FULL_RECT)
	radice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	radice.theme = Stile.tema()
	add_child(radice)
	momenti = Momenti.new()
	momenti.gioco = gioco

	targhette = _metti(Targhette.new())
	radice.add_child(momenti.dietro)         # il rosso ai bordi e la caduta: dietro ai riquadri, così si può ancora scrivere
	quadro = _metti(QuadroIo.new())
	gruppo = _metti(QuadriGruppo.new())
	quadro_boss = _metti(QuadroNemico.new(true))
	quadro_b = _metti(QuadroNemico.new())
	bott_invita = Stile.pulsante("Invita nel gruppo", "Piccolo", func() -> void:
		if gioco.bersaglio != null:
			Rete.manda({"t": "pinv", "id": gioco.bersaglio.id}))
	quadro_b.pulsanti.add_child(bott_invita)
	minimappa = _metti(Minimappa.new())
	riq_prova = _metti(RiquadroProva.new())
	barra = _metti(BarraRapida.new())
	tasti = barra.tasti
	riq_chat = _metti(RiquadroChat.new())
	chat = riq_chat.testo
	scrivi = riq_chat.scrivi
	scrivi.text_submitted.connect(_manda_chat)
	menu = MenuRapido.new()
	radice.add_child(momenti.mezzo)
	passi = _metti(PrimiPassi.new())
	finestre = _metti(Finestre.new())
	radice.add_child(momenti)
	riq_invito = momenti.domanda
	get_viewport().gui_focus_changed.connect(_solo_campi)
	radice.resized.connect(_disponi)
	_disponi()


func _metti(c: Control) -> Control:
	c.set("gioco", gioco)
	radice.add_child(c)
	return c


## Nel gioco la tastiera serve a giocare: solo un campo di testo la può tenere (un pulsante premuto col mouse la prenderebbe,
## e Spazio e Invio lo premerebbero di nuovo).
## Un pulsante la lascia solo quando si alza il dito: se la perde mentre è premuto, Godot annulla il clic e `pressed` non parte.
func _solo_campi(c: Control) -> void:
	if c == null or not radice.is_ancestor_of(c) or c is LineEdit or c is TextEdit:
		return
	if c is BaseButton and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		c.button_up.connect(func() -> void:
			if c.has_focus():
				c.release_focus(), CONNECT_ONE_SHOT)
	else:
		c.release_focus.call_deferred()


## Da chiamare quando si sa chi gioca (gioco.gd, sotto il velo): il ritratto e il menu dipendono da chi si è.
func presenta() -> void:
	if quadro.medaglione != null and gioco.me != null:
		quadro.ritratto(gioco.me.info)
	if menu.get_parent() == null:
		menu.gioco = gioco
		radice.add_child(menu)
		radice.move_child(menu, riq_chat.get_index() + 1)
		_disponi()


## I posti, a ogni cambio di misura della finestra: con lo schermo stretto (o l'interfaccia ingrandita) la chat e il menu
## salgono sopra la barra.
func _disponi() -> void:
	var s := radice.size
	_misura = s
	quadro.position = Vector2(BORDO, 10)
	gruppo.position = Vector2(BORDO + 6.0, 204)
	minimappa.position = Vector2(s.x - Minimappa.LATO - Minimappa.ANELLO - BORDO, BORDO + Minimappa.ANELLO)
	var libero := s.x * 0.5 - BarraRapida.LARGA * 0.5 - 11.0 - BORDO - 20.0
	var stretto := libero < 350.0
	riq_chat.larga(clampf(libero, 380.0, 470.0) if stretto else clampf(libero, 350.0, 470.0))
	riq_chat.position = Vector2(BORDO + 8.0, s.y - riq_chat.size.y - (102.0 if stretto else 8.0))
	menu.position = Vector2(s.x - menu.size.x - BORDO, s.y - menu.size.y - (102.0 if stretto else BORDO))
	momenti.stretto = stretto
	gruppo.add_theme_constant_override("separation", 2 if stretto else 6)


## I posti occupati dai riquadri fissi, com'è in questo momento: i nomi sopra le teste ci svaniscono sotto, sennò si leggevano
## due scritte una sull'altra.
func coperti() -> Array:
	var r: Array = [Rect2(quadro.position, Vector2(quadro.size.x, 124.0)), barra.get_rect(), menu.get_rect(),
			Rect2(minimappa.position - Vector2.ONE * Minimappa.ANELLO, Vector2(Minimappa.LATO + Minimappa.ANELLO * 2.0, minimappa.fondo() + Minimappa.ANELLO))]
	for c: Control in [quadro_b, quadro_boss, riq_prova, gioco.contatore, passi]:
		if c != null and c.is_visible_in_tree():
			r.append(c.get_rect())
	if gioco.missioni != null and gioco.missioni.elenco.is_visible_in_tree() and gioco.missioni.elenco.modulate.a > 0.5:
		r.append(gioco.missioni.elenco.scritto())
	if riq_chat.testo.modulate.a > 0.4:
		r.append(riq_chat.scritto())
	return r


# ------------------------------------------------------------------ chat, avvisi, numeri
func chat_attiva() -> bool:
	return riq_chat.attiva()


func apri_chat() -> void:
	riq_chat.apri()


func _manda_chat(testo: String) -> void:
	scrivi.text = ""
	riq_chat.chiudi()
	var t := testo.strip_edges()
	if t.to_lower().begins_with("/segnala"):
		# il difetto lo scrive chi gioca; quello che il gioco sa di sé (fotogrammi, qualità, schermo, scheda video) lo aggiungiamo noi: server/world.js, `segnala`
		Rete.manda({"t": "segnala", "m": t.substr(8).strip_edges(), "info": Salute.unica.info() if Salute.unica != null else {}})
		return
	if not t.is_empty():
		Rete.manda({"t": "chat", "m": t})


func riga_chat(testo: String, colore := Color(0.9, 0.9, 0.85)) -> void:
	chat.append_text("[color=#%s]%s[/color]\n" % [colore.lerp(Color.WHITE, 0.16).to_html(false), testo.replace("[", "[lb]")])


## Riga di chat con la piccola icona dell'oggetto davanti (bottino, ricompense).
func riga_chat_oggetto(testo: String, colore: Color, id: String, rar: int, up := 0) -> void:
	if id == "tael" or Dati.ITEMS.has(id):
		chat.add_image(IconeOggetti.texture(chat, id, rar, up, 22), 22, 22)
		chat.append_text(" ")
	riga_chat(testo, colore)


## I tael raccolti uno dietro l'altro stanno in una riga sola che cresce: un branco che cade a catena riempiva la chat di righe uguali.
var _tael := {"v": 0, "fino": -1.0, "righe": -1}
func riga_tael(quanti: int) -> void:
	var ora: float = gioco.ora()
	var righe := chat.get_paragraph_count()
	if ora < float(_tael.fino) and righe == int(_tael.righe) and righe >= 2:
		_tael.v += quanti
		chat.remove_paragraph(righe - 2)          # l'ultima è quella vuota dopo l'a capo
	else:
		_tael.v = quanti
	riga_chat("Hai ottenuto %s tael." % Pezzi.migliaia(int(_tael.v)), Color(1.0, 0.85, 0.4))
	_tael.righe = chat.get_paragraph_count()
	_tael.fino = ora + 4000.0


func avvisa(testo: String, errore := false) -> void:
	if errore:
		momenti.errore(testo)
	else:
		momenti.annuncia(testo)


func numero(pos: Vector3, testo: String, colore: Color, grande := 1.0, chi := "", tanti := "") -> void:
	targhette.numero(pos, testo, colore, grande, chi, tanti)


## Il totale di una catena di scoppi (mano.gd).
func somma(pos: Vector3, danno: int, quanti: int, colore: Color) -> void:
	targhette.somma(pos, danno, quanti, colore)


func invito(da: String) -> void:
	momenti.chiedi("%s ti invita nel suo gruppo" % da, func() -> void: Rete.manda({"t": "preply", "ok": true}), func() -> void: Rete.manda({"t": "preply", "ok": false}), 30.0, "gruppo")


## Il nome del luogo in grande (lo si usa da soli nelle prove; di solito ci pensa `_guarda_zona`).
func momento_zona(nome: String) -> void:
	momenti.zona(nome, _riga_zona(nome), true)


# ------------------------------------------------------------------ aggiornamento
## A ogni messaggio del server sul proprio stato.
func aggiorna_io(io: Dictionary, nome: String) -> void:
	if io.is_empty():
		return
	quadro.aggiorna(io, nome)
	barra.imposta(gioco.barra(), io)
	barra.conta(gioco.inv.get("inv", []))
	if menu.get_parent() != null:
		menu.aggiorna(io)
	finestre.aggiorna()


func _process(dt: float) -> void:
	if gioco == null or gioco.me == null:
		return
	if radice.size != _misura:
		_disponi()
	var ora: float = gioco.ora()
	var b: Entita = gioco.bersaglio if is_instance_valid(gioco.bersaglio) else null
	_marchi(dt, b)
	_riquadri(b)
	gruppo.aggiorna()
	riq_chat.comincia(gruppo.position.y + gruppo.size.y + 4.0 if gruppo.visible else 0.0)
	riq_prova.aggiorna()
	minimappa.zitta = riq_prova.visible      # il nome della Prova lo dice già il suo riquadro
	riq_prova.position = Vector2(radice.size.x - RiquadroProva.LARGA - BORDO, minimappa.position.y + minimappa.fondo() + 6.0)
	_tasti(ora, b)
	barra.aggiorna_lancio(ora)
	minimappa.aggiorna()
	_guarda_zona(dt)
	var giu := int(gioco.io.get("dead", 0)) == 1
	if giu and not _caduto:
		Finestra.chiudi_tutte()
	_caduto = giu
	momenti.morte(giu)
	if momenti.domanda.visible and momenti.genere == "gruppo" and not gioco.gruppo.is_empty():
		momenti.ritira("gruppo")


## Ombra: i Marchi incisi sul bersaglio fanno da punti. Scadono da soli (il server manda quanto manca).
func _marchi(dt: float, b: Entita) -> void:
	for id in gioco.marchi_miei.keys():
		gioco.marchi_miei[id].resto = float(gioco.marchi_miei[id].resto) - dt
		if float(gioco.marchi_miei[id].resto) <= 0.0:
			gioco.marchi_miei.erase(id)
	if Dati.CLASSES.get(String(gioco.classe), {}).has("marchi"):
		quadro.punti(int(gioco.marchi_miei.get(b.id, {}).get("n", 0)) if b != null else 0)


## Bersaglio e boss: se si guarda il boss basta il suo riquadro, altrimenti il bersaglio sta sotto.
func _riquadri(b: Entita) -> void:
	var s: Dictionary = gioco.altolivello.boss_vicino() if gioco.altolivello != null else {}
	var eb: Entita = gioco.ents.get(int(s.get("id", 0))) if not s.is_empty() else null
	quadro_boss.metti(eb, s)
	quadro_b.metti(b if b == null or b != eb else null)
	var x := radice.size.x * 0.5
	var y := 12.0
	# con lo schermo stretto il centro si sposta verso destra: a sinistra c'è il proprio riquadro
	var sx := quadro.position.x + 408.0
	if quadro_boss.visible:
		# e la barra del boss finisce prima della minimappa, col posto per l'invito a interrompere che le sta accanto
		var fine := minimappa.position.x - Minimappa.ANELLO - 116.0
		quadro_boss.larga = roundf(clampf(fine - maxf(sx, x - QuadroNemico.LARGA_BOSS * 0.5), QuadroNemico.LARGA, QuadroNemico.LARGA_BOSS))
		quadro_boss.position = Vector2(roundf(maxf(sx, x - quadro_boss.larga * 0.5)), y)
		y += quadro_boss.size.y + 8.0
	if quadro_b.visible:
		quadro_b.position = Vector2(roundf(maxf(sx, x - quadro_b.larga * 0.5)), y)
		y += quadro_b.size.y + 4.0
		if b != null and b.tipo == "p":
			# «Invita» solo per chi non è già un compagno, e solo se posso invitare (senza gruppo, o capogruppo con posto)
			var g: Dictionary = gioco.gruppo
			var posso: bool = g.is_empty() or (int(g.get("leader", 0)) == gioco.mio_id and g.get("members", []).size() < 5)
			bott_invita.visible = String(b.info.get("kd", "")) == gioco.regno and not gioco.compagno(b) and posso
		else:
			bott_invita.visible = false
	momenti.sotto = y


## Ricariche e tasti da premere adesso: l'Interruzione quando il bersaglio lancia; il finale con la Risonanza, l'Occasione o quando la Via dice che è il
## momento (`_e_il_momento`); col Risveglio acceso i colpi base si vestono d'oro.
func _tasti(ora: float, b: Entita) -> void:
	var lancia: bool = b != null and float(gioco.lanci_nemici.get(b.id, {}).get("fine", 0.0)) > ora
	var finale := false
	var risveglio := false
	for bf in gioco.io.get("buffs", []):
		var id := String(bf.b)
		if Dati.BUFFS.get(id, {}).has("risveglio"):
			risveglio = true
		if id == "risonanza" or id == "occasione":
			finale = true
	var pieno: bool = b != null and int(gioco.marchi_miei.get(b.id, {}).get("n", 0)) >= 5
	finale = finale or _e_il_momento(b)
	var quanto: int = gioco.mano.preparato(b)
	for t: BarraRapida.Tasto in tasti:
		t.tempo(int(ora), gioco.ricariche, gioco.gcd_fine, gioco.gcd_durata)
		var brucia: bool = t.tecnica != "" and gioco.mano.accende(t.tecnica)
		if t.finale:
			t.pronto = int(Dati.gioco.MANO.pieno) if brucia else quanto
		t.segnala((t.ruolo == "interr" and lancia) or (finale and (t.ruolo == "potente" or t.pts_costo > 0)) or (t.esplode and pieno), risveglio, brucia)


## La Via dice quando il colpo finale rende di più: cinque punti raccolti, il bersaglio maturo, l'esercito al completo, le frecce tutte fuori.
func _e_il_momento(b: Entita) -> bool:
	var io: Dictionary = gioco.io
	match String(io.get("via", "")) if io.get("via") != null else "":
		"fulmine", "montagna", "salasso":
			return int(io.get("pts", 0)) >= 5
		"messe":
			return b != null and b.get_node_or_null("maturo") != null
		"ossario":
			var s := Servi.di(gioco.me)
			return s != null and s.quanti() >= 5
		"arco":
			var n := 0
			for id in gioco.marchi_miei:
				n += int(gioco.marchi_miei[id].n)
			return n >= 8
	return false


# ------------------------------------------------------------------ dove si è
## Il nome del luogo compare in grande quando ci si entra davvero (non sfiorandone il bordo) e non di continuo.
func _guarda_zona(dt: float) -> void:
	var z: String = gioco.nome_zona().split(" — ")[0]
	if z != _zona_nuova:
		_zona_nuova = z
		_zona_t = 0.0
		return
	_zona_t += dt
	if z == _zona or _zona_t < 0.7:
		return
	var prima := _zona
	_zona = z
	var ora: float = gioco.ora()
	var recente: bool = _viste.has(z) and ora - float(_viste[z]) < 90000.0
	if prima != "" and not _viste.has(z) and Suoni.che_musica() == "" and gioco.regia != null and gioco.regia.boss == 0:
		Suoni.momento("momento_luogo")       # la prima volta che ci si arriva, se non c'è già altra musica
	_viste[z] = ora
	if prima != "" and not recente:          # il primo luogo l'ha già detto il velo del caricamento
		momento_zona(z)


func _riga_zona(nome: String) -> String:
	for kid: String in Dati.KINGDOMS:
		if String(Dati.KINGDOMS[kid].villageName) == nome:
			return String(Dati.KINGDOMS[kid].name)
		if String(MappaGrande.ANELLI.get(kid, "")) == nome:
			return "Livelli 1 - 8"
	for id: String in Dati.gioco.get("MAPPE", {}):
		var m: Dictionary = Dati.gioco.MAPPE[id]
		if String(m.nome) == nome:
			return "Livelli %d - %d" % [int(m.liv[0]), int(m.liv[1])] if m.get("liv") is Array else "Qui i tre regni si sfidano"
	return String({"Terre di Confine": "Livelli 8 - 18", "Altopiano delle Spade Spezzate": "Livelli 17 - 28"}.get(nome, ""))
