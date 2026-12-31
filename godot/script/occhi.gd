class_name Occhi
extends Node3D
## Le lanterne della Rocca dei Bambù sono occhi. Finché non c'è nessuno guardano davanti a sé, socchiusi; quando chi gioca si avvicina si voltano piano verso di lui, le palpebre di ferro si
## scostano e la fessura si allarga come una pupilla, e la luce gli va dietro; quando se n'è andato restano un momento a guardare dov'era. Li muove lo shader (rocca.gdshader: `guarda`, `desto`);
## qui si decide dove guardano e si sposta la luce vera. Anche le orecchie di rame della pagoda stanno qui: si voltano verso chi cammina nella piazza, e quando c'è silenzio vanno per conto loro;
## e le canne appese ai fili, che ogni tanto si toccano. Uno per villaggio. Chi è lontano non costa: due sguardi al secondo e basta.
##   var o := Occhi.new(); radice.add_child(o); o.metti(mesh_della_lanterna, luce)

const VEDE := 13.0                # a quanti metri si voltano
const APRE := 8.5                 # …e cominciano ad aprirsi
const VISTA := 70.0               # oltre, dormono tutti
const SENTE := 48.0               # a quanti metri le orecchie sentono un passo

var _occhi: Array[Scolpiti] = []
var _luci: Array[OmniLight3D] = []         # (può mancare: gli occhi della porta la luce ce l'hanno dietro)
var _energie: PackedFloat32Array = []
var _posti: PackedVector3Array = []        # dove sta la luce quando l'occhio guarda davanti
var _giri: PackedFloat32Array = []         # di quanto si sono voltati, in radianti
var _desti: PackedFloat32Array = []
var _ricorda: PackedFloat32Array = []      # per quanto restano ancora voltati
var _giranti: PackedByteArray = []
var _larghi: PackedFloat32Array = []       # da quanto lontano si accorgono di chi arriva
var _orecchie: Array[Node3D] = []
var _tese: PackedFloat32Array = []         # dove vogliono voltarsi
var _svelte: PackedFloat32Array = []       # a che velocità si stanno voltando
var _ascolta: PackedFloat32Array = []      # fra quanto si muovono di nuovo da sé
var _canne: PackedVector3Array = []        # dove sono appese le canne che suonano
var _tocco := 4.0                          # fra quanto si toccano
var _tocchi := 0                           # …e quante volte ancora
var _dove_suona := Vector3.ZERO
var _prima := Vector3.INF
var _attesa := 0.0
var _t := 0.0


## La luce è quella di `Edifici.luce_notte`: di qui in poi la governa questo nodo. `gira`: l'occhio è appeso e si volta; sennò si allarga soltanto, quando si è a meno di `largo` metri.
func metti(occhio: Scolpiti, luce: OmniLight3D = null, gira := true, largo := 34.0) -> void:
	if luce != null:
		luce.remove_from_group("luci_notte")
	_occhi.append(occhio)
	_luci.append(luce)
	_energie.append(float(luce.get_meta("energia", 3.0)) if luce != null else 0.0)
	_posti.append(luce.position if luce != null else Vector3.ZERO)
	_giri.append(0.0)
	_desti.append(0.0)
	_ricorda.append(0.0)
	_giranti.append(1 if gira else 0)
	_larghi.append(VEDE if gira else largo)


## Un orecchio di rame sul suo perno: il cavo guarda +z.
func ascolta(orecchio: Node3D) -> void:
	_orecchie.append(orecchio)
	_tese.append(0.0)
	_svelte.append(0.0)
	_ascolta.append(1.0 + 1.7 * _orecchie.size())


## Le orecchie: chi cammina le fa voltare, una appena prima dell'altra; chi sta fermo non si sente, e dopo un po' tornano a frugare il silenzio, ognuna per conto suo.
func _tendi(dt: float, chi: Vector3) -> void:
	var passo := chi.distance_to(_prima) / maxf(dt, 0.001) if _prima.is_finite() and chi.is_finite() else 0.0
	_prima = chi
	for i in range(_orecchie.size()):
		var o := _orecchie[i]
		_ascolta[i] -= dt
		if passo > 1.2 and passo < 60.0 and chi.distance_to(global_position) < SENTE:
			if _ascolta[i] > 0.35 + 0.30 * i:
				_ascolta[i] = 0.12 + 0.30 * i                                  # ha sentito: fra un attimo si volta
			elif _ascolta[i] <= 0.0:
				var v := (o.get_parent() as Node3D).global_transform.affine_inverse() * chi - o.position
				_tese[i] = clampf(atan2(v.x, v.z), -1.9, 1.9)
				_ascolta[i] = 0.30
		elif _ascolta[i] <= -3.5:
			_tese[i] = randf_range(-0.9, 0.9)
			_ascolta[i] = randf_range(0.0, 5.0)
		var manca := _tese[i] - o.rotation.y
		if absf(manca) < 0.01 and absf(_svelte[i]) < 0.02:
			continue
		if absf(_svelte[i]) < 0.03 and absf(manca) > 0.35:
			Suoni.qui("passo_legno", o.global_position, -17.0, randf_range(0.50, 0.62))          # il perno
		_svelte[i] = lerpf(_svelte[i], clampf(manca * 2.2, -1.1, 1.1), 1.0 - exp(-dt * 4.0))
		o.rotation.y += _svelte[i] * dt


## Dove il vento fa toccare le canne appese (coordinate del villaggio).
func suonano(punti: PackedVector3Array) -> void:
	_canne.append_array(punti)


## Due o tre tocchi di canna, piano, da un filo qui vicino; poi per un po' niente.
func _tocca(dt: float, chi: Vector3) -> void:
	_tocco -= dt
	if _tocco > 0.0 or _canne.is_empty():
		return
	if _tocchi == 0:
		_dove_suona = to_global(_canne[randi() % _canne.size()])
		_tocchi = randi_range(2, 4)
	if _dove_suona.distance_to(chi) < 30.0:
		Suoni.qui("su_legno", _dove_suona, randf_range(-25.0, -20.0), randf_range(1.75, 2.35), 0)
	_tocchi -= 1
	_tocco = randf_range(0.13, 0.42) if _tocchi > 0 else randf_range(3.0, 9.0)


func _process(dt: float) -> void:
	_t += dt
	_attesa -= dt
	var chi := Tenebra.chi
	var lontano := not chi.is_finite() or chi.distance_to(global_position) > VISTA
	if lontano and _attesa > 0.0:
		return
	if lontano:
		_attesa = 0.5
	if not lontano:
		_tendi(dt, chi)
		_tocca(dt, chi)
	var notte := lerpf(0.1, 1.0, smoothstep(0.2, 0.7, Tenebra.buio))
	for i in range(_occhi.size()):
		var occhio := _occhi[i]
		var d := 99.0
		var verso := Vector3.ZERO
		if not lontano:
			verso = occhio.global_transform.affine_inverse() * chi
			d = Vector2(verso.x, verso.z).length()
		var largo := _larghi[i]
		var vuole := (1.0 - smoothstep(2.4, APRE, d)) if _giranti[i] == 1 else (1.0 - smoothstep(largo * 0.27, largo, d))
		var prima := _desti[i]
		if d < largo:
			_ricorda[i] = 2.4
		elif _ricorda[i] > 0.0:
			_ricorda[i] -= dt
		if absf(vuole - prima) > 0.002:
			_desti[i] = lerpf(prima, vuole, 1.0 - exp(-dt * (3.4 if vuole > prima else 1.1)))
			if _giranti[i] == 1 and prima < 0.22 and _desti[i] >= 0.22:
				Suoni.qui("su_metallo", occhio.global_position + Vector3(0, 1.7, 0), -29.0, randf_range(1.9, 2.2), 0)          # le palpebre di ferro
			occhio.set_instance_shader_parameter(&"desto", _desti[i])
		if _giranti[i] == 1 and (_ricorda[i] > 0.0 or absf(_giri[i]) > 0.004):
			var la := _giri[i]
			if d < largo and d > 0.35:
				la = atan2(verso.x, verso.z)
			elif _ricorda[i] <= 0.0:
				la = 0.0
			var passo := clampf(angle_difference(_giri[i], la) * 3.2, -2.2, 2.2) * dt          # si volta, non scatta
			if absf(passo) > 0.00005:
				_giri[i] = wrapf(_giri[i] + passo, -PI, PI)
				occhio.set_instance_shader_parameter(&"guarda", _giri[i])
		if _luci[i] != null:
			var davanti := Vector3(sin(_giri[i]), 0.0, cos(_giri[i])) * (0.62 + 0.30 * _desti[i])
			_luci[i].position = _posti[i] + davanti
			_luci[i].light_energy = _energie[i] * notte * (0.96 + 0.04 * sin(_t * 2.3 + float(i) * 1.9)) * (0.80 + 0.55 * _desti[i])
