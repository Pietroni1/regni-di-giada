class_name Salita
extends Node3D
## Salire di livello. La leggenda della carpa che risale la cascata, passa la porta e diventa drago: ai piedi si apre l'acqua, una carpa d'oro sale a spirale attorno a chi è salito; sopra la sua testa
## compare la porta, la carpa ci passa dentro e di là esce un drago che se ne va in cielo, mentre ricadono le scaglie. (Era un cerchio di rune con una colonna di luce.)
## La carpa e l'acqua le piega lo shader lungo la strada del drago (Tecniche.Drago.punto): stessa formula qui, in fx_carpa e in fx_rivolo.

const ORO := Color(1.0, 0.72, 0.22)
const CREMA := Color(1.0, 0.95, 0.78)
const ACQUA := Color(0.27, 0.57, 0.66)
const LARGO := 1.75          # raggio della spirale ai piedi (in cima è il 40%)
const GIRI := 1.05
const SALE := 1.10           # secondi per arrivare alla porta
const LUNGA := 1.45          # la carpa, dal muso alla coda (senza veli)

## L'ultima volta (livello 65, shared/ultimo.js) è tutto più grande e più lento, e il drago non se ne va: scende attorno a chi è salito e resta con lui (drago_fedele.gd).
const GRANDE := 1.85
const LENTA := 0.62
const RESTA_FRA := 4.55       # secondi dall'inizio: quando il drago grande è diventato quello piccolo

const PORTA := 0.86          # misura della porta (la forma è larga due metri e venti di gronda)

static var _carpa: Mesh
static var _vano: Mesh
static var _canale: ArrayMesh

var ultima := false
var alto := 3.45             # dal suolo alla porta (in sella un metro più su)
var _t := 0.0
var _passata := false
var _aperta := false
var _fx: Effetti
var _chi: Entita
var _m_carpa: ShaderMaterial
var _m_acqua: ShaderMaterial


static func parti(fx: Effetti, chi: Entita, ultima := false) -> void:
	var s := Salita.new()
	s._fx = fx
	s.ultima = ultima
	s._chi = chi
	if ultima:
		s.scale = Vector3.ONE * GRANDE
		DragoFedele.aspetta(chi, RESTA_FRA)
	s.position = chi.global_position
	if chi.sella > 0:
		s.alto += 1.0
	# la porta si vede di tre quarti da chi guarda, e la carpa ci passa allontanandosi
	var cam := fx.get_viewport().get_camera_3d()
	var via := s.punto(1.0) - s.punto(0.985)
	var guarda := -cam.global_basis.z if cam != null else Vector3.FORWARD
	s.rotation.y = atan2(guarda.x, guarda.z) + (0.5 if randf() < 0.5 else -0.5) - atan2(via.x, via.z)
	fx.add_child(s)
	# da qui in poi non segue chi è salito: è un momento, non un'aura
	fx.gocce(chi.global_position + Vector3(0, 0.15, 0), Color(0.40, 0.59, 0.66), 26)
	Tecniche.onda(fx, chi.global_position, Vector3.UP, ACQUA, CREMA, 0.42, 1.5, 0.42, 0.05)
	fx.lampo(chi.global_position + Vector3(0, 1.4, 0), Color(1.0, 0.86, 0.58), 5.0, 9.0, 1.4)


## La stessa strada di Tecniche.Drago.punto (senza ondeggiare).
func punto(u: float) -> Vector3:
	var a := TAU * u * GIRI
	var r := LARGO * (1.0 - 0.6 * clampf(u, 0.0, 1.0))
	return Vector3(cos(a) * r, alto * u - 0.4, sin(a) * r)


func _ready() -> void:
	if _carpa == null:
		var g := (load("res://modelli/carpa.glb") as PackedScene).instantiate()
		for q: MeshInstance3D in g.find_children("*", "MeshInstance3D", true, false):
			if String(q.name).begins_with("porta"):
				_vano = q.mesh
			else:
				_carpa = q.mesh
		g.free()
		_canale = _fai_canale()
	var strada := 0.0
	for i in range(24):
		strada += punto(i / 24.0).distance_to(punto((i + 1) / 24.0))
	_m_carpa = _materiale("fx_carpa", LUNGA / strada, LUNGA)
	_m_acqua = _materiale("fx_rivolo", 0.52, 0.40)
	_m_acqua.render_priority = -1
	for q: Array in [[_canale, _m_acqua], [_carpa, _m_carpa]]:
		var mi := MeshInstance3D.new()
		mi.mesh = q[0]
		mi.material_override = q[1]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.lod_bias = 64.0                    # la mesh è diritta: semplificata perderebbe gli anelli che servono alla piega
		mi.custom_aabb = AABB(Vector3(-3, -1, -3), Vector3(6, 8, 6))
		add_child(mi)


func _materiale(nome: String, lungo: float, grosso: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shader/%s.gdshader" % nome)
	for q: Array in [["lungo", lungo], ["grosso", grosso], ["raggio", LARGO], ["alto", alto], ["giri", GIRI], ["testa", 0.0]]:
		m.set_shader_parameter(q[0], q[1])
	return m


func _process(dt: float) -> void:
	_t += dt * (LENTA if ultima else 1.0)
	# parte piano, spinge a metà salita, arriva di slancio
	var k := _t / SALE
	var u := k * (0.62 + 0.38 * k * minf(k, 1.0)) if k < 1.0 else 1.0 + (k - 1.0) * 1.35
	_m_carpa.set_shader_parameter("testa", u)
	_m_acqua.set_shader_parameter("testa", maxf(0.001, u - 0.05))
	_m_acqua.set_shader_parameter("spento", smoothstep(SALE + 0.15, SALE + 0.75, _t))
	if not _aperta and _t > SALE - 0.62:
		_aperta = true
		_apri()
	if u >= 1.0 and not _passata:
		_passata = true
		_passa()
	if _t > SALE + 0.8:
		queue_free()


## La porta: un portale d'oro col tetto ricurvo, sospeso sopra la testa di chi è salito. Si forma mentre la carpa fa l'ultimo mezzo giro e si disfa quando è passata.
func _apri() -> void:
	var verso := global_basis * (punto(1.0) - punto(0.985))
	var m := Tecniche.mat(ORO, CREMA, 0.72, 1.35, 3.4, 0.66)
	var p := Tecniche.di_luce(_vano, m, PORTA * (GRANDE if ultima else 1.0))
	_fx.add_child(p)
	p.global_position = global_transform * punto(1.0)
	p.rotation.y = atan2(verso.x, verso.z)
	_fx._anima(m, 3.4 if ultima else 1.75, p)
	var t := p.create_tween()
	p.scale = Vector3(0.75, 0.2, 0.75)
	t.tween_property(p, "scale", Vector3.ONE, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## La carpa è nel vano: un lampo, gli spruzzi, e di là esce il drago. Fa un giro largo sopra chi è salito e se ne va in cielo.
func _passa() -> void:
	const GIRO := 1.55
	var cima := global_transform * punto(1.0)
	_fx.bagliore(cima, CREMA, 1.5, 0.24)
	_fx.lampo(cima, Color(1.0, 0.86, 0.55), 6.0, 10.0, 0.9)
	_fx.gocce(cima, Color(0.51, 0.63, 0.66), 22)
	if ultima:
		return _resta(cima)
	# le scaglie d'oro ricadono piano addosso a chi è salito
	_fx.petali(cima + Vector3(0, 0.2, 0), ORO, 26, 0.7, 2.0, -0.55, Vector2(0.10, 0.12), false, CREMA)
	var m := Tecniche.mat(ORO, CREMA, 0.62, 1.5, 1.6, 0.66)
	var d := Tecniche._drago(m, 0.30, 0.50, 0.10, 4.0)
	d.raggio = GIRO
	d.alto = 4.4
	d.giri = 1.55
	d.durata = 1.75
	_fx.add_child(d)
	# parte dal vano, nel verso in cui la carpa ci è entrata: il centro del suo giro sta dalla parte di chi è salito
	var fuori := cima - global_position
	fuori.y = 0.0
	d.global_position = cima - fuori.normalized() * GIRO + Vector3(0, 0.4, 0)
	d.rotation.y = rotation.y - TAU * GIRI
	_fx._anima(m, 2.3, d)


## L'ultima volta: dal vano esce un drago enorme, e invece di andarsene scende a spirale attorno a chi è salito, sempre più stretto, fino a farsi piccolo sopra la sua testa.
func _resta(cima: Vector3) -> void:
	const SCENDE := 2.75
	var fermo := _chi.cima().y + 1.0 if is_instance_valid(_chi) else global_position.y + 3.0
	var m := Tecniche.mat(ORO, CREMA, 0.64, 1.5, 1.8, 0.68)
	var d := Tecniche._drago(m, 0.66, 0.66, 0.16, 5.0)
	d.raggio = 5.2
	d.alto = -(cima.y - fermo)
	d.giri = 1.35
	d.durata = SCENDE
	_fx.add_child(d)
	d.global_position = Vector3(global_position.x, cima.y, global_position.z)
	d.rotation.y = rotation.y
	_fx._anima(m, SCENDE + 0.35, d)
	Suoni.qui("lotta/drago_ruggito", cima, -2.0, 0.92, 3)
	_fx.petali(cima + Vector3(0, 0.6, 0), ORO, 60, 3.2, 4.4, -0.5, Vector2(0.13, 0.16), false, CREMA)
	_fx._dopo(SCENDE - 0.2, func() -> void:
		if is_instance_valid(_chi):
			var qui := _chi.cima() + Vector3(0, 0.6, 0)
			_fx.bagliore(qui, CREMA, 2.4, 0.45)
			_fx.lampo(qui, Color(1.0, 0.84, 0.52), 7.0, 11.0, 0.9)
			_fx.scintille(qui, CREMA, 22, 5.0, 0.9, -3.0, 0.16))


## Un nastro fitto: UV.x da un orlo all'altro, UV.y dalla coda (0) alla testa (1). Il posto dei vertici lo calcola lo shader.
static func _fai_canale() -> ArrayMesh:
	const FILE := 72
	const LATI := 10
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in range(FILE + 1):
		for i in range(LATI + 1):
			st.set_uv(Vector2(float(i) / LATI, float(r) / FILE))
			st.add_vertex(Vector3(i * 0.01, r * 0.01, 0.0))
	for r in range(FILE):
		for i in range(LATI):
			var q := r * (LATI + 1) + i
			for v: int in [q, q + 1, q + LATI + 1, q + 1, q + LATI + 2, q + LATI + 1]:
				st.add_index(v)
	return st.commit()
