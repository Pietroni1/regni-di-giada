class_name Finestre
extends Control
## Il posto di tutte le finestre del gioco. Ognuna sta nel suo file ed estende `Finestra`; qui si creano, si aprono quando il
## server lo dice, e sta ciò che hanno in comune: la casella scelta nella borsa e che cosa fa un clic su un oggetto.
##   borsa.gd · scheda_personaggio.gd · libro_tecniche.gd · bottega.gd · fucina.gd · custode.gd · stalla.gd · colloquio.gd
##   menu_gioco.gd · pannello_impostazioni.gd · pannello_aiuto.gd  (più missioni, imprese, viaggi, amici… che si aggiungono da sé)
## Ogni azione è un messaggio al server (`use`, `mv`, `stat`, `skup`, `via`, `qb`, `buy`, `sell`, `up`): qui si mostra soltanto.

var gioco
var inventario: Borsa
var personaggio: SchedaPersonaggio
var abilita: LibroTecniche
var negozio: Bottega
var fabbro: Fucina
var dialogo: Colloquio
var prove: CustodeProve
var scuderia: Stalla
var menu: MenuGioco
var impostazioni: PannelloImpostazioni
var aiuto: PannelloAiuto
var provatutto: PannelloProva
var guardaroba: FinestraGuardaroba
var scelta := -1                              # la casella scelta nella borsa
var tecnica_scelta := ""
var negozio_png: int:                         # con chi si sta commerciando (0 = nessuno)
	get:
		return negozio.png if negozio != null and negozio.visible else 0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Oggetti.gioco = gioco
	inventario = aggiungi(Borsa.new())
	personaggio = aggiungi(SchedaPersonaggio.new())
	abilita = aggiungi(LibroTecniche.new())
	negozio = aggiungi(Bottega.new())
	fabbro = aggiungi(Fucina.new())
	dialogo = aggiungi(Colloquio.new())
	prove = aggiungi(CustodeProve.new())
	gioco.registro = aggiungi(RegistroTre.new())
	scuderia = aggiungi(Stalla.new())
	menu = aggiungi(MenuGioco.new())
	impostazioni = aggiungi(PannelloImpostazioni.new())
	aiuto = aggiungi(PannelloAiuto.new())
	provatutto = aggiungi(PannelloProva.new())
	guardaroba = aggiungi(FinestraGuardaroba.new())
	Rete.su("shop", func(m: Dictionary) -> void: servizio(m, "Alla bottega", negozio, func() -> void:
		negozio.mostra(m)
		_accanto(negozio)))
	Rete.su("smith", func(m: Dictionary) -> void: servizio(m, "Alla fucina", fabbro, func() -> void:
		fabbro.mostra(m)
		_accanto(fabbro)))
	Rete.su("smith_res", func(m: Dictionary) -> void:
		fabbro.esito(m)
		aggiorna())
	Rete.su("dialog", func(m: Dictionary) -> void: dialogo.mostra(m))
	Rete.su("stable", func(m: Dictionary) -> void: servizio(m, "Alla scuderia", scuderia, scuderia.mostra.bind(m)))
	Rete.su("trial", func(m: Dictionary) -> void: servizio(m, "Alle Prove", prove, prove.mostra.bind(m)))
	Rete.su("applied", func(m: Dictionary) -> void: gioco.hud.avvisa(String(m.get("m", ""))))


## Mette qui una finestra e le fa costruire il contenuto (`costruisci`, se ce l'ha).
func aggiungi(f: Finestra) -> Finestra:
	f.set("gioco", gioco)
	f.set("fin", self)
	add_child(f)
	if f.has_method("costruisci"):
		f.call("costruisci")
	return f


## Con un mercante o il fabbro si apre anche la borsa.
func _accanto(f: Finestra) -> void:
	inventario.apri()
	f.davanti()
	aggiorna()


## Chi affida missioni ha spesso anche un mestiere (vende, porta via, apre le Prove) e il server manda le due cose insieme. Una
## alla volta: prima il dialogo delle missioni; la finestra del mestiere aspetta e si apre dal pulsante in fondo al dialogo, o
## da sé quando non c'è più niente da accettare o consegnare.
func servizio(m: Dictionary, invito: String, f: Finestra, apri_la: Callable) -> void:
	var c = gioco.missioni.colloquio if gioco.missioni != null else null
	if c != null and c.visible and not f.visible and gioco.missioni._png_dialogo == int(m.get("npc", -1)):
		c.poi(invito, apri_la)
	else:
		apri_la.call()


## Toglie subito quello che c'è in un contenitore (così i nuovi pezzi non si mescolano ai vecchi per un fotogramma).
static func svuota(c: Node) -> void:
	for n in c.get_children():
		c.remove_child(n)
		n.queue_free()


# ------------------------------------------------------------------ aprire e chiudere
func apri_chiudi(quale: String) -> void:
	var f: Finestra = {"inventario": inventario, "personaggio": personaggio, "abilita": abilita, "menu": menu, "impostazioni": impostazioni, "guardaroba": guardaroba, "aiuto": aiuto, "provatutto": provatutto}[quale]
	f.inverti()
	aggiorna()


## Chiude tutto; restituisce true se c'era qualcosa di aperto.
func chiudi_tutto() -> bool:
	return Finestra.chiudi_tutte()


func aggiorna() -> void:
	if gioco == null or gioco.me == null or inventario == null:
		return
	for f in [inventario, personaggio, abilita, negozio, fabbro, scuderia]:
		if f.visible:
			f.aggiorna()
	# quello che si può fare, e quello che un forestiero cerca, dipendono da che cosa c'è nella borsa
	if gioco.raccolta != null and gioco.raccolta.finestra.visible:
		gioco.raccolta.finestra.aggiorna()
	if gioco.mercato != null and gioco.mercato.visible and not gioco.mercato.inventario_uguale():
		gioco.mercato.aggiorna()


# ------------------------------------------------------------------ gli oggetti della borsa
## L'oggetto di una casella della borsa, o null.
func oggetto(i: int) -> Variant:
	var inv: Array = gioco.inv.get("inv", [])
	return inv[i] if i >= 0 and i < inv.size() and inv[i] is Dictionary and Dati.ITEMS.has(String(inv[i].id)) else null


## Che cosa succede col clic destro su una casella della borsa, detto a chi passa col mouse.
func che_fa_il_destro(i: int) -> String:
	var s = oggetto(i)
	if s == null:
		return ""
	var altrove: String = gioco.sociale.verbo_inventario() if gioco.sociale != null else ""
	if gioco.casata != null and gioco.casata.forziere != null and gioco.casata.forziere.visible:
		altrove = "mettilo nel forziere"
	if gioco.mercato != null and gioco.mercato.visible:
		altrove = "mettilo in vendita"
	if altrove != "":
		return "Clic destro: " + altrove
	if negozio.visible:
		return "Clic destro: vendi per %s tael" % Pezzi.migliaia(Oggetti.ricavo(s)) if Oggetti.ricavo(s) > 0 else ""
	match Oggetti.tipo(s):
		"weapon", "head", "body", "feet":
			return "Clic destro: indossa" if Oggetti.impedimento(s) == "" else ""
		"potion": return "Clic destro: bevi"
		"scroll", "dono": return "Clic destro: usa"
		"gem": return "Clic destro: fondi tre uguali"
	return ""


## Quello che si trascina cade su una casella della borsa o dell'equipaggiamento.
func rilascia(d: Dictionary, su: Casella) -> void:
	if String(d.get("da", "")) == "cas":                  # dal forziere della casata
		gioco.casata.da_altrove(d, su)
		return
	if d.has("da"):                                       # arriva dal deposito o da uno scambio
		gioco.sociale.da_altrove(d, su)
		return
	var da_eq := String(d.get("eq", ""))
	var i := int(d.i)
	if da_eq != "":
		if su.spazio == "":
			Rete.manda({"t": "mv", "a": {"k": "e", "i": da_eq}, "b": {"k": "i", "i": su.indice}})
	elif su.spazio != "":
		if Oggetti.tipo(oggetto(i)) in ["gem", "mod"]:
			Rete.manda({"t": "apply", "i": i, "tgt": {"k": "e", "i": su.spazio}})
		else:
			Rete.manda({"t": "mv", "a": {"k": "i", "i": i}, "b": {"k": "e", "i": su.spazio}})
	elif i != su.indice:
		_sposta(i, su.indice)
	scelta = -1
	Suoni.suona("ui_scelta")


## Da una casella all'altra; una gemma o una pergamena del fabbro lasciata su un pezzo gli si applica.
func _sposta(da: int, a: int) -> void:
	if Oggetti.tipo(oggetto(da)) in ["gem", "mod"] and Oggetti.da_indossare(oggetto(a)):
		Rete.manda({"t": "apply", "i": da, "tgt": {"k": "i", "i": a}})
	else:
		Rete.manda({"t": "mv", "a": {"k": "i", "i": da}, "b": {"k": "i", "i": a}})


func clic_borsa(i: int) -> void:
	if Input.is_key_pressed(KEY_SHIFT) and gioco.sociale.link_inventario(i):     # Maiusc+clic: lo mostra in chat
		return
	if fabbro.visible and Oggetti.da_indossare(oggetto(i)):                        # alla fucina un clic lo mette sull'incudine
		scelta = i if scelta != i else -1
	elif scelta >= 0 and scelta != i:
		_sposta(scelta, i)
		scelta = -1
	elif oggetto(i) != null:
		scelta = i if scelta != i else -1
	aggiorna()


func destro_borsa(i: int) -> void:
	var s = oggetto(i)
	if s == null:
		return
	scelta = -1
	if gioco.casata != null and gioco.casata.destro_inventario(i):      # col forziere della casata aperto l'oggetto va lì
		return
	if gioco.mercato != null and gioco.mercato.destro_inventario(i):    # col mercato aperto lo si mette in vendita
		return
	if gioco.sociale.destro_inventario(i):                  # con uno scambio o il deposito aperti l'oggetto va lì
		return
	if negozio.visible and negozio.png != 0:
		Rete.manda({"t": "sell", "npc": negozio.png, "i": i})
		Suoni.suona("moneta", -8.0)
	elif Oggetti.tipo(s) == "gem":
		Rete.manda({"t": "combine", "i": i})
	else:
		Rete.manda({"t": "use", "i": i})


## Toglie un pezzo e lo mette nella prima casella libera.
func togli(spazio: String) -> void:
	var inv: Array = gioco.inv.get("inv", [])
	for i in range(inv.size()):
		if inv[i] == null:
			Rete.manda({"t": "mv", "a": {"k": "e", "i": spazio}, "b": {"k": "i", "i": i}})
			return
	gioco.hud.avvisa("La borsa è piena", true)


# ------------------------------------------------------------------ per il copione delle prove
func _potenzia(sigillo: bool) -> void:
	fabbro.batti(sigillo)
