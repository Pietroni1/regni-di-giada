class_name PannelloAiuto
extends Finestra
## L'aiuto (H): argomenti a sinistra, testo a destra. Nei testi `{azione}` diventa il tasto vero (e segue le scelte di chi
## gioca), *parola* si accende d'oro, `<ruolo>` mette la pietra colorata di quel tipo di tecnica (vedi Hud.RUOLI).

const PAGINE := [
	["Muoversi", "cavallo", [
		["Camminare", "{avanti} {sinistra} {indietro} {destra}, oppure un clic sul terreno. {autocorsa} fa correre da soli: si smette con {avanti}, {indietro}, un clic o Esc."],
		["Guardarsi attorno", "Trascina col tasto destro del mouse. {ruota_sx} e {ruota_dx} girano la visuale, la rotella avvicina e allontana."],
		["A cavallo", "{cavalcatura} per salire e scendere. Il puledro si compra dallo stalliere dal livello 10: corre più di te, cresce combattendo al tuo fianco e ha quattro tecniche sue, che in sella prendono il posto della barra."],
		["Raccogliere", "{interagisci} raccoglie il bottino a terra lì vicino; un clic su un oggetto, o sulla sua lanterna, ti ci porta. Più la lanterna è ricca e sta in alto, più è raro quello che tiene; se è ancora chiusa, per qualche istante è di qualcun altro."],
		["Fermarsi a un fuoco", "Accanto a un fuoco, fuori dal combattimento, vita e Mana tornano in fretta. Dopo qualche secondo sei *Ben riposato*: più esperienza per venti minuti. Un clic sul fuoco lo sceglie come posto dove rinascere."],
	]],
	["Combattere", "colpo", [
		["Il bersaglio", "Un clic su un nemico, oppure {bersaglio} ({bersaglio_prec} per il precedente). {attacca} comincia l'attacco, che continua anche mentre cammini."],
		["Pochi tasti, ognuno col suo mestiere", "<accumulo> *Colpi base*: sempre pronti, uno per un nemico solo e uno per i gruppi.\n<potente> *Colpo finale*: scarica quello che hai accumulato.\n<interr> *Interruzione*: quando sul nemico corre la barra arancione, spezza il suo lancio e lo stordisce.\n<scatto> *Scatto*: ti porta addosso al bersaglio, o via da lui.\n<aura> *Aura*, dal livello 8: si accende una volta e resta accesa.\n<risveglio> *Risveglio*, dal livello 12: per 12 secondi i colpi base cambiano forma e colpiscono di più."],
		["La Cadenza: premi quando il colpo arriva", "È la regola che conta di più. Le zampe attorno al nemico si chiudono, la ruota sui tasti finisce il giro e i tasti si accendono: lì si preme la prossima tecnica, una qualunque. *A tempo* parte subito, legata a quella di prima; se sei *preciso* è anche più spesso critica. Chi preme troppo presto *inciampa*: il colpo dopo arriva tardi e debole, la Cadenza si spezza e lo Slancio se ne va. Premere con calma, dopo, non costa niente: ma non si guadagna."],
		["I varchi: quale tecnica, e quando", "Ogni tecnica premia una situazione più delle altre: il nemico che carica un colpo, quello rimasto stordito, quello quasi finito, il branco stretto, tu che arrivi di scatto o che hai appena preso una botta. Quando c'è, il suo tasto si accende: presa a tempo lì vale di più, e il colpo passa il nemico da parte a parte. Un colpo base dà un punto in più, un colpo finale fa il 25% in più e ti lascia due punti, una mossa di Via torna prima. Nella descrizione di ogni tecnica c'è scritto il suo varco. Non è un ordine da imparare: si guarda il nemico."],
		["La serie di colpi e la chiusa", "Ogni tecnica a tempo tende un filo di luce attorno al nemico, due se è nel suo varco. Il *colpo finale* a tempo li stringe tutti e li fa sbocciare in un loto d'oro: un petalo per filo, fino a cinque, e per ogni petalo il 5% di danni in più. Sopra la tua testa c'è quante ne hai prese di fila."],
		["Accumulare e scaricare", "Il colpo base su un nemico solo dà un punto: sono i segni sotto la tua barra. Il colpo finale li spende tutti, e per ognuno fa il 9% di danni in più."],
		["Risonanza", "Se il colpo base ad area prende tre nemici o più, il prossimo colpo finale li prende tutti. Il suo tasto lampeggia."],
		["Occasione", "Il colpo finale lampeggia anche quando è gratuito e vale come a punti pieni: capita ogni tanto con un colpo base, più spesso se è a tempo, sempre dopo aver interrotto un lancio e ogni cinque nemici abbattuti di fila."],
		["Slancio e Serie", "Ogni colpo a tempo accende una tacca di *Slancio* attorno al tuo ritratto, uno preciso due, fino a cinque: più risorsa, colpi più rapidi, passo più svelto. Abbattendo un nemico entro 7 secondi dal precedente cominci una *Serie*: corri sempre più veloce e ogni caduto accorcia di 2 secondi la ricarica dello scatto."],
		["Il contrattempo", "Quando un nemico carica un colpo le zampe diventano d'argento e si chiudono con lui. L'*Interruzione* data nell'ultimo istante, quando brillano, non lo ferma soltanto: glielo rivolta contro, ti riempie lo Slancio e torna pronta in metà tempo. Ma chi aspetta troppo la prende in pieno: una zona che si apre a terra fa *barcollare* e spezza la Cadenza."],
		["Postura", "Élite e boss hanno una seconda barra, dorata. I colpi finali la abbassano di più; quando finisce, il nemico resta stordito e fragile."],
		["Tecnica Suprema", "{suprema}, dal livello 15. Si ricarica in 30 secondi, e ogni colpo finale ne toglie 2."],
		["Quanto fai male", "{contatore} mostra i danni di chi combatte vicino a te e le tue tecniche più pesanti."],
	]],
	["Le classi", "classe", []],                        # la compone `_classi`: la propria per prima
	["Crescere", "coppa", [
		["Missioni", "«!» sopra un abitante: ha una missione per te. «?»: puoi consegnargliene una. Le missioni aperte stanno a destra, sotto la minimappa, e il rombo d'oro sulla mappa indica dove andare. La Scrivana Mei affida ogni giorno tre o quattro incarichi adatti al tuo livello."],
		["Attributi e tecniche", "A ogni livello arrivano punti da dare: gli attributi nella finestra del personaggio ({personaggio}), le tecniche in quella delle abilità ({abilita}). Ai livelli 5, 10, 15 e 20 di una tecnica cambia anche il suo effetto."],
		["La Via", "Al livello 5 scegli una delle due Vie della tua classe: un colpo finale nuovo e una maestria che premia il tuo modo di combattere. La scelta è per sempre."],
		["Armi e armature", "Passando su un oggetto vedi se è meglio (▲) o peggio (▼) di quello che indossi. Nella borsa, una freccia verde segna i pezzi migliori dei tuoi e un velo rosso quelli che non puoi portare."],
		["Il fabbro", "Potenzia armi e armature fino a +15. Fino a +3 non si rischia niente; dopo, se va male, il pezzo si rompe, a meno di proteggerlo con un Sigillo del Fabbro."],
		["Gemme e pergamene", "Lasciale cadere sull'arma o sull'armatura. Tre gemme uguali si fondono in una più grande col clic destro."],
	]],
	["Il mondo", "bussola", [
		["Giorno e notte", "Il mondo ha un'ora sola per tutti: un giorno dura 48 minuti. Il tempo cambia zona per zona. Ora e tempo sono sotto la minimappa; dalle impostazioni puoi tenere sempre giorno o sempre notte."],
		["Gli abitanti", "Un clic per parlare: mercanti, fabbro, stalliere, la Cassiera del deposito, il Custode delle Prove, la Viandante che porta nelle terre lontane."],
		["Il santuario", "Al Santuario delle Cento Campanelle un'offerta all'altare porta più tael e più bottino per mezz'ora."],
		["Il tempio", "Al Tempio dei Giuramenti Infranti accendi i tre bracieri prima che si spengano, e affronta chi si desta."],
		["I grandi nemici", "Cinque boss si aggirano nel mondo, ognuno circa una volta all'ora. Dove e quando lo dicono la mappa ({mappa}) e le imprese ({imprese}). Il premio va a tutti quelli che combattono."],
		["Se cadi", "Puoi rialzarti sul posto, al villaggio o al fuoco che hai scelto. I favori dei luoghi si perdono."],
	]],
	["Insieme", "amici", [
		["Gruppo", "Un clic su un giocatore del tuo regno e poi «Invita», oppure /invita nome in chat. Esperienza e tael si dividono, i pezzi delle classi vanno a turno."],
		["Parlare", "{chat} apre la chat. !testo grida al regno, #testo parla al gruppo, /s nome testo sussurra, /r risponde."],
		["Prove del Sigillo", "Dal livello 20, da soli o fino a cinque: una corsa a tempo dentro la Cripta, la Forgia o il Giardino. Finendo in tempo il Sigillo sale, e con lui nemici e premi. Le strade cambiano ogni settimana."],
		["L'Arena", "L'Araldo porta all'Arena del Loto Cremisi, dove ci si affronta senza perdere niente. I punti diventano onore da spendere, e la classifica ricomincia ogni settimana."],
		["Scambiare", "Un clic su un giocatore e poi «Scambia»: l'affare si chiude solo quando confermate tutti e due, e ogni ritocco azzera le conferme."],
		["Deposito", "La Cassiera Zhou custodisce 48 caselle, le stesse per tutti i tuoi personaggi."],
		["Amici", "{amici} mostra chi è in linea e dove. Maiusc e clic su un oggetto della borsa lo mostra in chat."],
	]],
	["I tasti", "tastiera", []],                         # la compone `_tasti`
]

const CLASSI := {
	"lama": "Squarcio e Fendente Rotante danno Ira e Impeto, il colpo finale li scarica. La Carica Fulminea ti porta davanti al nemico, spezza il suo lancio e ti dà altra Ira. È la classe più diretta: con la Via della Montagna regge i colpi per tutto il gruppo.",
	"ombra": "Assassino a Marchi. Il Colpo Rapido incide un Marchio sul nemico (fino a cinque, li vedi girargli attorno), il Passo d'Ombra ti porta alle sue spalle in Agguato. L'Esecuzione li fa esplodere tutti insieme: +60% per ogni Marchio, e se il nemico cade hai indietro Energia e scatto. Sui gruppi marchia tutti col Ventaglio: poi salteranno a catena.",
	"monaco": "Pugno di Ferro e Calcio della Gru danno Chi e Sfere, il colpo finale le scarica. Il Calcio Volante ti porta sul nemico. La Via del Pugno di Ferro premia chi alterna i colpi, quella del Loto ti cura a ogni colpo finale.",
	"mistico": "Dardo di Luce e Sfera Celeste si lanciano anche camminando e danno Cariche celesti; il colpo finale è istantaneo. Il Passo di Luce ti porta dieci metri dove stai guardando. Con la Via della Benedizione il colpo finale cura, e i colpi base curano chi sta peggio.",
}

var gioco
var _voci: VBoxContainer
var _pagina: Stile.Scorri


func _init() -> void:
	super("aiuto", "Comandi e aiuto", "aiuto", 860, "aiuto")
	posto = Vector2(0.5, 0.35)


func costruisci() -> void:
	var h := Stile.riga(18)
	corpo.add_child(h)
	_voci = Stile.colonna(6)
	_voci.custom_minimum_size.x = 186
	h.add_child(_voci)
	var g := ButtonGroup.new()
	for i in range(PAGINE.size()):
		var b := Stile.pulsante("", "Voce", func() -> void: _mostra(i))
		b.toggle_mode = true
		b.button_group = g
		b.button_pressed = i == 0
		b.custom_minimum_size.y = 42
		_voci.add_child(b)
		var r := Stile.riga(11)
		r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		r.offset_left = 12
		b.add_child(r)
		var e := Emblemi.Vista.new(String(PAGINE[i][1]), 23)
		e.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r.add_child(e)
		var l := Stile.scritta(String(PAGINE[i][0]), 19, Stile.TESTO)
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r.add_child(l)
	_pagina = Stile.Scorri.new(9)
	_pagina.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(_pagina)
	aperta.connect(func() -> void:
		if _pagina.dentro.get_child_count() == 0:
			_mostra(0)
		_alta())
	get_viewport().size_changed.connect(_alta)


## La pagina è sempre alta uguale: cambiando argomento la finestra non balla.
func _alta() -> void:
	if visible:
		_pagina.custom_minimum_size.y = minf(540.0, _area().size.y - 96.0)
		_pagina.alta = _pagina.custom_minimum_size.y


func _mostra(i: int) -> void:
	Finestre.svuota(_pagina.dentro)
	_pagina.scroll_vertical = 0
	match String(PAGINE[i][0]):
		"Le classi": _classi()
		"I tasti": _tasti()
		_:
			for p in PAGINE[i][2]:
				_paragrafo(String(p[0]), String(p[1]))
	_alta.call_deferred()


func _paragrafo(nome: String, cosa: String, colore := Stile.ORO) -> void:
	_pagina.dentro.add_child(Pezzi.capitolo(nome, colore))
	_pagina.dentro.add_child(_ricco(cosa))


static func _ricco(cosa: String) -> RichTextLabel:
	var l := RichTextLabel.new()
	l.bbcode_enabled = true
	l.fit_content = true
	l.scroll_active = false
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_font_size_override("normal_font_size", 17)
	l.add_theme_color_override("default_color", Stile.TESTO_2.lerp(Stile.TESTO, 0.35))
	l.add_theme_constant_override("line_separation", 3)
	var t := cosa
	for r in Hud.RUOLI:
		t = t.replace("<%s>" % r, "[color=#%s]◆[/color]" % (Hud.RUOLI[r] as Color).lerp(Color.WHITE, 0.15).to_html(false))
	var re := RegEx.create_from_string("\\*(.+?)\\*")
	t = re.sub(t, "[color=#ffe7b0]$1[/color]", true)
	re = RegEx.create_from_string("\\{([a-z_0-9]+)\\}")
	t = re.sub(t, "[color=#a8f5d8]{$1}[/color]", true)
	Tasti.registra(l, t)
	return l


## Le quattro classi, la propria per prima, con le loro Vie.
func _classi() -> void:
	var ordine: Array = Dati.CLASSES.keys()
	if ordine.has(gioco.classe):
		ordine.erase(gioco.classe)
		ordine.push_front(gioco.classe)
	for c in ordine:
		var d: Dictionary = Dati.CLASSES[c]
		var col := Stile.classe(String(c)).lerp(Color.WHITE, 0.25)
		var h := Pezzi.capitolo(String(d.name) + ("  (la tua)" if c == gioco.classe else ""), col, 21)
		h.add_child(Pezzi.Tondo.new(String(c), 36.0, Stile.classe(String(c))))
		h.move_child(h.get_child(-1), 0)
		_pagina.dentro.add_child(h)
		_pagina.dentro.add_child(_ricco(String(CLASSI.get(c, d.desc))))
		for v in d.get("vie", []):
			var via: Dictionary = Dati.VIE[v]
			_pagina.dentro.add_child(_ricco("*%s* (%s). %s" % [via.name, String(via.role).to_lower(), String(via.desc)]))


## Tutti i comandi in due colonne.
func _tasti() -> void:
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 26)
	g.add_theme_constant_override("v_separation", 5)
	for a in Tasti.AZIONI:
		var id := String(a[0])
		if id.begins_with("barra_"):
			continue
		var r := Stile.riga(10)
		r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var n := Stile.una_riga(String(a[1]), 16, Stile.TESTO_2)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		n.clip_text = true
		n.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		r.add_child(n)
		var t := Stile.una_riga("", 16, Color(0.66, 0.96, 0.85))
		Tasti.registra(t, "{%s}" % id)
		r.add_child(t)
		g.add_child(r)
	_pagina.dentro.add_child(_ricco("I tasti {barra_1} … {barra_10} usano la barra rapida: ci si trascinano sopra tecniche e pozioni, il clic destro la svuota. Ogni comando può avere due tasti, anche con Maiusc, Ctrl e Alt o coi tasti laterali del mouse."))
	_pagina.dentro.add_child(g)
	var b := Stile.pulsante("Cambia i tasti", "", func() -> void: gioco.sociale.apri_chiudi("tasti"))
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_pagina.dentro.add_child(b)
