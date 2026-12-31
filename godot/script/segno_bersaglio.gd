class_name SegnoBersaglio
extends MeshInstance3D
## Chi si è scelto: quattro zampe di ferro laccato, da drago, escono da terra e gli si chiudono attorno. Girano piano, seguono il terreno e dicono anche se ci si arriva: strette e accese quando è a
## portata del colpo normale, aperte e più spente quando è lontano. Rosse di brace per chi si può colpire, d'oro pallido per gli altri (prima era un anello arancione piatto, uguale per tutti).
## Un disegno solo: dove stanno gli artigli lo calcola lo shader (segno_bersaglio.gdshader), qui si tengono il tempo e le quattro altezze del suolo.

const NEMICO := Color(1.0, 0.27, 0.05)
const AMICO := Color(0.95, 0.74, 0.36)
const GIRO := 0.32                       # radianti al secondo

static var _artigli: ArrayMesh

var _di := 0                              # id di chi si sta stringendo
var _t := 0.0                             # secondi da quando lo si è scelto
var _giro := 0.0
var _largo := 1.5
var _aperto := 1.0
var _luce := 0.0
var _giu := 1.0                           # 1 = sotto terra
var _dove := Vector3.ZERO


func _init() -> void:
	if _artigli == null:
		_artigli = _fai()
	mesh = _artigli
	var m := ShaderMaterial.new()
	m.shader = load("res://shader/segno_bersaglio.gdshader")
	material_override = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-9, -4, -9), Vector3(18, 9, 18))
	visible = false


## Da chiamare a ogni fotogramma: `chi` null = nessuno scelto.
func segui(chi: Entita, nemico: bool, a_portata: bool, dt: float) -> void:
	if chi == null:
		if not visible:
			return
		_di = 0
		_giu = minf(1.0, _giu + dt * 6.0)
		_luce = move_toward(_luce, 0.0, dt * 5.0)
		if _giu >= 1.0:
			visible = false
			return
	else:
		var largo := chi.raggio * 1.7 + 0.45
		if chi.id != _di:
			_di = chi.id
			_t = 0.0
			_giu = 1.0
			_aperto = 1.0 if a_portata else 1.26
			_largo = largo
			set_instance_shader_parameter(&"colore", NEMICO if nemico else AMICO)
		_largo = lerpf(_largo, largo, minf(1.0, dt * 8.0))
		_dove = chi.global_position
		_giu = maxf(0.0, _giu - dt * 7.0)
		_aperto = lerpf(_aperto, 1.0 if a_portata else 1.26, 1.0 - exp(-dt * 9.0))
		_luce = lerpf(_luce, 1.0 if a_portata else 0.55, 1.0 - exp(-dt * 9.0))
	visible = true
	_t += dt
	_giro = fposmod(_giro + dt * GIRO, TAU)
	# la stretta: partono larghi, chiudono un poco troppo e si assestano
	var morsa := 1.0 + 0.75 * exp(-_t * 11.0) - 0.16 * exp(-_t * 7.0) * sin(_t * 19.0)
	var r := _largo * _aperto * morsa
	var misura := clampf(0.60 + _largo * 0.26, 0.75, 2.3)
	global_position = _dove
	var quote := Vector4.ZERO
	for i in range(4):
		var a := _giro + TAU * i / 4.0
		quote[i] = clampf(Dati.altezza(_dove.x + sin(a) * r, _dove.z + cos(a) * r) - _dove.y, -3.0, 3.0) - 0.75 * misura * _giu
	set_instance_shader_parameter(&"stato", Vector4(_giro, r, misura, _luce + 1.4 * exp(-_t * 6.0) * float(_di != 0)))
	set_instance_shader_parameter(&"quote", quote)


## Quattro zampe: un artiglio grande al centro, due più piccoli ai lati, e la terra smossa ai piedi. x = di lato, y = su, z = in fuori (0 = sull'orlo).
## UV: quale zampa, quanto si è verso la punta. Colore: r = dorso (dove corre il filo d'oro), g = terra, b = taglio.
static func _fai() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	for z in range(4):
		_artiglio(st, z, 0.0, 0.0, 1.0 + rng.randf_range(-0.05, 0.05))
		_artiglio(st, z, 0.235, 0.36 + rng.randf_range(-0.05, 0.05), 0.62)
		_artiglio(st, z, -0.235, -0.36 + rng.randf_range(-0.05, 0.05), 0.66)
		for i in range(5):
			_zolla(st, z, Vector3(rng.randf_range(-0.30, 0.30), rng.randf_range(-0.02, 0.03), rng.randf_range(-0.05, 0.24)), rng.randf_range(0.05, 0.115), rng)
	return st.commit()


## Un artiglio ricurvo: esce da terra, si apre in fuori e torna con la punta verso il centro.
static func _artiglio(st: SurfaceTool, zampa: int, di_lato: float, gira: float, grande: float) -> void:
	const PASSI := 10
	var strada: Array[Vector2] = []          # (z, y)
	for i in range(PASSI + 1):
		var u := float(i) / PASSI
		var a := lerpf(-0.62, 2.12, u)
		strada.append(Vector2(-0.30 + 0.44 * cos(a) + 0.02, 0.27 + 0.44 * sin(a) * (1.06 - 0.10 * u)))
	var giri: Array = []
	for i in range(PASSI + 1):
		var u := float(i) / PASSI
		var t := (strada[mini(i + 1, PASSI)] - strada[maxi(i - 1, 0)]).normalized()
		var n := Vector2(t.y, -t.x)                                # in fuori: il dorso
		var w := 0.105 * pow(1.0 - u, 0.72) * (1.0 + 0.16 * sin(u * 9.0) * (1.0 - u)) + 0.002
		var fila: Array[Vector3] = []
		for q: Vector2 in [Vector2(0.0, -1.0), Vector2(0.52, -0.12), Vector2(0.40, 0.55), Vector2(0.0, 0.92), Vector2(-0.40, 0.55), Vector2(-0.52, -0.12)]:
			var p := strada[i] + n * q.y * w
			fila.append(Vector3(q.x * w, p.y, p.x) * grande)
		giri.append(fila)
	var b := Basis(Vector3.UP, gira)
	for i in range(PASSI):
		for k in range(6):
			var k1 := (k + 1) % 6
			var a0: Vector3 = giri[i][k]
			var a1: Vector3 = giri[i][k1]
			var b0: Vector3 = giri[i + 1][k]
			var b1: Vector3 = giri[i + 1][k1]
			var n := (a1 - a0).cross(b0 - a0).normalized()
			if n.length() < 0.5:
				n = Vector3.UP
			for v in [[a0, k, i], [b0, k, i + 1], [a1, k1, i], [a1, k1, i], [b0, k, i + 1], [b1, k1, i + 1]]:
				st.set_normal(b * n)
				st.set_uv(Vector2(zampa, float(v[2]) / PASSI))
				st.set_color(Color(1.0 if v[1] == 3 else 0.0, 0.0, 1.0 if v[1] == 0 else 0.0))
				st.add_vertex(b * (v[0] as Vector3) + Vector3(di_lato, 0.0, -absf(di_lato) * 0.10))


static func _zolla(st: SurfaceTool, zampa: int, dove: Vector3, misura: float, rng: RandomNumberGenerator) -> void:
	var p: Array[Vector3] = []
	for d: Vector3 in [Vector3.UP, Vector3.RIGHT, Vector3.BACK, Vector3.LEFT, Vector3.FORWARD, Vector3.DOWN]:
		p.append(dove + (d + Vector3(rng.randf_range(-0.35, 0.35), rng.randf_range(-0.2, 0.2), rng.randf_range(-0.35, 0.35))) * misura * Vector3(1.0, 0.72, 1.0))
	for f: Array in [[0, 1, 2], [0, 2, 3], [0, 3, 4], [0, 4, 1], [5, 2, 1], [5, 3, 2], [5, 4, 3], [5, 1, 4]]:
		var a := p[f[0]]
		var b := p[f[1]]
		var c := p[f[2]]
		var n := (c - a).cross(b - a).normalized()
		if n.dot((a + b + c) / 3.0 - dove) < 0.0:
			n = -n
			var q := b
			b = c
			c = q
		for v in [a, b, c]:
			st.set_normal(n)
			st.set_uv(Vector2(zampa, 0.0))
			st.set_color(Color(0.0, 1.0, 0.0))
			st.add_vertex(v)
