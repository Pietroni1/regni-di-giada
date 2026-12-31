class_name Bestia
extends Personaggio
## Quadrupedi (mostri.glb, animali.glb) e creature importate (creatura_*.glb). I gesti li disegna e li misura tools/gesti/bestie.py
## (dati/gesti_bestie.json); qui sta quello che un gesto deve sapere del resto del gioco. Una bestia non ha l'albero delle persone: il
## gesto le prende tutto il corpo, zampe comprese. Perciò:
##  - il server non la ferma per attaccare: appena il bersaglio si allontana la rimette a inseguire. Finché si sposta le zampe corrono sotto
##    il gesto (Zampe), e dato il colpo non finisce di ricomporsi: passa sfumando alla corsa. Prima scivolava sull'erba in posa;
##  - il lancio dura quanto dice il server: si carica, tiene la posa (`tieni` nelle misure) e scatta nell'istante in cui parte il colpo;
##  - un colpo preso mentre corre o mentre attacca non le cambia il gesto: la schiena cede e torna (Scossa);
##  - il morso che prende qualcuno si ferma un istante lì, come le armi di chi gioca (`ferma_sul_colpo`, lo chiede gioco.gd);
##  - passo e corsa di mostri.glb hanno una velocità loro (`va` nelle misure: quanto terreno fa la zampa piantata): il ritmo si regola su quella
##    e sulla taglia, così le zampe non pattinano, e una bestia enorme che insegue piano va al passo invece di galoppare al rallentatore.
## I tempi si contano coi fotogrammi (dt), non con l'orologio: un filmato lento o un fermo immagine non li sfasa.

var durata_lancio := 0.0         # quanto prepara il suo lancio, in secondi (mostri.gd lo legge nei dati); 0 = non si sa
var ingrandita := 0.0            # quante volte è più grande del suo disegno in mostri.glb (0 = passo e corsa non sono misurati)
var _vanno := {}                 # passo e corsa → metri al secondo che fanno al ritmo in cui sono disegnati
var _passati := 0.0              # da quanti secondi è in corso il gesto …
var _arriva := 0.0               # … e dopo quanti arriva a segno
var _tiene := false              # sta preparando un lancio
var _tieni := Vector2.ZERO       # … da quando a quando il disegno si può stirare
var _scocca := 0.0               # … quando arriva a segno il disegno, non stirato
var _ferma := 0.0                # secondi rimasti di sosta sul colpo dato …
var _fermata := false            # … una volta sola per gesto
var _zampe: Zampe = null
var _scossa: Scossa = null
var _sobbalzo_fra := 0.0         # secondi prima di un altro sobbalzo di tutto il corpo (i colossi ne fanno pochi)
var _fuochi: Tween = null        # i lumi delle volpi che si spengono o si riaccendono
static var _coro := {}           # specie → l'ultimo attacco partito (vedi non_in_coro)


func _init() -> void:
	_att_i = randi() % 2          # un branco non attacca tutto con lo stesso gesto


func fai(n: String, entro := 0.0) -> float:
	_tiene = false
	_ferma = 0.0
	_fermata = false
	_passati = 0.0
	if player != null:
		player.speed_scale = 1.0
		if _zampe == null:
			_zampe = Zampe.su(self)
		_zampe.comincia(self, _nome(n))
	_arriva = super.fai(n, entro)
	return _arriva


func muovi(velocita: float, dt: float) -> void:
	_sobbalzo_fra = maxf(0.0, _sobbalzo_fra - dt)
	if _ferma > 0.0 and not morto:
		_ferma -= dt
		if _ferma <= 0.0:
			player.speed_scale = 1.0
	var gesto := _blocco > 0.0 and not morto
	if gesto:
		_passati += dt
		if _tiene and _passati < _arriva:
			_stira()
		elif velocita > 0.8 and _passati > _arriva + 0.1:
			_lascia()
	if _scossa != null:
		_scossa.passa(dt, clampf((_passati - _tieni.x) / maxf(0.1, _arriva - _tieni.x), 0.0, 1.0) if _tiene and _blocco > 0.0 and _passati < _arriva else 0.0)
	super.muovi(velocita, dt)
	if _zampe != null:
		_zampe.passa(self, dt, velocita, gesto)


# ------------------------------------------------------------------ passo e corsa
## Quanti metri al secondo fa quell'andatura, grande com'è, al ritmo in cui è disegnata (0 = non si sa).
func _va(quale: String) -> float:
	if not _vanno.has(quale):
		_vanno[quale] = float(Gesti.di(quale, famiglia).get("va", 0.0)) * ingrandita
	return _vanno[quale]


## Quella delle due che a questa velocità è meno lontana dal suo ritmo; chi già corre continua anche un poco sotto.
func andatura(velocita: float) -> String:
	var meta := sqrt(_va(_cammina) * _va(_corsa))
	if meta <= 0.0:
		return super.andatura(velocita)
	return _corsa if velocita > meta * (0.9 if _base == _corsa else 1.0) else _cammina


func ritmo_di(quale: String, velocita: float) -> float:
	var va := _va(quale)
	return clampf(velocita / va, 0.35, 1.7) if va > 0.0 else super.ritmo_di(quale, velocita)


## Lascia il gesto dov'è: al prossimo passo di `muovi` si sfuma in quello che deve fare (fermarsi, camminare, correre).
func _lascia() -> void:
	_tiene = false
	_ferma = 0.0
	_blocco = 0.0
	_base = ""
	_fine_gesto = 0


# ------------------------------------------------------------------ il colpo dato
## Colpisce col corpo: vedi `Personaggio.da_vicino`.
func da_vicino() -> bool:
	return true


## Il morso, la zampa, il pugno sono arrivati addosso a qualcuno: per `secondi` il gesto resta lì, poi riprende.
func ferma_sul_colpo(secondi: float) -> void:
	if morto or _tiene or _fermata or _blocco <= 0.0 or player == null or absf(_passati - _arriva) > 0.12:
		return
	_fermata = true
	_ferma = secondi
	_blocco += secondi
	_da_libero += int(secondi * 1000.0)
	_fine_gesto += int(secondi * 1000.0)
	player.speed_scale = 0.04


# ------------------------------------------------------------------ il lancio
func lancia() -> float:
	return _prepara_per(durata_lancio)


func prepara_lancio(ms: float) -> void:
	_prepara_per(ms / 1000.0)


func _prepara_per(quanto: float) -> float:
	scuoti(0.0, -6.0)
	var segno := fai(_lancio)
	var tieni: Array = Gesti.di(_lancio, famiglia).get("tieni", [])
	if tieni.size() != 2 or segno <= 0.0:
		return segno                             # chi non ha un lancio suo fa l'attacco
	_tiene = true
	_tieni = Vector2(float(tieni[0]), float(tieni[1]))
	_scocca = segno
	_sposta(maxf(quanto, segno) - segno)         # (nessun lancio dei mostri dura meno del gesto: 1,2 s)
	if _scossa == null:
		_scossa = Scossa.su(self)
	return _arriva


## Il colpo del lancio arriva dopo (o prima, se negativo) di quanto detto.
func _sposta(di: float) -> void:
	_arriva += di
	_blocco += di
	_a_segno += int(di * 1000.0)
	_da_libero += int(di * 1000.0)
	_fine_gesto += int(di * 1000.0)


## Il disegno del lancio si stira solo fra `tieni`: prima e dopo va alla sua velocità, lì in mezzo quanto basta per arrivare in tempo.
func _stira() -> void:
	var p := player.current_animation_position
	var manca := _arriva - _passati
	var vel := 1.0
	if p < _tieni.y:
		var dopo := _scocca - _tieni.y           # lo scatto: da quando smette di tenere a quando arriva a segno
		if p >= _tieni.x:
			vel = clampf((_tieni.y - p) / maxf(manca - dopo, 0.01), 0.02, 1.5)
	elif p < _scocca:
		vel = clampf((_scocca - p) / maxf(manca, 0.01), 0.7, 1.5)
	player.speed_scale = vel


## Il server fa partire il colpo: chi lo stava ancora tenendo scatta adesso.
func _scatta() -> void:
	var dopo := _scocca - _tieni.y
	var troppo := (_arriva - _passati) - dopo
	if troppo > 0.05:
		_sposta(-troppo)
		if player.current_animation_position < _tieni.y:
			player.seek(_tieni.y)


## Il colpo di un lancio (`slam`, o il suo proiettile) arriva dal gioco come un attacco: il gesto c'è già, non ne parte un altro.
func attacca() -> float:
	if _tiene and _blocco > 0.0 and _passati < _arriva + 0.5:
		_scatta()
		return maxf(0.0, _arriva - _passati)
	non_in_coro(self)
	return super.attacca()


## Due compagni che partono nello stesso istante farebbero lo stesso gesto insieme per tutto lo scontro, come allo specchio: il secondo fa
## l'altro. (Vale anche per le figure mosse da codice.)
static func non_in_coro(c: Personaggio) -> void:
	if c.attacchi.size() < 2 or not c.is_inside_tree():
		return
	var specie := "%s %s" % [c.get_script().get_instance_id(), c.famiglia]
	var ora := Engine.get_process_frames()
	var prima: Array = _coro.get(specie, [])          # [gesto, fotogramma, dove]
	if prima.size() == 3 and prima[0] == c.attacchi[c._att_i % c.attacchi.size()] and ora - int(prima[1]) < 14 and c.global_position.distance_to(prima[2]) < 6.0:
		c._att_i += 1
	_coro[specie] = [c.attacchi[c._att_i % c.attacchi.size()], ora, c.global_position]


## La Postura spezzata: niente di quello che stava facendo conta più.
func cede(ms: float) -> void:
	_tiene = false
	_ferma = 0.0
	_passati = 0.0
	_arriva = ms / 1000.0
	super.cede(ms)


## Un lancio interrotto: si torna in piedi sfumando.
func smetti() -> void:
	super.smetti()
	if _tiene and _passati < _arriva:
		_lascia()


# ------------------------------------------------------------------ i colpi presi
func colpito() -> void:
	if morto:
		return
	if _blocco > 0.0 or _muove or _sobbalzo_fra > 0.0:
		if _scossa == null:
			_scossa = Scossa.su(self)
		_scossa.urto()
		return
	super.colpito()
	_arriva = -0.1                               # chi riparte lo lascia subito
	_sobbalzo_fra = 0.5 + altezza * 0.4


## Muore anche a metà di un attacco, con la zampa per aria: il gesto si ferma dov'è e si sfuma più a lungo (la zampa saltava a terra in
## sei fotogrammi, o finiva il colpo da morta).
func muori() -> void:
	if morto:
		return
	_lumi(false)
	if cavo != "":                               # i giganti scolpiti: vanno in pezzi dove sono, come i guerrieri vuoti
		if _scossa != null:
			_scossa.ferma()
		_tiene = false
		super.muori()
		return
	if player == null or not player.has_animation(_nome("morte")):
		super.muori()
		return
	_segno_elite(false)
	player.speed_scale = 1.0
	if _blocco > 0.0 and player.current_animation != "":
		player.play(player.current_animation, 0.0, 0.0)
	player.play(_nome("morte"), 0.26 if _blocco > 0.0 else 0.14)
	morto = true
	_tiene = false
	if _scossa != null:
		_scossa.ferma()


func rialza() -> void:
	super.rialza()
	_lumi(true)


## I fuochi che si porta dietro (le volpi: `fuoco` nella ricetta di mostri.gd; il cane di brace: `tizzone`): quando muore si spengono, quelli delle volpi raccogliendosi sopra di lei. Il segno
## `fuoco` può essere il nome del parametro della pelle da spegnere (la Madre delle Canne, che ha la pelle dei capi scolpiti); di solito è `vivo`.
func _lumi(accesi: bool) -> void:
	if not has_meta("fuoco") or scheletro == null:
		return
	if _fuochi != null:
		_fuochi.kill()
	var a := 1.0 if accesi else 0.0
	_fuochi = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_fuochi.tween_method(_vivi, 1.0 - a, a, 0.3 if accesi else 1.1)


func _vivi(quanto: float) -> void:
	var nome := String(get_meta("fuoco")) if get_meta("fuoco") is String else "vivo"
	for n in scheletro.get_children():
		if n is MeshInstance3D:
			(n as MeshInstance3D).set_instance_shader_parameter(nome, quanto)
		elif n is BoneAttachment3D:                    # le faville del cane di brace
			for f in n.get_children():
				if f is CPUParticles3D:
					(f as CPUParticles3D).emitting = quanto > 0.5


## Le zampe di chi attacca mentre si sposta: vengono dal passo o dalla corsa insieme al bacino, e la schiena si torce di quanto manca perché il
## davanti resti quello del gesto. In piedi sono le due gambe; a quattro zampe quelle di dietro, e davanti quelle che non stanno colpendo. Chi morde
## corre con tutte e quattro: allora tutto il tronco è quello della corsa, e del gesto restano collo, testa e bocca, puntati dove li vuole lui.
class Zampe:
	extends SkeletonModifier3D
	const SFUMA := 0.14
	const PASSAGGIO := 0.25        # più della sfumatura con cui il corpo torna alla corsa
	var _ossa := {}                # nome qualunque → indice (bacino, schiena, e le zampe: dietro, sinistra, destra)
	var _giri := {}                # animazione → { a, osso: traccia…, "posto": traccia della posizione del bacino }
	var _corrono: Array = []       # le ossa che stavolta corrono
	var _torce := 0.9              # radianti che la schiena può torcersi …
	var _morde := false            # il gesto è della testa: corrono tutte e quattro
	var _giro := ""                # passo o corsa
	var _fase := 0.0
	var _peso := 0.0
	var _dopo := 0.0               # secondi da quando il gesto è finito e la corsa è ripartita

	static func su(p: Personaggio) -> Zampe:
		var z := Zampe.new()
		var sk := p.scheletro
		if sk.find_bone("Hips") >= 0:
			z._ossa = {"bacino": [sk.find_bone("Hips")], "schiena": [sk.find_bone("Spine02")], "dietro": z._trova(sk, ["LeftUpLeg", "LeftLeg", "LeftFoot", "LeftToeBase", "RightUpLeg", "RightLeg", "RightFoot", "RightToeBase"])}
		else:
			z._ossa = {"bacino": z._trova(sk, ["hips"]), "schiena": z._trova(sk, ["spine"]), "dietro": z._trova(sk, ["leg_bL_up", "leg_bL_low", "paw_bL", "leg_bR_up", "leg_bR_low", "paw_bR"]),
				"sinistra": z._trova(sk, ["leg_fL_up", "leg_fL_low", "paw_fL"]), "destra": z._trova(sk, ["leg_fR_up", "leg_fR_low", "paw_fR"]), "petto": z._trova(sk, ["chest"])[0], "collo": z._trova(sk, ["neck"])[0], "coda": z._trova(sk, ["tail1"])[0]}
		z.active = false
		sk.add_child(z)
		return z

	func _trova(sk: Skeleton3D, nomi: Array) -> Array:
		return nomi.map(func(n: String) -> int: return Destrieri.osso(sk, n) if sk.find_bone(n) < 0 else sk.find_bone(n)).filter(func(i: int) -> bool: return i >= 0)

	func _tracce(p: Personaggio, nome: String) -> Dictionary:
		if not _giri.has(nome):
			var a := p.player.get_animation(nome)
			var r := {"a": a, "posti": {}}
			for i in range(a.get_track_count()):
				var osso := p.scheletro.find_bone(a.track_get_path(i).get_concatenated_subnames())
				if a.track_get_type(i) == Animation.TYPE_ROTATION_3D:
					r[osso] = i
				elif a.track_get_type(i) == Animation.TYPE_POSITION_3D:
					r.posti[osso] = i                         # il bacino, e le spalle che scivolano sul torace
			_giri[nome] = r
		return _giri[nome]

	## Parte un gesto: chi corre resta al passo in cui era, e si sceglie quali zampe lasciargli.
	func comincia(p: Personaggio, gesto: String) -> void:
		var ora := String(p.player.current_animation)
		if ora == p._corsa or ora == p._cammina:
			_giro = ora
			_fase = p.player.current_animation_position / p.player.get_animation(ora).length
			_peso = 1.0                                       # sta già correndo: le zampe non se ne accorgono (sfumando affondavano)
		_corrono = (_ossa.dietro as Array).duplicate()
		_torce = 0.9
		_morde = false
		if not _ossa.has("destra") or not p.player.has_animation(gesto):
			return
		_torce = 0.9
		var m := Gesti.di(gesto, p.famiglia)
		_morde = String(m.get("osso", "head")) == "head"
		var alza: Array = m.get("alza", [])                      # quelle che il gesto stacca da terra
		for lato: String in ["sinistra", "destra"]:
			if _morde or not ("paw_fL" if lato == "sinistra" else "paw_fR") in alza:
				_corrono.append_array(_ossa[lato])

	func passa(p: Personaggio, dt: float, velocita: float, gesto: bool) -> void:
		var corre := gesto and p._blocco > 0.0 and velocita > (0.5 if _peso > 0.0 else 0.8)
		if _peso <= 0.0 and not corre:
			active = false
			return
		if _peso <= 0.0 or _giro == "":
			_giro = p.andatura(velocita * 1.5)                # (sta prendendo velocità)
		var a := p.player.get_animation(_giro)
		if String(p.player.current_animation) == _giro:
			# il gesto è finito e riparte la corsa: dal passo in cui sono le zampe, che la seguono finché tutto il corpo non è tornato lì
			if gesto:
				p.player.seek(_fase * a.length)
				_dopo = 0.0
			_dopo += dt
			_fase = fposmod((p.player.current_animation_position + dt * p.player.speed_scale) / a.length, 1.0)      # (il lettore avanza dopo di noi)
			_peso = 0.0 if _dopo > PASSAGGIO else _peso
		else:
			_fase = fposmod(_fase + dt / a.length * p.ritmo_di(_giro, velocita), 1.0)
			_peso = move_toward(_peso, 1.0 if corre else 0.0, dt / SFUMA)
		influence = smoothstep(0.0, 1.0, _peso)
		active = _peso > 0.0
		if active:
			_tracce(p, _giro)

	func _process_modification() -> void:
		var sk := get_skeleton()
		var bacino: int = (_ossa.bacino as Array)[0]
		if sk == null or not _giri.has(_giro) or not (_giri[_giro] as Dictionary).has(bacino):
			return
		var g: Dictionary = _giri[_giro]
		var a: Animation = g.a
		var posti: Dictionary = g.posti
		var t := _fase * a.length
		var schiena: int = (_ossa.schiena as Array)[0]
		var petto: int = _ossa.get("petto", -1)
		var era := sk.get_bone_pose_rotation(bacino)
		var qui := a.rotation_track_interpolate(g[bacino], t)
		var davanti := sk.get_bone_global_pose(petto) if petto >= 0 else Transform3D()          # il petto come lo vuole il gesto
		var collo := davanti.basis.get_rotation_quaternion() * sk.get_bone_pose_rotation(_ossa.collo) if petto >= 0 else Quaternion()
		var coda := era * sk.get_bone_pose_rotation(_ossa.coda) if petto >= 0 else Quaternion()
		var storto := Quaternion.IDENTITY                                                      # quanto il petto è girato diversamente dalla corsa
		if posti.has(bacino):
			# l'altezza è quella della corsa (sennò le zampe affondano); avanti e di lato comanda il gesto: l'affondo si deve vedere
			var posto := sk.get_bone_pose_position(bacino)
			sk.set_bone_pose_position(bacino, Vector3(posto.x, a.position_track_interpolate(posti[bacino], t).y, posto.z))
		sk.set_bone_pose_rotation(bacino, qui)
		if petto < 0:
			var voluto := qui.slerp(era, minf(1.0, _torce / maxf(0.001, qui.angle_to(era))))
			sk.set_bone_pose_rotation(schiena, qui.inverse() * voluto * sk.get_bone_pose_rotation(schiena))
		else:
			_volta(sk, _ossa.coda, sk.get_bone_global_pose(bacino), coda)
		if petto >= 0 and _morde:
			for i: int in [schiena, petto]:
				sk.set_bone_pose_rotation(i, a.rotation_track_interpolate(g[i], t))
			_volta(sk, _ossa.collo, sk.get_bone_global_pose(petto), collo)
		elif petto >= 0:
			# la schiena fa da ponte fra il bacino che corre e il petto, che resta all'altezza e nel verso del gesto; se davanti una zampa corre la sua
			# spalla non sta mai più bassa che correndo (non ci starebbe), e la zampa va giù dritta come nella corsa, comunque stia il petto
			var da := sk.get_bone_global_pose(schiena)
			var dorso := qui * a.rotation_track_interpolate(g[schiena], t)
			var torace := dorso * a.rotation_track_interpolate(g[petto], t)
			var alto := davanti.origin.y
			for i: int in _corrono:
				if sk.get_bone_parent(i) == petto and posti.has(i):
					var spalla := a.position_track_interpolate(posti[i], t)
					alto = maxf(alto, (da.origin + dorso * sk.get_bone_pose_position(petto) + torace * spalla - davanti.basis * spalla).y)
			var asta := da.basis * sk.get_bone_pose_position(petto)
			var su := asin(clampf((alto - da.origin.y) / Vector2(asta.y, asta.z).length(), -0.95, 0.95)) - atan2(asta.y, asta.z)
			_volta(sk, schiena, sk.get_bone_global_pose(bacino), Quaternion(Vector3.LEFT, su) * da.basis.get_rotation_quaternion())
			_volta(sk, petto, sk.get_bone_global_pose(schiena), davanti.basis.get_rotation_quaternion())
			storto = sk.get_bone_global_pose(petto).basis.get_rotation_quaternion().inverse() * torace
		for i: int in _corrono:
			if g.has(i):
				var gira := a.rotation_track_interpolate(g[i], t)
				sk.set_bone_pose_rotation(i, storto * gira if sk.get_bone_parent(i) == petto else gira)
			if posti.has(i):
				sk.set_bone_pose_position(i, a.position_track_interpolate(posti[i], t))

	## Gira un osso finché guarda come `voluto` (nello spazio dello scheletro), al più di `_torce` da com'è.
	func _volta(sk: Skeleton3D, osso: int, padre: Transform3D, voluto: Quaternion) -> void:
		var suo := sk.get_bone_pose_rotation(osso)
		var nuovo := padre.basis.get_rotation_quaternion().inverse() * voluto
		sk.set_bone_pose_rotation(osso, suo.slerp(nuovo, minf(1.0, _torce / maxf(0.001, suo.angle_to(nuovo)))))


## La schiena che cede a un colpo e torna: una molla sopra l'animazione in corso, spenta quando è ferma. Trema mentre si trattiene un lancio.
class Scossa:
	extends SkeletonModifier3D
	const TIRA := 300.0            # la molla: un'oscillazione in un terzo di secondo, quasi tutta spenta alla prima
	const FRENA := 19.0
	var ossa: Array = []           # [indice, quota del piegamento]
	var forza := 1.0               # quanto si piega (i colossi poco)
	var _x := Vector2.ZERO         # radianti: indietro, di lato
	var _v := Vector2.ZERO
	var _t := 0.0
	var _trema := 0.0

	static func su(p: Personaggio) -> Scossa:
		var s := Scossa.new()
		var importata := p.scheletro.find_bone("Hips") >= 0
		for coppia in [["Spine02", 0.2], ["Spine01", 0.25], ["Spine", 0.25], ["neck", 0.3]] if importata else [["spine", 0.25], ["chest", 0.35], ["neck", 0.4]]:
			var i := p.scheletro.find_bone(coppia[0]) if importata else Destrieri.osso(p.scheletro, coppia[0])
			if i >= 0:
				s.ossa.append([i, coppia[1]])
		s.forza = clampf(2.4 / maxf(1.0, p.altezza * p.scale.y), 0.5, 1.0) * (1.5 if importata else 1.0)      # (in piedi la schiena è più corta)
		s.active = false
		p.scheletro.add_child(s)
		return s

	func urto() -> void:
		_v += Vector2(12.5, randf_range(-7.0, 7.0)) * forza          # la testa va indietro di un 5% dell'altezza, in 4 fotogrammi
		active = true

	func ferma() -> void:
		_x = Vector2.ZERO
		_v = Vector2.ZERO
		_trema = 0.0
		active = false

	## `trattiene`: 0 … 1 quanto è vicino lo scatto di un lancio.
	func passa(dt: float, trattiene: float) -> void:
		var d := minf(dt, 0.05)
		_t += d
		_trema = trattiene
		if not active and trattiene <= 0.0:
			return
		_v += (-_x * TIRA - _v * FRENA) * d
		_x = (_x + _v * d).limit_length(0.32 * forza)
		active = trattiene > 0.0 or _x.length() > 0.001 or _v.length() > 0.02

	func _process_modification() -> void:
		var sk := get_skeleton()
		if sk == null:
			return
		var su := _x.x + 0.02 * _trema * _trema * sin(_t * 58.0)
		for o in ossa:
			var qui := sk.get_bone_global_pose(o[0]).basis.inverse()
			var gira := Quaternion((qui * Vector3.RIGHT).normalized(), -su * float(o[1])) * Quaternion((qui * Vector3.UP).normalized(), _x.y * float(o[1]))
			sk.set_bone_pose_rotation(o[0], sk.get_bone_pose_rotation(o[0]) * gira)
