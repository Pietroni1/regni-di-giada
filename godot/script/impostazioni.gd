extends Node
## Impostazioni del giocatore, salvate in user://impostazioni.cfg (schermo, qualità, volume, visuale, ultimo accesso).

const FILE := "user://impostazioni.cfg"

var schermo_intero := false
var qualita := 2               # 0 bassa, 1 media, 2 alta
var qualita_scelta := false    # l'ha scelta chi gioca: non si tocca più da sola (salute.gd)
var racconta := true           # errori e fotogrammi vanno a chi tiene il server (salute.gd)
var volume := 0.7              # 0..1, su tutto
var volume_musica := 0.6       # 0..1, sotto al generale: canale Musica (suoni.gd)
var volume_ambiente := 0.8     # 0..1, canale Ambiente (vento, pioggia, lago, fuoco…)
var volume_effetti := 0.8      # 0..1, canale Effetti (colpi e tecniche, passi, monete, pulsanti)
var sensibilita := 1.0         # visuale col mouse
var numeri_danno := true
var bottino := 1               # il bottino vola da sé a chi gli passa vicino: 0 a mano, 1 le cose comuni, 2 tutto (gioco.gd, _segue_bottino)
var luci_altri := 0             # auree e bagliori degli altri: 0 tutti, 1 solo i compagni, 2 nessuno (Guardaroba.davanti)
var contatore := true          # contatore dei danni visibile
var stile := 2                 # il cielo: 2 giorno e notte come nel mondo, 0 sempre giorno, 1 sempre notte (tenebra.gd)
var server := "localhost:3000"
var utente := ""
var scala := 1.0               # grandezza dell'interfaccia nel mondo (0.85 … 1.3): la applica `scala_interfaccia`
var fps := false               # fotogrammi al secondo accanto all'ora
var posti := {}                # dove chi gioca ha messo le finestre: id → Vector2 (finestra.gd)
var ultimo := {}              # l'ultimo personaggio con cui si è entrati (voce del messaggio `chars`): sta nella scena d'accesso (soglia.gd)
var motto := ""                # il motto sotto il titolo: cambia per chi ha finito la storia (finale.gd)
var _tema: Theme


func _ready() -> void:
	_metti_font()
	var c := ConfigFile.new()
	if c.load(FILE) == OK:
		schermo_intero = c.get_value("schermo", "intero", schermo_intero)
		qualita = c.get_value("schermo", "qualita", qualita)
		qualita_scelta = bool(c.get_value("schermo", "qualita_scelta", qualita != 2))      # (prima non lo si scriveva: chi l'aveva cambiata l'aveva scelta)
		racconta = bool(c.get_value("schermo", "racconta", racconta))
		volume = c.get_value("audio", "volume", volume)
		volume_musica = c.get_value("audio", "musica", volume_musica)
		volume_ambiente = c.get_value("audio", "ambiente", volume_ambiente)
		volume_effetti = c.get_value("audio", "effetti", volume_effetti)
		sensibilita = c.get_value("comandi", "sensibilita", sensibilita)
		numeri_danno = c.get_value("comandi", "numeri_danno", numeri_danno)
		contatore = c.get_value("comandi", "contatore", contatore)
		luci_altri = clampi(int(c.get_value("comandi", "luci_altri", luci_altri)), 0, 2)
		bottino = clampi(int(c.get_value("comandi", "bottino", bottino)), 0, 2)
		stile = clampi(int(c.get_value("schermo", "cielo", stile)), 0, 2)      # («stile» era l'interruttore della prova: non si legge più)
		scala = clampf(float(c.get_value("interfaccia", "scala", scala)), 0.85, 1.3)
		fps = c.get_value("interfaccia", "fps", fps)
		var dove = c.get_value("interfaccia", "posti", {})
		posti = dove if dove is Dictionary else {}
		server = c.get_value("accesso", "server", server)
		utente = c.get_value("accesso", "utente", utente)
		var u = c.get_value("accesso", "ultimo", {})
		ultimo = u if u is Dictionary else {}
		motto = String(c.get_value("storia", "motto", motto))
		Tasti.carica(c)
	applica.call_deferred()


func salva() -> void:
	var c := ConfigFile.new()
	c.set_value("schermo", "intero", schermo_intero)
	c.set_value("schermo", "qualita", qualita)
	c.set_value("schermo", "qualita_scelta", qualita_scelta)
	c.set_value("schermo", "racconta", racconta)
	c.set_value("audio", "volume", volume)
	c.set_value("audio", "musica", volume_musica)
	c.set_value("audio", "ambiente", volume_ambiente)
	c.set_value("audio", "effetti", volume_effetti)
	c.set_value("comandi", "sensibilita", sensibilita)
	c.set_value("comandi", "numeri_danno", numeri_danno)
	c.set_value("comandi", "contatore", contatore)
	c.set_value("comandi", "luci_altri", luci_altri)
	c.set_value("comandi", "bottino", bottino)
	c.set_value("schermo", "cielo", stile)
	c.set_value("interfaccia", "scala", scala)
	c.set_value("interfaccia", "fps", fps)
	c.set_value("interfaccia", "posti", posti)
	c.set_value("accesso", "server", server)
	c.set_value("accesso", "utente", utente)
	c.set_value("accesso", "ultimo", ultimo)
	c.set_value("storia", "motto", motto)
	Tasti.salva(c)
	c.save(FILE)


func metti_motto(quale: String) -> void:
	if quale != motto:
		motto = quale
		salva()


## Applica schermo, qualità e volume. La qualità tocca ombre, antialiasing e risoluzione interna.
func applica() -> void:
	if DisplayServer.get_name() != "headless":
		var modo := DisplayServer.WINDOW_MODE_FULLSCREEN if schermo_intero else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != modo and not OS.has_feature("movie"):
			DisplayServer.window_set_mode(modo)
	var vp := get_viewport()
	var q := clampi(qualita, 0, 2)
	vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_DISABLED, Viewport.MSAA_2X][q]
	vp.screen_space_aa = [Viewport.SCREEN_SPACE_AA_DISABLED, Viewport.SCREEN_SPACE_AA_FXAA, Viewport.SCREEN_SPACE_AA_DISABLED][q]
	vp.scaling_3d_scale = [0.75, 1.0, 1.0][q]
	RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 2048][q], true)
	var sole: DirectionalLight3D = get_tree().current_scene.get_node_or_null("Sole") if get_tree().current_scene != null else null
	if sole != null:
		# ombre: due fasce invece di quattro e più vicine (ogni fascia ridisegna tutto ciò che fa ombra)
		sole.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if q == 0 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		sole.directional_shadow_blend_splits = false
		sole.directional_shadow_max_distance = [45.0, 70.0, 95.0][q]
	for canale in [["Master", volume], ["Musica", volume_musica], ["Ambiente", volume_ambiente], ["Effetti", volume_effetti]]:
		var i := AudioServer.get_bus_index(canale[0])
		if i >= 0:
			AudioServer.set_bus_volume_db(i, linear_to_db(maxf(canale[1], 0.0001)))
			AudioServer.set_bus_mute(i, canale[1] <= 0.001)


## La grandezza dell'interfaccia vale solo nel mondo: le schermate d'ingresso sono composte per la misura intera.
func scala_interfaccia(nel_mondo: bool) -> void:
	get_tree().root.content_scale_factor = clampf(scala, 0.85, 1.3) if nel_mondo else 1.0


## Font dei testi: Tahoma libero (vedi font/LEGGIMI.md); kanji e simboli mancanti dal font predefinito di Godot.
func _metti_font() -> void:
	# letto come file (non come risorsa importata): funziona anche senza passare dall'editor
	# (negli eseguibili esportati e nel browser il file .ttf non c'è: lì si prende la risorsa importata)
	var f: FontFile = null
	if FileAccess.file_exists("res://font/testo.ttf"):
		var dati := FileAccess.get_file_as_bytes("res://font/testo.ttf")
		if not dati.is_empty():
			f = FontFile.new()
			f.data = dati
	if f == null:
		var ris := load("res://font/testo.ttf") as FontFile
		if ris != null:
			f = ris.duplicate() as FontFile
	if f == null:
		return
	f.fallbacks = [ThemeDB.fallback_font]
	f.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	f.hinting = TextServer.HINTING_LIGHT
	ThemeDB.fallback_font = f
	_tema = Theme.new()
	_tema.default_font = f
	get_tree().root.set_deferred("theme", _tema)
	# il tema non attraversa i nodi che non sono Control (CanvasLayer, Node3D): lo si dà al primo Control di ogni ramo
	get_tree().node_added.connect(func(n: Node) -> void:
		if n is Control and not (n.get_parent() is Control) and n.theme == null:
			n.theme = _tema)
