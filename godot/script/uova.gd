class_name Uova
extends Node3D
## Le lanterne del Borgo delle Braci sono uova, e dentro c'è qualcuno. Quando chi gioca passa a due passi si sveglia: i pezzi del guscio si scostano, la luce cresce e trema, l'ombra alza il
## capo, si volta e batte col becco; poi, rimasto solo, si riaddormenta. I movimenti li fa lo shader (borgo.gdshader, `desto`); qui si decide chi è sveglio e si muove la luce vera.
## Uno per villaggio. Chi è lontano non costa: due sguardi al secondo e basta.
##   var u := Uova.new(); radice.add_child(u); u.metti(mesh_della_lanterna, luce)

const SENTE := 2.9                # a quanti metri si accorgono di chi passa
const VISTA := 55.0               # oltre, dormono tutte
const COLPI: Array[String] = ["passo_legno_1", "passo_legno_3", "passo_legno_4"]

var _uova: Array[Scolpiti] = []
var _luci: Array[OmniLight3D] = []
var _energie: PackedFloat32Array = []
var _deste: PackedFloat32Array = []
var _battiti: PackedFloat32Array = []      # fra quanto il prossimo colpo di becco
var _attesa := 0.0
var _t := 0.0


## La luce è quella di `Edifici.luce_notte`: di qui in poi la governa questo nodo.
func metti(uovo: Scolpiti, luce: OmniLight3D) -> void:
	luce.remove_from_group("luci_notte")
	_uova.append(uovo)
	_luci.append(luce)
	_energie.append(float(luce.get_meta("energia", 3.0)))
	_deste.append(0.0)
	_battiti.append(0.6)


func _process(dt: float) -> void:
	_t += dt
	_attesa -= dt
	var chi := Tenebra.chi
	var lontano := not chi.is_finite() or chi.distance_to(global_position) > VISTA
	if lontano and _attesa > 0.0:
		return
	if lontano:
		_attesa = 0.5
	var notte := lerpf(0.1, 1.0, smoothstep(0.2, 0.7, Tenebra.buio))
	for i in range(_uova.size()):
		var uovo := _uova[i]
		var d := 99.0
		if not lontano:
			var p := uovo.global_position
			d = Vector2(p.x - chi.x, p.z - chi.z).length()
		var prima := _deste[i]
		var vuole := 1.0 if d < SENTE else 0.0
		if prima > 0.002 or vuole > 0.0:
			# si sveglia in fretta e si riaddormenta piano
			var ora := lerpf(prima, vuole, 1.0 - exp(-dt * (5.0 if vuole > prima else 0.9)))
			_deste[i] = ora if ora > 0.002 or vuole > 0.0 else 0.0
			uovo.set_instance_shader_parameter(&"desto", _deste[i])
			_battiti[i] -= dt
			if vuole > 0.0 and _battiti[i] <= 0.0:
				_battiti[i] = randf_range(0.10, 0.16) if randf() < 0.62 else randf_range(0.9, 2.4)      # tre o quattro colpi, e una pausa
				Suoni.qui(COLPI.pick_random(), uovo.global_position + Vector3(0, 1.6, 0), -15.0, randf_range(2.3, 2.7))
		var trema := 0.94 + 0.06 * sin(_t * 2.3 + float(i) * 1.9) + _deste[i] * (0.45 + 0.16 * sin(_t * 13.0 + float(i)) * sin(_t * 7.1))
		_luci[i].light_energy = _energie[i] * notte * trema
