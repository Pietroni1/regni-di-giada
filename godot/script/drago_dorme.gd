class_name DragoDorme
extends Node3D
## Il drago che fa da mura all'Approdo delle Nebbie dorme, col mento sul selciato della porta grande. Chi gli passa davanti lo sveglia appena: una palpebra si alza di una fessura, l'occhio lo
## segue per un momento, poi si richiude, e per un pezzo non ci casca più. Intanto respira: a ogni fiato gli esce il vapore dalle narici.
## Uno per villaggio, figlio della testa (assi suoi: il naso verso +z, y in alto). Le forme sono `drago_palpebra` e `drago_occhio`; l'iride la sposta lo shader (approdo.gdshader, `guarda`).

const SENTE := 8.5                # a quanti metri dal muso si accorge di chi passa
const LASCIA := 13.0              # oltre, si dimentica di lui
const VISTA := 60.0               # chi è più lontano non vede né palpebre né fiato
const SVEGLIO := 4.2              # quanto resta a guardare
const SAZIO := 16.0               # e quanto dorme prima di ricascarci
const FESSURA := 0.62             # di quanto gira la palpebra (radianti)
const FIATO := 6.4                # un respiro ogni tanti secondi

var _palpebre: Array[Node3D] = []
var _occhi: Array[Node3D] = []
var _aperti: PackedFloat32Array = [0.0, 0.0]
var _sguardi: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _fiati: Array[GPUParticles3D] = []
var _guarda := 0.0                # per quanto ancora guarda
var _pausa := 0.0
var _attesa := 0.0
var _t := 0.0


## `occhi`: il mezzo dei due occhi (dal .json), `assi`: l'asse che va da un angolo all'altro, il su e dove guarda l'occhio di destra; quello di sinistra è allo specchio.
func metti(occhi: Array, assi: Basis, narici: Array) -> void:
	for i in range(2):
		var lato := Node3D.new()
		lato.scale.x = 1.0 if i == 0 else -1.0
		add_child(lato)
		var orbita := Node3D.new()
		orbita.transform = Transform3D(assi, occhi[0])
		lato.add_child(orbita)
		var o := Scolpiti.crea("drago_occhio", orbita, Vector3.ZERO, 0.0, 1.0, {}, 34.0)
		o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		o.visible = false
		var p := Scolpiti.crea("drago_palpebra", orbita, Vector3.ZERO, 0.0, 1.0, {}, 34.0)
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_occhi.append(o)
		_palpebre.append(p)
	for n: Vector3 in narici:
		_fiati.append(_vapore(n))


## Il vapore di una narice: esce di fianco, si allarga e svanisce prima di arrivare in faccia a chi passa.
func _vapore(da: Vector3) -> GPUParticles3D:
	var f := Fuoco._fumo(0.20)
	f.amount = 14
	f.lifetime = 3.4
	f.preprocess = 0.0
	f.position = da
	f.visibility_range_end = 45.0
	var pm := f.process_material.duplicate() as ParticleProcessMaterial
	pm.direction = Vector3(signf(da.x) * 0.72, 0.10, 0.70)
	pm.spread = 9.0
	pm.initial_velocity_min = 0.55
	pm.initial_velocity_max = 0.95
	pm.damping_min = 0.22
	pm.damping_max = 0.32
	pm.gravity = Vector3(0.0, 0.07, 0.0)
	var gr := Gradient.new()
	gr.offsets = PackedFloat32Array([0.0, 0.18, 1.0])
	gr.colors = PackedColorArray([Color(0.82, 0.95, 0.94, 0.0), Color(0.82, 0.95, 0.94, 0.26), Color(0.90, 0.98, 1.0, 0.0)])
	var gt := GradientTexture1D.new()
	gt.gradient = gr
	pm.color_ramp = gt
	f.process_material = pm
	f.emitting = false
	add_child(f)
	return f


func _process(dt: float) -> void:
	_t += dt
	_attesa -= dt
	var chi := Tenebra.chi
	var lontano := not chi.is_finite() or chi.distance_to(global_position) > VISTA
	if lontano:
		if _attesa <= 0.0:
			_attesa = 0.5
			for f in _fiati:
				f.emitting = false
		return
	# il fiato: esce per un terzo del respiro
	var fuori := fmod(_t, FIATO) < FIATO * 0.36
	for f in _fiati:
		f.emitting = fuori
	var qui := to_local(chi + Vector3(0, 1.45, 0))
	var d := Vector2(qui.x, qui.z - 1.2).length()
	_pausa = maxf(0.0, _pausa - dt)
	if d > LASCIA:
		_guarda = minf(_guarda, 0.4)
	elif d < SENTE and _guarda <= 0.0 and _pausa <= 0.0:
		_guarda = SVEGLIO
		_pausa = SVEGLIO + SAZIO
		Suoni.qui("orso_avvisa", to_global(Vector3(0, 1.2, 3.2)), -17.0, randf_range(0.42, 0.48))
	_guarda = maxf(0.0, _guarda - dt)
	for i in range(2):
		# di fianco si apre l'occhio da quella parte; chi sta davanti al naso li vede aprirsi tutti e due
		var lato := qui.x * (1.0 if i == 0 else -1.0)
		var vuole := 1.0 if _guarda > 0.0 and lato > -1.1 else 0.0
		var prima := _aperti[i]
		if prima < 0.002 and vuole < 0.5:
			continue
		var ora := lerpf(prima, vuole, 1.0 - exp(-dt * (2.6 if vuole > prima else 1.5)))
		_aperti[i] = ora if ora > 0.002 or vuole > 0.0 else 0.0
		# un battito, a metà dello sguardo
		var batte := 1.0 - 0.9 * exp(-pow((_guarda - SVEGLIO * 0.45) / 0.09, 2.0))
		_palpebre[i].rotation.x = -FESSURA * _aperti[i] * batte
		_occhi[i].visible = _aperti[i] > 0.0
		var v := (_occhi[i].get_parent() as Node3D).to_local(chi + Vector3(0, 1.45, 0))
		var verso := Vector2(v.x, v.y) / maxf(v.length(), 0.5)
		_sguardi[i] = _sguardi[i].lerp(Vector2(clampf(verso.x * 0.62, -0.52, 0.52), clampf(verso.y * 0.5, -0.26, 0.16)), 1.0 - exp(-dt * 5.0))
		(_occhi[i] as Scolpiti).set_instance_shader_parameter(&"guarda", _sguardi[i])
		(_occhi[i] as Scolpiti).set_instance_shader_parameter(&"desta", _aperti[i])
