class_name AmbienteSonoro
extends Node
## I suoni dell'ambiente: tre fondi che girano sempre e cambiano volume (vento, pioggia, grilli della notte) e i versi
## che arrivano ogni tanto (gufo e lupo di notte, corvi di giorno, la campana del borgo all'alba e al tramonto).
## Dentro le Prove al chiuso: un fondo cupo (più il rombo della fornace nella Forgia), gocce, lamenti, incudini lontane.
## Tutto generato da codice all'avvio, come gli altri suoni (nessun file audio): sono segnaposto finché non arrivano
## registrazioni vere. Che cosa si sente lo decidono l'ora e il tempo che fa (cielo.gd) e il posto in cui si è.

const FREQ := 22050

var gioco
var _fondi: Dictionary = {}          # nome → AudioStreamPlayer
var _versi: Dictionary = {}          # nome → AudioStreamWAV
var _voce: AudioStreamPlayer
var _prossimo_verso := 20.0
var _prossimo_sotto := 4.0
var _ora_prima := -1.0
var _f := 0.0
var _f2 := 0.0
var _scoppio := 0.0


func _ready() -> void:
	# fondi (anelli senza stacco)
	_fondo("vento", 7.0, func(t: float) -> float:
		return _filtra(_rumore(), 0.035 + 0.03 * sin(t * TAU / 7.0)) * (2.2 + 0.9 * sin(t * TAU * 2.0 / 7.0)))
	_fondo("pioggia", 4.0, func(_t: float) -> float:
		return (_rumore() - _filtra(_rumore(), 0.25)) * 0.55)
	_fondo("grilli", 3.0, func(t: float) -> float:
		var canto := 0.5 + 0.5 * signf(sin(t * TAU * 31.0))            # il trillo
		var frase := smoothstep(0.0, 0.08, fmod(t, 1.0)) * (1.0 - smoothstep(0.55, 0.7, fmod(t, 1.0)))
		return (sin(t * TAU * 4100.0) * 0.5 + sin(t * TAU * 4720.0) * 0.3) * canto * frase * 0.5)
	# il fuoco che scoppietta (vicino a un falò o a un braciere acceso) e le campanelle del santuario
	_fondo("fuoco", 5.0, func(t: float) -> float:
		var soffio := _filtra(_rumore(), 0.06) * 1.6
		var scoppio := 0.0
		if randf() < 0.00025:
			_scoppio = 1.0
		_scoppio *= 0.9965
		scoppio = _rumore() * _scoppio * _scoppio * 0.9
		return soffio * (0.7 + 0.3 * sin(t * TAU * 0.6)) + scoppio)
	_fondo("campanelle", 8.0, func(t: float) -> float:
		var v := 0.0
		for nota in [[0.3, 2093.0], [1.1, 2637.0], [1.9, 3136.0], [2.2, 2349.0], [3.6, 2793.0], [4.4, 3520.0], [4.7, 2093.0], [5.9, 3136.0], [6.8, 2637.0]]:
			var dt := t - float(nota[0])
			if dt > 0.0 and dt < 1.4:
				v += (sin(dt * TAU * float(nota[1])) + 0.4 * sin(dt * TAU * float(nota[1]) * 2.76)) * exp(-dt * 5.0) * 0.22
		return v)
	# sottoterra (le Prove al chiuso): un soffio cupo e lento nella Cripta, il rombo della fornace nella Forgia
	_fondo("sotterraneo", 9.0, func(t: float) -> float:
		return _filtra(_rumore(), 0.012 + 0.006 * sin(t * TAU / 9.0)) * (5.0 + 1.6 * sin(t * TAU * 2.0 / 9.0)))
	_fondo("fornace", 6.0, func(t: float) -> float:
		var rombo := _filtra(_rumore(), 0.02) * (4.2 + 1.2 * sin(t * TAU / 3.0))
		return rombo + sin(t * TAU * 46.0) * 0.12 * (0.6 + 0.4 * sin(t * TAU / 6.0)))
	_verso("goccia", 1.5, func(t: float, _d: float) -> float:
		# la goccia e la sua eco contro i muri
		var v := 0.0
		for eco in [[0.0, 1.0], [0.19, 0.3], [0.41, 0.12]]:
			var dt := t - float(eco[0])
			if dt > 0.0:
				v += sin(dt * TAU * (1500.0 - 2600.0 * dt)) * exp(-dt * 26.0) * float(eco[1])
		return v * 0.5)
	_verso("martello", 2.2, func(t: float, _d: float) -> float:
		# un colpo d'incudine lontano: il battito e l'anello del ferro che si spegne, poi il rimbalzo
		var v := 0.0
		for colpo in [[0.0, 1.0], [0.34, 0.45]]:
			var dt := t - float(colpo[0])
			if dt > 0.0:
				v += (sin(dt * TAU * 1310.0) * 0.5 + sin(dt * TAU * 2470.0) * 0.3 + sin(dt * TAU * 3920.0) * 0.16) * exp(-dt * 7.0) * float(colpo[1])
				v += _rumore() * exp(-dt * 90.0) * 0.5 * float(colpo[1])
		return v * 0.4)
	_verso("lamento", 4.0, func(t: float, d: float) -> float:
		# il vento che passa in una fessura: quasi una voce
		var hz := 170.0 + 38.0 * sin(t * 1.7) + 5.0 * sin(t * 23.0)
		_f2 += hz / FREQ
		return (sin(_f2 * TAU) * 0.35 + _filtra(_rumore(), 0.05) * 1.2) * pow(sin(PI * t / d), 2.0) * 0.5)
	# versi
	_verso("gufo", 1.6, func(t: float, _d: float) -> float:
		return (_soffio(t, 0.0, 0.32, 392.0) + _soffio(t, 0.55, 0.6, 349.0)) * 0.6)
	_verso("lupo", 3.4, func(t: float, d: float) -> float:
		var hz := 300.0 + 230.0 * smoothstep(0.0, 0.9, t) - 120.0 * smoothstep(2.2, 3.4, t) + 6.0 * sin(t * 30.0)
		_f2 += hz / FREQ
		return (sin(_f2 * TAU) * 0.6 + sin(_f2 * TAU * 2.0) * 0.18 + _rumore() * 0.03) * sin(PI * t / d) * 0.6)
	_verso("campana", 4.5, func(t: float, _d: float) -> float:
		var v := 0.0
		for parziale in [[196.0, 1.0, 0.9], [392.4, 0.55, 1.4], [588.0, 0.35, 2.0], [823.0, 0.22, 3.0], [1180.0, 0.12, 4.5]]:
			v += sin(t * TAU * float(parziale[0])) * float(parziale[1]) * exp(-t * float(parziale[2]))
		return v * 0.42 * minf(1.0, t * 400.0))
	_voce = AudioStreamPlayer.new()
	add_child(_voce)


func _rumore() -> float:
	return randf() * 2.0 - 1.0


func _filtra(x: float, k: float) -> float:
	_f += (x - _f) * clampf(k, 0.005, 1.0)
	return _f


## Una nota soffiata (il verso del gufo): attacco e rilascio dolci.
func _soffio(t: float, inizio: float, durata: float, hz: float) -> float:
	if t < inizio or t > inizio + durata:
		return 0.0
	var u := (t - inizio) / durata
	return sin((t - inizio) * TAU * hz * (1.0 - 0.06 * u)) * sin(PI * u)


func _campione(n: int, f: Callable, coda := 0) -> PackedFloat32Array:
	var v := PackedFloat32Array()
	v.resize(n + coda)
	for i in range(n + coda):
		v[i] = float(f.call(float(i) / FREQ))
	return v


func _wav(v: PackedFloat32Array, n: int, anello: bool) -> AudioStreamWAV:
	var dati := PackedByteArray()
	dati.resize(n * 2)
	for i in range(n):
		dati.encode_s16(i * 2, int(clampf(v[i], -1.0, 1.0) * 30000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = FREQ
	w.stereo = false
	w.data = dati
	if anello:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = n
	return w


## Un fondo: si genera un po' più lungo e la coda si scioglie nell'inizio, così l'anello non ha lo stacco.
func _fondo(nome: String, durata: float, f: Callable) -> void:
	var n := int(durata * FREQ)
	var coda := int(0.35 * FREQ)
	_f = 0.0
	var v := _campione(n, f, coda)
	for i in range(coda):
		var k := float(i) / coda
		v[i] = v[i] * k + v[n + i] * (1.0 - k)
	var p := AudioStreamPlayer.new()
	p.stream = _wav(v, n, true)
	p.volume_db = -80.0
	add_child(p)
	p.play()
	_fondi[nome] = p


func _verso(nome: String, durata: float, f: Callable) -> void:
	var n := int(durata * FREQ)
	_f = 0.0
	_f2 = 0.0
	var v := PackedFloat32Array()
	v.resize(n)
	for i in range(n):
		v[i] = float(f.call(float(i) / FREQ, durata)) * minf(1.0, i / 60.0) * minf(1.0, (n - i) / 400.0)
	_versi[nome] = _wav(v, n, false)


func _volume(nome: String, quanto: float, dt: float) -> void:
	var p: AudioStreamPlayer = _fondi[nome]
	var meta := linear_to_db(clampf(quanto, 0.0001, 1.0))
	p.volume_db = lerpf(p.volume_db, meta, 1.0 - exp(-dt * 1.5))


func _suona_verso(nome: String, db: float, intonazione := 1.0) -> void:
	if not _versi.has(nome) or _voce.playing:
		return
	_voce.stream = _versi[nome]
	_voce.volume_db = db
	_voce.pitch_scale = intonazione
	_voce.play()


func _process(dt: float) -> void:
	if gioco == null or gioco.me == null or gioco.cielo == null:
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
	_volume("pioggia", 0.0 if dentro else pioggia * 0.42, dt)
	var grilli := n * (1.0 - clampf(pioggia * 2.0 + float(c.m.neve) * 2.0 + float(c.m.sabbia) * 2.0, 0.0, 1.0))
	_volume("grilli", 0.0 if (dentro or freddo or zona == "distesa" or zona == "arena") else grilli * 0.07, dt)
	# vicino a un fuoco acceso si sente scoppiettare; al santuario tintinnano le campanelle (di più col vento)
	var d_fuoco := INF
	if not dentro:
		for e: Entita in gioco.ents.values():
			if e.tipo == "n" and (String(e.info.get("role", "")) == "falo" or (String(e.info.get("role", "")) == "braciere" and int(e.info.get("st", 0)) == 1)):
				d_fuoco = minf(d_fuoco, Vector2(e.x - gioco.me.x, e.z - gioco.me.z).length())
	_volume("fuoco", 0.0 if d_fuoco > 22.0 else 0.3 * pow(1.0 - d_fuoco / 22.0, 1.5), dt)
	var d_camp := INF
	if not dentro:
		for l in Dati.gioco.get("LUOGHI", []):
			if String(l.tipo) == "santuario":
				d_camp = Vector2(float(l.x) - gioco.me.x, float(l.z) - gioco.me.z).length()
	_volume("campanelle", 0.0 if d_camp > 45.0 else (0.1 + vento * 0.2) * (1.0 - d_camp / 45.0), dt)
	# sottoterra: il fondo della Prova e ogni tanto un suono lontano (gocce e lamenti nella Cripta, incudini nella Forgia)
	var prova := ""
	if dentro and gioco.cripta != null and not Cripta.all_aperto(gioco.cripta.id_prova):
		prova = String(gioco.cripta.id_prova)
	_volume("sotterraneo", 0.0 if prova == "" else (0.2 if prova == "forgia" else 0.34), dt)
	_volume("fornace", 0.3 if prova == "forgia" else 0.0, dt)
	if prova != "":
		_prossimo_sotto -= dt
		if _prossimo_sotto <= 0.0:
			if prova == "forgia":
				_prossimo_sotto = randf_range(5.0, 14.0)
				_suona_verso("martello", randf_range(-26.0, -17.0), randf_range(0.82, 1.12))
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
