extends Node
## I suoni del gioco (autoload: sopravvive al passaggio fra la soglia e il mondo). Quattro modi di chiamarli:
##   Suoni.suona("fulmine", -4.0, 0.9)     un colpo solo, con volume in dB e intonazione;
##   Suoni.musica("tema_soglia")           la musica ad anello, in dissolvenza incrociata con quella di prima ("" = silenzio);
##   Suoni.fondo("ambiente_soglia")        il fondo d'ambiente ad anello, allo stesso modo; per tutti e due valgono anche i secondi
##                                         della dissolvenza e il volume in dB: Suoni.fondo("vento", 3.0, -14.0);
##   Suoni.momento("momento_livello")      qualche secondo di musica per un fatto (vittoria, caduta, livello, missione, luogo nuovo):
##                                         quella che c'era si fa da parte e poi torna.
## Colpi e tecniche (suoni_lotta.gd decide quali e quando) hanno due modi loro, sul canale `Mondo`:
##   Suoni.qui("tuono_colpo", punto)       in un punto del mondo: più lontano è più piano, di lato si sente di lato;
##   Suoni.addosso("fendente")             addosso a chi gioca: pieno, al centro.
## Quale musica si sente nel mondo, e quando si tace, lo decide regia_musicale.gd.
## Musica, fondi, versi, interfaccia e combattimento sono file `res://suoni/NOME.ogg` generati da `tools/suoni/genera.py`: per
## aggiungerne uno basta metterlo lì e chiamarlo per nome. In `res://suoni/lotta` un nome può avere più versioni (`taglio_1`,
## `taglio_2`…): si chiama senza numero e ogni volta se ne sente una diversa. Pochi suoni piccoli si calcolano ancora all'avvio
## (`_crea`). Un nome che non c'è tace, e lo scrive una volta sola nel registro.
## Canali sotto `Master`: `Musica`, `Ambiente`, `Effetti` (e dentro a `Effetti` il `Mondo`); i volumi li tiene Impostazioni.

const FREQ := 22050
const CANALI := ["Musica", "Ambiente", "Effetti", "Mondo"]        # `Mondo` manda a `Effetti`: deve venire dopo
## I momenti, dal meno al più importante: se due cadono insieme (il boss muore, la missione finisce, si sale di livello) suona per
## primo quello che conta di più e l'altro, se conta almeno quanto un livello, aspetta il suo turno.
const MOMENTI := ["momento_luogo", "momento_missione", "momento_livello", "momento_caduta", "momento_vittoria"]
const LOTTA := "lotta/"
const POSTI := 26                # suoni nello spazio tutti insieme
const ADDOSSO := 12              # e quelli di chi gioca
const INSIEME := 4               # quante volte lo stesso suono insieme
const FITTI := 38                # millisecondi fra due suoni con lo stesso nome
## Secondo l'importanza (0 = colpi altrui, 1 = normale, 2 = di chi gioca, 3 = Supreme e boss): fin dove si sente un suono, e dentro
## quanti metri resta pieno (poi perde 6 dB a ogni raddoppio della distanza).
const PORTATA := [30.0, 48.0, 70.0, 120.0]
const PIENO := [6.0, 7.0, 13.0, 18.0]
## Come rimbombano i colpi dentro le Prove: grandezza della stanza, quanto assorbe, ritardo in ms, quanto se ne sente.
const ECHI := {"cripta": [0.70, 0.55, 28.0, 0.15], "forgia": [0.52, 0.35, 18.0, 0.13], "giardino": [0.40, 0.80, 40.0, 0.06]}

var _campioni: Dictionary = {}
var _file: Dictionary = {}       # nome → AudioStream di res://suoni (null se non c'è)
var _musica: Pista
var _fondo: Pista
var _momento: Pista
var _momento_poi := ""           # chi aspetta che il momento di adesso finisca
var _momento_poi_t := 0
var _voci: Array = []
var _prossima := 0
var _ultimo: Dictionary = {}     # nome → millisecondi dell'ultima volta (per non sovrapporre dieci colpi identici)
var _prese: Dictionary = {}      # nome → le sue versioni in res://suoni/lotta (["lotta/taglio_1", …])
var _presa_di: Dictionary = {}   # nome → l'ultima versione suonata: mai la stessa due volte di fila
var _posti: Array[Dictionary] = []       # { p: AudioStreamPlayer3D, nome, peso, via: millisecondi }
var _addosso: Array[Dictionary] = []     # lo stesso, con AudioStreamPlayer
var _orecchio: AudioListener3D           # sta sul personaggio, girato come la visuale (gioco.gd lo muove)
var _eco: AudioEffectReverb
var racconta := false                    # scrive nel registro ogni suono del mondo (copione: `suoni 1`): serve a controllare senza orecchie
var _nastro: AudioEffectRecord = null    # (solo per le prove: copione `nastro`)
var _nastro_file := ""
var _canale_mondo := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for canale: String in CANALI:
		if AudioServer.get_bus_index(canale) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, canale)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, "Effetti" if canale == "Mondo" else "Master")
	_canale_mondo = AudioServer.get_bus_index("Mondo")
	_eco = AudioEffectReverb.new()
	AudioServer.add_bus_effect(_canale_mondo, _eco)
	eco("")
	var tetto := AudioEffectHardLimiter.new()        # una Suprema in mezzo a un branco: si schiaccia, non gracchia
	tetto.ceiling_db = -0.5
	AudioServer.add_bus_effect(0, tetto)
	_musica = Pista.new("Musica")
	add_child(_musica)
	_fondo = Pista.new("Ambiente")
	add_child(_fondo)
	_momento = Pista.new("Musica")
	add_child(_momento)
	for i in range(12):
		var p := AudioStreamPlayer.new()
		p.bus = "Effetti"
		add_child(p)
		_voci.append(p)
	_orecchio = AudioListener3D.new()
	add_child(_orecchio)
	for i in range(POSTI):
		var p := AudioStreamPlayer3D.new()
		p.bus = "Mondo"
		p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		p.attenuation_filter_cutoff_hz = 20500.0        # spento: Godot smorza gli acuti anche dei suoni vicini, se sono piano
		p.area_mask = 0
		add_child(p)
		_posti.append({"p": p, "nome": "", "peso": 0, "via": 0})
	for i in range(ADDOSSO):
		var p := AudioStreamPlayer.new()
		p.bus = "Mondo"
		add_child(p)
		_addosso.append({"p": p, "nome": "", "peso": 0, "via": 0})
	_elenca_prese()
	# nome: [durata, funzione(t, durata) → ampiezza -1..1]
	_crea("clic", 0.05, func(t: float, d: float) -> float: return sin(t * TAU * 1100.0) * 0.4 * _cala(t, d, 2.0))
	_crea("errore", 0.16, func(t: float, d: float) -> float: return signf(sin(t * TAU * 150.0)) * 0.22 * _cala(t, d, 1.5))
	_crea("moneta", 0.25, func(t: float, d: float) -> float: return (sin(t * TAU * 2100.0) * 0.3 + sin(t * TAU * 3150.0) * 0.2) * _cala(t, d, 2.5))
	_crea("raccolta", 0.2, func(t: float, d: float) -> float: return sin(t * TAU * (600.0 + t * 1800.0)) * 0.35 * _cala(t, d, 1.5))
	_crea("morte", 0.9, func(t: float, d: float) -> float: return (sin(t * TAU * (220.0 - t * 150.0)) * 0.5 + sin(t * TAU * (110.0 - t * 60.0)) * 0.4) * _cala(t, d, 1.5))
	_crea("passo", 0.07, func(t: float, d: float) -> float: return _filtra(_rumore(), 0.12) * 0.7 * _cala(t, d, 2.0))
	# il gracchiare di un corvo che vola via (corvi.gd): due versi rochi che calano
	_crea("corvo", 0.7, func(t: float, d: float) -> float: return signf(sin(t * TAU * (620.0 - 260.0 * fmod(t, 0.34)))) * (0.45 + 0.55 * _rumore()) * 0.4 * pow(maxf(0.0, sin(PI * fmod(t, 0.34) / 0.26)), 0.6) * (1.0 if fmod(t, 0.34) < 0.26 else 0.0) * _cala(t, d, 0.6))
	# il tuono dei temporali (cielo.gd): uno schianto e poi il brontolio che si allontana
	_crea("tuono", 2.4, func(t: float, d: float) -> float: return (_rumore() * 0.8 * _cala(t, 0.18, 2.0) * (1.0 if t < 0.18 else 0.0) + _filtra(_rumore(), 0.035) * 1.6 * (0.6 + 0.4 * sin(t * 17.0)) * _cala(t, d, 1.6)) * 0.9)


var _f := 0.0


func _rumore() -> float:
	return randf() * 2.0 - 1.0


## Passa-basso a un polo: k vicino a 0 = cupo, vicino a 1 = chiaro.
func _filtra(x: float, k: float) -> float:
	_f += (x - _f) * clampf(k, 0.01, 1.0)
	return _f


func _cala(t: float, d: float, forza: float) -> float:
	return pow(maxf(0.0, 1.0 - t / d), forza)


func _nota(t: float, inizio: float, hz: float) -> float:
	if t < inizio:
		return 0.0
	var u := t - inizio
	return sin(u * TAU * hz) * exp(-u * 6.0) * minf(1.0, u * 200.0)


func _crea(nome: String, durata: float, f: Callable) -> void:
	var n := int(durata * FREQ)
	var dati := PackedByteArray()
	dati.resize(n * 2)
	_f = 0.0
	for i in range(n):
		var t := float(i) / FREQ
		var v := clampf(float(f.call(t, durata)), -1.0, 1.0) * minf(1.0, i / 40.0)
		dati.encode_s16(i * 2, int(v * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = FREQ
	w.stereo = false
	w.data = dati
	_campioni[nome] = w


func suona(nome: String, volume_db := 0.0, intonazione := 1.0) -> void:
	var calcolato := _campioni.has(nome)
	var suono: AudioStream = _campioni[nome] if calcolato else _presa(nome)
	if suono == null:
		return
	var ora := Time.get_ticks_msec()
	if ora - int(_ultimo.get(nome, -1000)) < 45:
		return
	_ultimo[nome] = ora
	var p: AudioStreamPlayer = _voci[_prossima]
	_prossima = (_prossima + 1) % _voci.size()
	p.stream = suono
	p.volume_db = volume_db - 2.0
	# i colpi variano un poco ogni volta; i file sono accordati alla musica e a tempo con la scena: restano come sono
	p.pitch_scale = intonazione * (randf_range(0.95, 1.05) if calcolato else 1.0)
	p.play()


## La musica: passa a `nome` in `sfuma` secondi, "" la spegne. Lo stesso nome due volte non la fa ricominciare. Con `gira` falso si
## suona una volta e poi tace. `via` = in quanto se ne va quella di prima, se non nello stesso tempo.
func musica(nome: String, sfuma := 3.0, volume_db := 0.0, gira := true, via := -1.0) -> void:
	var suono := anello(nome)
	if suono is AudioStreamOggVorbis:
		suono.loop = gira
	_musica.passa(nome, suono, sfuma, volume_db, via)


## Che cosa sta suonando ("" = niente, o il brano è finito).
func che_musica() -> String:
	return _musica.nome


func che_momento() -> String:
	return _momento.nome


## Un momento, uno alla volta (vedi MOMENTI).
func momento(nome: String) -> void:
	var peso := MOMENTI.find(nome)
	if _momento.nome != "" and peso <= MOMENTI.find(_momento.nome):
		if peso >= 2 and nome != _momento.nome and peso > MOMENTI.find(_momento_poi):
			_momento_poi = nome
			_momento_poi_t = Time.get_ticks_msec()
		return
	if _momento.nome != "" and MOMENTI.find(_momento.nome) >= 2:          # quello interrotto torna dopo
		_momento_poi = _momento.nome
		_momento_poi_t = Time.get_ticks_msec()
	var suono := flusso(nome)
	if suono is AudioStreamOggVorbis:
		suono.loop = false
	_momento.passa(nome, suono, 0.02, 0.0, 0.25)


func _process(_dt: float) -> void:
	# sotto a un momento la musica si abbassa; ricomincia a salire quando la coda è ancora nell'aria.
	# Si fa un poco da parte (fino a 4 dB) anche quando i colpi sono forti
	var forte := maxf(AudioServer.get_bus_peak_volume_left_db(_canale_mondo, 0), AudioServer.get_bus_peak_volume_right_db(_canale_mondo, 0))
	_musica.china = -15.0 if _momento.nome != "" and _momento.resta() > 2.0 else -clampf((forte + 20.0) * 0.28, 0.0, 4.0)
	if _momento_poi != "" and (_momento.nome == "" or _momento.resta() < 1.6):
		var poi := _momento_poi
		_momento_poi = ""
		if Time.get_ticks_msec() - _momento_poi_t < 14000:
			var suono := flusso(poi)
			if suono is AudioStreamOggVorbis:
				suono.loop = false
			_momento.passa(poi, suono, 0.02, 0.0, 1.2)


# ------------------------------------------------------------------ nel mondo: colpi e tecniche
## Da dove si ascolta: la testa del personaggio, girati come la visuale (la visuale sta dieci metri più indietro).
func ascolta(punto: Vector3, verso: Basis) -> void:
	_orecchio.global_transform = Transform3D(verso.orthonormalized(), punto)
	if not _orecchio.is_current():
		_orecchio.make_current()


## Un suono in un punto del mondo. `da` = da quale secondo del file si comincia.
func qui(nome: String, punto: Vector3, volume_db := 0.0, intonazione := 1.0, peso := 1, da := 0.0) -> void:
	if _orecchio.global_position.distance_to(punto) <= PORTATA[peso]:
		_nel_mondo(_posti, nome, punto, volume_db + 3.0, intonazione, peso, da)       # (al centro Godot toglie 3 dB)


## Un suono addosso a chi gioca. Chi lo chiama può fermarlo (`taci`).
func addosso(nome: String, volume_db := 0.0, intonazione := 1.0, peso := 2, da := 0.0) -> AudioStreamPlayer:
	return _nel_mondo(_addosso, nome, Vector3.ZERO, volume_db, intonazione, peso, da)


## Smorza in fretta un suono che non serve più (un lancio interrotto).
func taci(p: AudioStreamPlayer, in_quanto := 0.12) -> void:
	if p == null or not p.playing:
		return
	var suono := p.stream
	var t := create_tween()
	t.tween_property(p, "volume_db", -60.0, in_quanto)
	t.tween_callback(func() -> void:
		if p.stream == suono:
			p.stop())


## Il rimbombo della Prova in cui si è ("" = all'aperto).
func eco(stanza: String) -> void:
	var e: Array = ECHI.get(stanza, [])
	AudioServer.set_bus_effect_enabled(_canale_mondo, 0, not e.is_empty())
	if not e.is_empty():
		_eco.room_size = e[0]
		_eco.damping = e[1]
		_eco.predelay_msec = e[2]
		_eco.predelay_feedback = 0.1
		_eco.wet = e[3]
		_eco.dry = 1.0
		_eco.hipass = 0.08


## Legge tutti i suoni della lotta (durante il caricamento: poi il primo colpo non fa aspettare il disco).
func prepara_lotta() -> void:
	for nome in _prese:
		for f in _prese[nome]:
			flusso(f)


func _elenca_prese() -> void:
	for f in DirAccess.get_files_at("res://suoni/" + LOTTA):
		var nome := f.trim_suffix(".import").trim_suffix(".ogg")        # nel gioco esportato ci sono solo i «.ogg.import»
		if not f.contains(".ogg"):
			continue
		var i := nome.rfind("_")
		var radice := nome.substr(0, i) if i > 0 and nome.substr(i + 1).is_valid_int() else nome
		var quali: Array = _prese.get_or_add(radice, [])
		if not quali.has(LOTTA + nome):
			quali.append(LOTTA + nome)


## Una versione a caso del suono, mai quella di prima.
func _presa(nome: String) -> AudioStream:
	var quali: Array = _prese.get(nome, [])
	if quali.is_empty():
		return flusso(nome)
	var i := randi() % quali.size()
	if quali.size() > 1 and i == int(_presa_di.get(nome, -1)):
		i = (i + 1 + randi() % (quali.size() - 1)) % quali.size()
	_presa_di[nome] = i
	return flusso(quali[i])


func _nel_mondo(voci: Array[Dictionary], nome: String, punto: Vector3, volume_db: float, intonazione: float, peso: int, da: float) -> Node:
	var ora := Time.get_ticks_msec()
	var chiave := "%s %d" % [nome, peso]          # i colpi degli altri non mangiano i propri
	if ora - int(_ultimo.get(chiave, -1000)) < FITTI:
		return null
	var suono := _presa(nome)
	var v := _voce_per(voci, nome, peso) if suono != null else {}
	if v.is_empty():
		return null
	_ultimo[chiave] = ora
	v.nome = nome
	v.peso = peso
	v.via = ora
	var p: Node = v.p
	p.stream = suono
	p.volume_db = volume_db
	p.pitch_scale = maxf(0.2, intonazione * (randf_range(0.96, 1.04) if (_prese.get(nome, []) as Array).size() > 1 else 1.0))
	if p is AudioStreamPlayer3D:
		p.global_position = punto
		p.unit_size = PIENO[peso]
		p.max_db = clampf(volume_db, -24.0, 6.0)
	p.play(minf(da, maxf(suono.get_length() - 0.05, 0.0)))
	if racconta:
		print("suono %8.3f  %-16s %6.1f dB  ×%.2f  da %.2f  peso %d  %s" % [ora / 1000.0, nome, volume_db, p.pitch_scale, da, peso,
				"addosso" if voci == _addosso else "a %.1f m" % _orecchio.global_position.distance_to(punto)])
	return p


## Chi suona: una voce libera; se lo stesso suono è già in giro quattro volte, la più vecchia di quelle; se sono tutte prese, la meno
## importante (e fra quelle la più vecchia), ma mai una che conta di più.
func _voce_per(voci: Array[Dictionary], nome: String, peso: int) -> Dictionary:
	var libera := {}
	var ceduta := {}
	var uguale := {}
	var uguali := 0
	for v in voci:
		if not v.p.playing:
			if libera.is_empty():
				libera = v
			continue
		if v.nome == nome:
			uguali += 1
			if uguale.is_empty() or v.via < uguale.via:
				uguale = v
		if v.peso <= peso and (ceduta.is_empty() or v.peso < ceduta.peso or (v.peso == ceduta.peso and v.via < ceduta.via)):
			ceduta = v
	if uguali >= INSIEME:
		return uguale if uguale.peso <= peso else {}
	return libera if not libera.is_empty() else ceduta


## Il fondo d'ambiente fuori dal mondo (nel mondo ci pensa ambiente_sonoro.gd): come `musica`, sul canale Ambiente.
func fondo(nome: String, sfuma := 3.0, volume_db := 0.0) -> void:
	_fondo.passa(nome, anello(nome), sfuma, volume_db)


## Il file `res://suoni/NOME.ogg`, tenuto da parte dopo la prima volta; null se non c'è.
func flusso(nome: String) -> AudioStream:
	if not _file.has(nome):
		var percorso := "res://suoni/%s.ogg" % nome
		var suono: AudioStream = null
		if ResourceLoader.exists(percorso):
			suono = load(percorso)
		if suono == null and FileAccess.file_exists(percorso):          # appena generato, non ancora importato
			suono = AudioStreamOggVorbis.load_from_file(percorso)
		if suono == null:
			print("Suoni: «%s» non c'è, si tace" % nome)
		_file[nome] = suono
	return _file[nome]


## Lo stesso, ma che ricomincia da capo senza stacco. Il ciclo si mette qui e non nell'importazione: rigenerando il file resta.
func anello(nome: String) -> AudioStream:
	var suono: AudioStream = null if nome == "" else flusso(nome)
	if suono is AudioStreamOggVorbis:
		suono.loop = true
	return suono


## Una pista: ciò che arriva sale mentre ciò che c'era scende, a potenza costante (a metà strada non c'è un buco).
class Pista extends Node:
	var nome := ""                         # che cosa suona adesso ("" = niente, o è finito)
	var china := 0.0                       # dB in meno da raggiungere (la musica sotto a un momento): giù in fretta, su piano
	var _china := 0.0
	var _canale := "Master"
	var _voci: Array[Dictionary] = []      # { nome, p: AudioStreamPlayer, forza: dB, quota: 0-1, passo: quanto al secondo }

	func _init(canale: String) -> void:
		_canale = canale

	func passa(nuovo: String, suono: AudioStream, sfuma: float, volume_db: float, via := -1.0) -> void:
		if nuovo == nome:
			return
		nome = nuovo if suono != null else ""
		var gia := false
		for v in _voci:
			var lui: bool = v.nome == nuovo and not v.fine     # si stava spegnendo: risale da dov'era
			v.passo = 1.0 / maxf(sfuma, 0.02) if lui else -1.0 / maxf(via if via >= 0.0 else sfuma, 0.02)
			gia = gia or lui
		if suono == null or gia:
			return
		var p := AudioStreamPlayer.new()
		p.bus = _canale
		p.stream = suono
		p.volume_db = -80.0
		add_child(p)
		var v := {"nome": nuovo, "p": p, "forza": volume_db, "quota": 0.0, "passo": 1.0 / maxf(sfuma, 0.02), "fine": false}
		p.finished.connect(func() -> void: v.fine = true)      # solo chi non gira: gli anelli non finiscono mai
		if sfuma <= 0.02:                                      # chi comincia con un colpo lo si deve sentire tutto
			v.quota = 1.0
			p.volume_db = volume_db + _china
		p.play()
		_voci.append(v)

	## Secondi che mancano alla fine di ciò che suona (0 = niente).
	func resta() -> float:
		for v in _voci:
			if v.nome == nome and not v.fine and v.passo > 0.0:
				return maxf(v.p.stream.get_length() - v.p.get_playback_position(), 0.0)
		return 0.0

	func _process(dt: float) -> void:
		# mentre si carica un fotogramma può durare secondi: la dissolvenza va a passi piccoli lo stesso
		dt = minf(dt, 0.1)
		_china = move_toward(_china, china, dt * (60.0 if china < _china else 6.0))
		for i in range(_voci.size() - 1, -1, -1):
			var v := _voci[i]
			v.quota = clampf(v.quota + v.passo * dt, 0.0, 1.0)
			v.p.volume_db = v.forza + _china + linear_to_db(maxf(sin(v.quota * PI * 0.5), 0.0001))
			if v.fine or (v.quota <= 0.0 and v.passo < 0.0):
				if v.fine and v.nome == nome and v.passo > 0.0:
					nome = ""
				v.p.queue_free()
				_voci.remove_at(i)


## Per le prove: registra tutto quello che si sente (dopo il limitatore) in un file .wav, anche senza disegno e senza scheda audio.
## `file` = dove salvarlo, e comincia; vuoto = finisce e lo salva.
func registra(file := "") -> void:
	if _nastro == null:
		_nastro = AudioEffectRecord.new()
		AudioServer.add_bus_effect(0, _nastro)
	if file != "":
		_nastro_file = file
		_nastro.set_recording_active(true)
		print("NASTRO %.3f %s" % [Time.get_ticks_msec() / 1000.0, file])
	elif _nastro.is_recording_active():
		_nastro.set_recording_active(false)
		var preso := _nastro.get_recording()
		print("nastro: %s, %.1f s" % ["salvato" if preso != null and preso.save_to_wav(_nastro_file) == OK else "non salvato", preso.get_length() if preso != null else 0.0])
