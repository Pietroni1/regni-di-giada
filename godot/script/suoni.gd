extends Node
## I suoni del gioco (autoload: sopravvive al passaggio fra la soglia e il mondo). Tre modi di chiamarli:
##   Suoni.suona("fulmine", -4.0, 0.9)   un colpo solo, con volume in dB e intonazione;
##   Suoni.musica("tema_soglia")         la musica ad anello, in dissolvenza incrociata con quella di prima ("" = silenzio);
##   Suoni.fondo("ambiente_soglia")      il fondo d'ambiente ad anello, allo stesso modo; per tutti e due valgono anche i secondi
##                                       della dissolvenza e il volume in dB: Suoni.fondo("vento", 3.0, -14.0).
## Gli effetti di combattimento si calcolano all'avvio (`_crea`: 0,2 s in tutto); musica, fondi, versi e interfaccia sono file
## `res://suoni/NOME.ogg` generati da `tools/suoni/genera.py`: per aggiungerne uno basta metterlo lì e chiamarlo per nome.
## Un nome che non c'è tace, e lo scrive una volta sola nel registro.
## Canali sotto `Master`: `Musica`, `Ambiente`, `Effetti`; i volumi li tiene Impostazioni.

const FREQ := 22050
const CANALI := ["Musica", "Ambiente", "Effetti"]

var _campioni: Dictionary = {}
var _file: Dictionary = {}       # nome → AudioStream di res://suoni (null se non c'è)
var _musica: Pista
var _fondo: Pista
var _voci: Array = []
var _prossima := 0
var _ultimo: Dictionary = {}     # nome → millisecondi dell'ultima volta (per non sovrapporre dieci colpi identici)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for canale: String in CANALI:
		if AudioServer.get_bus_index(canale) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, canale)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	_musica = Pista.new("Musica")
	add_child(_musica)
	_fondo = Pista.new("Ambiente")
	add_child(_fondo)
	for i in range(12):
		var p := AudioStreamPlayer.new()
		p.bus = "Effetti"
		add_child(p)
		_voci.append(p)
	# nome: [durata, funzione(t, durata) → ampiezza -1..1]
	_crea("colpo", 0.14, func(t: float, d: float) -> float: return (_rumore() * 0.7 + sin(t * 520.0) * 0.5) * _cala(t, d, 3.0))
	_crea("critico", 0.22, func(t: float, d: float) -> float: return (_rumore() * 0.6 + sin(t * 400.0) * 0.5 + sin(t * 2600.0) * 0.25 * _cala(t, d, 6.0)) * _cala(t, d, 2.5))
	_crea("subito", 0.16, func(t: float, d: float) -> float: return (_rumore() * 0.4 + sin(t * 300.0 - t * t * 900.0) * 0.7) * _cala(t, d, 2.5))
	_crea("fendente", 0.24, func(t: float, d: float) -> float: return _filtra(_rumore(), 0.25 + 0.6 * sin(PI * t / d)) * sin(PI * t / d) * 0.9)
	_crea("freccia", 0.18, func(t: float, d: float) -> float: return _filtra(_rumore(), 0.7) * sin(PI * t / d) * 0.6 + sin(t * (5200.0 - t * 14000.0)) * 0.12 * _cala(t, d, 2.0))
	_crea("fulmine", 0.9, func(t: float, d: float) -> float: return (_rumore() * (0.9 if t < 0.06 else 0.35) * _cala(t, d, 2.0) + sin(t * 380.0 + sin(t * 31.0) * 6.0) * 0.5 * _cala(t, d, 1.5)) * 0.9)
	_crea("terra", 0.7, func(t: float, d: float) -> float: return (sin(t * (440.0 - t * 380.0)) * 0.9 + _filtra(_rumore(), 0.08) * 0.8) * _cala(t, d, 2.0))
	_crea("magia", 0.45, func(t: float, d: float) -> float: return (sin(t * TAU * (500.0 + t * 900.0)) * 0.4 + sin(t * TAU * (750.0 + t * 1350.0)) * 0.25) * sin(PI * t / d))
	_crea("cura", 0.7, func(t: float, d: float) -> float: return (_nota(t, 0.0, 660.0) + _nota(t, 0.12, 880.0) + _nota(t, 0.24, 1320.0)) * 0.3)
	_crea("aura", 0.6, func(t: float, d: float) -> float: return (sin(t * TAU * (180.0 + t * 260.0)) * 0.5 + _filtra(_rumore(), 0.15) * 0.4) * sin(PI * t / d))
	_crea("suprema", 1.3, func(t: float, d: float) -> float: return (sin(t * TAU * (90.0 + t * 60.0)) * 0.6 + sin(t * TAU * (270.0 + t * 400.0)) * 0.3 * (t / d) + _filtra(_rumore(), 0.3) * 0.4 * (t / d)) * sin(PI * t / d))
	_crea("squilibrio", 0.5, func(t: float, d: float) -> float: return (_rumore() * 0.5 * _cala(t, d, 4.0) + sin(t * TAU * 1568.0) * 0.3 * _cala(t, d, 2.0) + sin(t * TAU * 2093.0) * 0.2 * _cala(t, d, 2.0)))
	_crea("livello", 1.0, func(t: float, _d: float) -> float: return (_nota(t, 0.0, 523.0) + _nota(t, 0.13, 659.0) + _nota(t, 0.26, 784.0) + _nota(t, 0.39, 1047.0)) * 0.3)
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
	var suono: AudioStream = _campioni[nome] if calcolato else flusso(nome)
	if suono == null:
		return
	var ora := Time.get_ticks_msec()
	if ora - int(_ultimo.get(nome, -1000)) < 45:
		return
	_ultimo[nome] = ora
	var p: AudioStreamPlayer = _voci[_prossima]
	_prossima = (_prossima + 1) % _voci.size()
	p.stream = suono
	p.volume_db = volume_db - 4.0
	# i colpi variano un poco ogni volta; i file sono accordati alla musica e a tempo con la scena: restano come sono
	p.pitch_scale = intonazione * (randf_range(0.95, 1.05) if calcolato else 1.0)
	p.play()


## La musica: passa a `nome` in `sfuma` secondi, "" la spegne. Lo stesso nome due volte non la fa ricominciare.
func musica(nome: String, sfuma := 3.0, volume_db := 0.0) -> void:
	_musica.passa(nome, anello(nome), sfuma, volume_db)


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


## Una pista ad anello: ciò che arriva sale mentre ciò che c'era scende, a potenza costante (a metà strada non c'è un buco).
class Pista extends Node:
	var nome := ""                         # che cosa suona adesso ("" = niente)
	var _canale := "Master"
	var _voci: Array[Dictionary] = []      # { nome, p: AudioStreamPlayer, forza: dB, quota: 0-1, passo: quanto al secondo }

	func _init(canale: String) -> void:
		_canale = canale

	func passa(nuovo: String, suono: AudioStream, sfuma: float, volume_db: float) -> void:
		if nuovo == nome:
			return
		nome = nuovo
		var passo := 1.0 / maxf(sfuma, 0.02)
		var gia := false
		for v in _voci:
			var lui: bool = v.nome == nuovo      # si stava spegnendo: risale da dov'era
			v.passo = passo if lui else -passo
			gia = gia or lui
		if suono == null or gia:
			return
		var p := AudioStreamPlayer.new()
		p.bus = _canale
		p.stream = suono
		p.volume_db = -80.0
		add_child(p)
		p.play()
		_voci.append({"nome": nuovo, "p": p, "forza": volume_db, "quota": 0.0, "passo": passo})

	func _process(dt: float) -> void:
		for i in range(_voci.size() - 1, -1, -1):
			var v := _voci[i]
			# mentre si carica un fotogramma può durare secondi: la dissolvenza va a passi piccoli lo stesso
			v.quota = clampf(v.quota + v.passo * minf(dt, 0.1), 0.0, 1.0)
			v.p.volume_db = v.forza + linear_to_db(maxf(sin(v.quota * PI * 0.5), 0.0001))
			if v.quota <= 0.0 and v.passo < 0.0:
				v.p.queue_free()
				_voci.remove_at(i)
