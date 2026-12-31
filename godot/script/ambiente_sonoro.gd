class_name AmbienteSonoro
extends Node
## I suoni dell'ambiente: i fondi ad anello, che cambiano volume (vento, pioggia, grilli della notte, il fuoco e le campanelle
## da vicino), e i versi che arrivano ogni tanto (gufo e lupo di notte, corvi di giorno, la campana del borgo all'alba e al
## tramonto).
## Dentro le Prove al chiuso: un fondo cupo (più il rombo della fornace nella Forgia), gocce, lamenti, incudini lontane.
## Sono file di `res://suoni` (li genera `tools/suoni/mondo.py`; prima si calcolavano a ogni ingresso nel mondo e costavano un
## secondo e mezzo): qui si caricano e basta. Che cosa si sente lo decidono l'ora e il tempo che fa (cielo.gd) e il posto in
## cui si è. I fondi che non si sentono stanno fermi: non si decodificano per niente.

const FONDI := ["vento", "pioggia", "grilli", "fuoco", "campanelle", "sotterraneo", "fornace", "canto", "canne", "ossa", "loti"]
const VERSI := ["goccia", "incudine", "lamento", "gufo", "lupo", "campana"]
## I volumi qui sotto sono nati per suoni a un canale solo, che uscendo da due casse suonano 3 dB più forte di quanto si
## misuri; i file sono in stereo, misurati per quello che sono.
const GUADAGNO := 3.0
const MUTO := -58.0                  # sotto questi dB un fondo si ferma
## Il fondo delle Prove è nato quando laggiù non c'era musica, ed era forte quanto lei: finché suona si abbassa di 12 dB.
const CON_MUSICA := 0.25
## La pioggia piena stava 9 dB sopra la musica del mondo: mentre suona un brano scende di 7, poi torna.
const PIOGGIA_CON_MUSICA := 0.45

var gioco
var _fondi: Dictionary = {}          # nome → AudioStreamPlayer
var _versi: Dictionary = {}          # nome → AudioStream
var _voce: AudioStreamPlayer
var _prossimo_verso := 20.0
var _prossimo_sotto := 4.0
var _ora_prima := -1.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS          # il mondo si può fermare di colpo, i suoi suoni no (vedi _process)
	for nome: String in FONDI:
		var suono: AudioStream = Suoni.anello(nome)
		if suono == null:
			continue
		var p := AudioStreamPlayer.new()
		p.stream = suono
		p.bus = "Ambiente"
		p.volume_db = -80.0
		add_child(p)
		_fondi[nome] = p
	for nome: String in VERSI:
		var suono: AudioStream = Suoni.flusso(nome)
		if suono != null:
			_versi[nome] = suono
	_voce = AudioStreamPlayer.new()
	_voce.bus = "Ambiente"
	add_child(_voce)


func _volume(nome: String, quanto: float, dt: float) -> void:
	if not _fondi.has(nome):
		return
	var p: AudioStreamPlayer = _fondi[nome]
	var meta := linear_to_db(clampf(quanto, 0.0001, 1.0)) + GUADAGNO
	p.volume_db = lerpf(p.volume_db, meta, 1.0 - exp(-dt * 1.5))
	if p.volume_db > MUTO:
		if not p.playing:                                      # ogni volta da un punto a caso: non comincia sempre uguale
			p.play(randf() * p.stream.get_length())
	elif p.playing and meta < MUTO:
		p.stop()


func _suona_verso(nome: String, db: float, intonazione := 1.0) -> void:
	if not _versi.has(nome) or _voce.playing:
		return
	_voce.stream = _versi[nome]
	_voce.volume_db = db + GUADAGNO
	_voce.pitch_scale = intonazione
	_voce.play()


## Le voci dei luoghi: un nodo nel gruppo `voci_luogo` dice con `voce` quale fondo si sente attorno a lui, fino a quanti metri (`raggio`) e quanto forte (`forza`).
## Il canto della Selva, il vento fra le ossa della Distesa, i loti del Lago (arrivi.gd); le canne della Madre (radura_canne.gd), che crescono quando sta per destarsi. La musica resta sopra: qui si sta sui volumi del fuoco.
const VOCI := ["canto", "canne", "ossa", "loti"]
var _luogo: Dictionary = {}          # voce → quanto si sente (0…1)
var d_fuoco := INF
var d_camp := INF
var _guarda := 0.0
func _process(dt: float) -> void:
	if gioco == null or gioco.me == null or gioco.cielo == null:
		return
	if not gioco.can_process():          # si torna alla soglia: il mondo è già fermo e il velo si chiude (0,4 s), qui si sfuma con lui
		for nome: String in FONDI:
			_volume(nome, 0.0, dt * 1.3)
		_voce.volume_db = lerpf(_voce.volume_db, -80.0, 1.0 - exp(-dt * 2.0))
		return
	var c: Cielo = gioco.cielo
	var dentro: bool = c.in_prova()
	var n := c.notte()
	var zona := c.zona()
	var vento := float(c.m.vento)
	var pioggia := float(c.m.pioggia)
	var freddo := zona == "altopiano" or zona == "borgo"
	# fondi
	_volume("vento", 0.0 if dentro else (0.05 + 0.05 * n + (0.06 if freddo or zona == "distesa" else 0.0) + vento * 0.3 + float(c.m.neve) * 0.08), dt)
	_volume("pioggia", 0.0 if dentro else pioggia * 0.42 * (1.0 if Suoni.che_musica() == "" else PIOGGIA_CON_MUSICA), dt)
	var grilli := n * (1.0 - clampf(pioggia * 2.0 + float(c.m.neve) * 2.0 + float(c.m.sabbia) * 2.0, 0.0, 1.0))
	_volume("grilli", 0.0 if (dentro or freddo or zona == "distesa" or zona == "arena") else grilli * 0.07, dt)
	# vicino a un fuoco acceso si sente scoppiettare; al santuario tintinnano le campanelle (di più col vento)
	_guarda -= dt
	if _guarda > 0.0:
		pass                                    # fuochi e campanelle si cercano cinque volte al secondo
	elif dentro:
		d_fuoco = INF
		d_camp = INF
		_luogo.clear()
	else:
		_guarda = 0.2
		d_fuoco = INF
		for e: Entita in gioco.ents.values():
			if e.tipo == "n" and (String(e.info.get("role", "")) == "falo" or (String(e.info.get("role", "")) == "braciere" and int(e.info.get("st", 0)) == 1)):
				d_fuoco = minf(d_fuoco, Vector2(e.x - gioco.me.x, e.z - gioco.me.z).length())
		for f in get_tree().get_nodes_in_group("fuochi"):          # il braciere della piazza della Fenice
			d_fuoco = minf(d_fuoco, (f as Node3D).global_position.distance_to(gioco.me.global_position))
		_luogo.clear()
		for v in get_tree().get_nodes_in_group("voci_luogo"):
			if (v as Node3D).is_visible_in_tree():
				var d := (v as Node3D).global_position.distance_to(gioco.me.global_position) / float(v.get_meta("raggio"))
				var voce := String(v.get_meta("voce"))
				_luogo[voce] = maxf(float(_luogo.get(voce, 0.0)), float(v.get_meta("forza")) * pow(clampf(1.0 - d, 0.0, 1.0), 1.5))
		d_camp = INF
		for l in Dati.gioco.get("LUOGHI", []):
			if String(l.tipo) == "santuario":
				d_camp = Vector2(float(l.x) - gioco.me.x, float(l.z) - gioco.me.z).length()
	_volume("fuoco", 0.0 if d_fuoco > 22.0 else 0.3 * pow(1.0 - d_fuoco / 22.0, 1.5), dt)
	_volume("campanelle", 0.0 if d_camp > 45.0 else (0.1 + vento * 0.2) * (1.0 - d_camp / 45.0), dt)
	for voce: String in VOCI:
		_volume(voce, float(_luogo.get(voce, 0.0)), dt)
	# sottoterra: il fondo della Prova e ogni tanto un suono lontano (gocce e lamenti nella Cripta, incudini nella Forgia)
	var prova := ""
	if dentro and gioco.cripta != null and not Cripta.all_aperto(gioco.cripta.id_prova):
		prova = String(gioco.cripta.id_prova)
	var piano := 1.0 if Suoni.che_musica() == "" else CON_MUSICA
	_volume("sotterraneo", 0.0 if prova == "" else (0.2 if prova == "forgia" else 0.34) * piano, dt)
	_volume("fornace", 0.3 * piano if prova == "forgia" else 0.0, dt)
	if prova != "":
		_prossimo_sotto -= dt
		if _prossimo_sotto <= 0.0:
			if prova == "forgia":
				_prossimo_sotto = randf_range(5.0, 14.0)
				_suona_verso("incudine", randf_range(-26.0, -17.0), randf_range(0.82, 1.12))
			else:
				_prossimo_sotto = randf_range(3.5, 11.0)
				if randf() < 0.14:
					_suona_verso("lamento", randf_range(-25.0, -19.0), randf_range(0.8, 1.1))
				else:
					_suona_verso("goccia", randf_range(-22.0, -13.0), randf_range(0.8, 1.3))
	if dentro:
		return
	# la campana del borgo: all'alba (6) e al tramonto (19), per chi è entro 150 m da un villaggio
	var h := c.ora()
	if _ora_prima >= 0.0:
		for rintocco in [6.0, 19.0]:
			if _ora_prima < rintocco and h >= rintocco and h - _ora_prima < 0.5:
				var d := _villaggio_vicino()
				if d < 150.0:
					_voce.stop()
					_suona_verso("campana", lerpf(-6.0, -22.0, d / 150.0))
	_ora_prima = h
	# i versi: di notte gufo o lupo, di giorno un corvo lontano
	_prossimo_verso -= dt
	if _prossimo_verso <= 0.0:
		_prossimo_verso = randf_range(28.0, 75.0)
		if zona == "arena" or pioggia > 0.5:
			return
		if n > 0.7:
			if freddo or randf() < 0.35:
				_suona_verso("lupo", randf_range(-24.0, -17.0), randf_range(0.85, 1.05))
			elif zona != "distesa":
				_suona_verso("gufo", randf_range(-22.0, -16.0), randf_range(0.9, 1.1))
		elif n < 0.3 and zona == "piana":
			Suoni.suona("corvo", randf_range(-24.0, -18.0), randf_range(0.8, 1.0))


func _villaggio_vicino() -> float:
	var meglio := INF
	for kid in Dati.KINGDOMS:
		var v: Dictionary = Dati.KINGDOMS[kid].village
		meglio = minf(meglio, Vector2(gioco.me.x - float(v.x), gioco.me.z - float(v.z)).length())
	return meglio
