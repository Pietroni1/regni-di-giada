extends RefCounted
## Il Giardino della Fonte Lunare, scolpito (Blocco 36; tools/effetti/luogo_fonte.py e luogo_giardino.py). Qui l'acqua cade in su: da otto coppe sul bordo della vasca, ognuna con la sua fase della luna, salgono fili
## d'acqua lenti che riempiono una luna larga due metri, ferma a mezz'aria. Il lastricato è l'onda che ha fatto cadendo, i fiori si girano a guardarla, i pilastri sono glicini diventati pietra. Chi abita qui l'acqua la
## prende col secchio capovolto, e quello pieno lo tiene chiuso con un sasso sopra.
## Quello che risponde: quando ci si avvicina la luna d'acqua si gonfia verso chi guarda, come una goccia che sta per cadere, e non cade mai (`Luna`).

const BORGO := preload("res://shader/borgo.gdshader")
const FIORITURA := preload("res://shader/fioritura.gdshader")
const PELO := 0.52                                  # l'acqua nella vasca
const ALTA := 3.35                                  # il mezzo della luna d'acqua, e quanto è grande
const RAGGIO := 1.02
const PILASTRI: Array[float] = [-60.0, -36.0, -12.0, 12.0, 36.0, 60.0]          # gradi, a dodici metri e mezzo (shared/luoghi.js)
const AIUOLE: Array[Vector3] = [Vector3(-6.5, 0, 5), Vector3(6.5, 0, 5), Vector3(-8, 0, -3.5), Vector3(8, 0, -3.5)]
const TREPPIEDE := Vector3(10.4, 0, 8.4)
const MATERIE := {
	"giardino": {"shader": BORGO, "selce_0": Color(0.400, 0.405, 0.410), "selce_1": Color(0.560, 0.550, 0.520), "selce_2": Color(0.200, 0.215, 0.240), "selce_3": Color(0.300, 0.310, 0.325), "selce_4": Color(0.420, 0.395, 0.370),
		"giunto": Color(0.140, 0.205, 0.120), "brace_selciato": 0.0, "muschio": 0.7},
	"giardino_fiori": {"shader": BORGO, "stoffa_0": Color(0.430, 0.330, 0.350), "stoffa_1": Color(0.340, 0.100, 0.130), "stoffa_2": Color(0.600, 0.540, 0.430), "stoffa_3": Color(0.270, 0.160, 0.220), "stoffa_4": Color(0.190, 0.115, 0.160)},
	"fonte": {"colore": Color(0.400, 0.400, 0.405), "rupe": Color(0.120, 0.170, 0.235), "altro": Color(0.86, 0.88, 0.90), "altro_metallo": 0.0, "altro_ruvido": 0.5, "muschio": 0.55, "colature": 0.9, "crepe": 0.25, "grana": 1.0, "licheni": 0.7},
	# la parte chiara delle lune è lustra e di notte fa un filo di luce, come se l'avesse tenuta da parte
	"fonte_luna": {"colore": Color(0.340, 0.345, 0.360), "rupe": Color(0.105, 0.115, 0.145), "altro": Color(0.600, 0.605, 0.590), "altro_metallo": 0.0, "altro_ruvido": 0.32, "altro_luce": Color(0.88, 0.82, 0.60), "forza_luce": 0.55, "luce_giorno": 0.0,
		"muschio": 0.35, "colature": 0.5, "crepe": 0.1, "grana": 0.7, "licheni": 0.5},
	"fonte_glicine": {"colore": Color(0.350, 0.335, 0.310), "rupe": Color(0.24, 0.21, 0.19), "muschio": 0.80, "colature": 0.9, "crepe": 0.45, "grana": 1.0, "licheni": 0.9},
	"fonte_terra": {"colore": Color(0.385, 0.375, 0.350), "rupe": Color(0.150, 0.105, 0.080), "muschio": 0.60, "colature": 0.7, "crepe": 0.1, "grana": 1.0, "licheni": 0.7},
	"fonte_coniglio": {"colore": Color(0.450, 0.435, 0.410), "rupe": Color(0.11, 0.10, 0.12), "altro": Color(0.62, 0.45, 0.25), "altro_metallo": 0.0, "altro_ruvido": 0.8, "altro_luce": Color(1.0, 0.64, 0.28), "forza_luce": 1.3, "luce_giorno": 0.12,
		"muschio": 0.55, "colature": 0.7, "crepe": 0.1, "grana": 0.8, "licheni": 0.7},
	"fonte_grappolo": {"shader": FIORITURA, "fiore_buio": Color(0.165, 0.100, 0.125), "fiore_mezzo": Color(0.360, 0.245, 0.285), "fiore_chiaro": Color(0.610, 0.480, 0.460), "fiore_secco": Color(0.520, 0.360, 0.220), "lume_fiore": Color(0.90, 0.80, 0.62), "forza_luce": 0.5},
	"fonte_foglie": {"shader": FIORITURA, "fiore_buio": Color(0.110, 0.130, 0.060), "fiore_mezzo": Color(0.270, 0.280, 0.150), "fiore_chiaro": Color(0.435, 0.415, 0.245), "fiore_secco": Color(0.500, 0.380, 0.200)},
}
const DI_PIETRA := {
	"fonte_vasca": "fonte", "fonte_glicine_a": "fonte_glicine", "fonte_glicine_b": "fonte_glicine", "fonte_aiuola": "fonte_terra", "fonte_coniglio": "fonte_coniglio",
	"fonte_luna_0": "fonte_luna", "fonte_luna_1": "fonte_luna", "fonte_luna_2": "fonte_luna", "fonte_luna_3": "fonte_luna", "fonte_luna_4": "fonte_luna",
	"fonte_grappolo_a": "fonte_grappolo", "fonte_grappolo_b": "fonte_grappolo", "fonte_grappolo_c": "fonte_grappolo", "fonte_fronda_a": "fonte_foglie", "fonte_fronda_b": "fonte_foglie",
}
const DI_CHE := {"giardino_piazza": "giardino", "giardino_treppiede": "giardino", "giardino_fiore_a": "giardino_fiori", "giardino_fiore_b": "giardino_fiori", "giardino_fiore_c": "giardino_fiori"}


static func forme() -> void:
	Scolpiti.unisci("luogo_fonte", DI_PIETRA, MATERIE)
	Scolpiti.unisci("luogo_giardino", DI_CHE, MATERIE)


static func costruisci(n: Node3D, _s: Node3D, _l: Dictionary) -> void:
	forme()
	var rng := RandomNumberGenerator.new()
	rng.seed = 96060
	Scolpiti.crea("giardino_piazza", n, Vector3.ZERO, 0.0, 1.0, {}, 170.0)
	Scolpiti.crea("fonte_vasca", n, Vector3.ZERO, 0.0, 1.0, {}, 190.0)
	# le otto coppe: la piena davanti a chi arriva, la nuova di fronte; da una parte la luna cresce, dall'altra cala
	for i in range(8):
		var a := TAU * i / 8.0
		var fase := 4 - i if i <= 4 else i - 4
		Scolpiti.crea("fonte_luna_%d" % fase, n, Vector3(sin(a) * 2.20, 0.68, cos(a) * 2.20), a, Vector3(-1.0 if i > 4 else 1.0, 1.0, 1.0), {}, 90.0)
	_glicini(n, rng)
	_aiuole(n, rng)
	# i conigli guardano la strada; la lanterna è più grande di loro
	for lato in [-1.0, 1.0]:
		var qui := Vector3(lato * 4.5, 0, 13.0)
		var giro: float = -lato * 0.32
		Scolpiti.crea("fonte_coniglio", n, qui, giro, 1.0, {}, 130.0)
		Edifici.luce_notte(qui + Basis(Vector3.UP, giro) * Vector3(0, 0.95, 0.95), Color(1.0, 0.74, 0.42), 1.1, 6.5, n)
	Scolpiti.crea("giardino_treppiede", n, TREPPIEDE, -2.3, 1.0, {}, 110.0)
	_acqua(n)


## I sei glicini di pietra fanno cinque archi: ogni braccio incontra a mezza campata quello del vicino. Il glicine vero ci è tornato sopra: grappoli dove i rami sono annotati, fronde sopra e in mezzo.
static func _glicini(n: Node3D, rng: RandomNumberGenerator) -> void:
	var grappoli := [[], [], []]
	var fronde := [[], []]
	for i in range(PILASTRI.size()):
		var a := deg_to_rad(PILASTRI[i])
		var quale := "fonte_glicine_" + ("a" if i % 2 == 0 else "b")
		var dove := Transform3D(Basis(Vector3.UP, -a), Vector3(sin(a) * 12.5, 0, -cos(a) * 12.5))
		Scolpiti.crea(quale, n, dove.origin, -a, 1.0, {}, 230.0)
		var k := 0
		for q in Scolpiti.punti(quale, "fiamme"):
			k += 1
			if k % 4 != 0:                                      # uno su quattro resta nudo: si vede la pietra
				var s := rng.randf_range(0.80, 1.20)
				(grappoli[rng.randi() % 3] as Array).append(dove * Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.85, 1.2), s)), q))
			if k % 2 == 0:
				(fronde[rng.randi() % 2] as Array).append(dove * Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.95, 1.45)), q + Vector3(0, rng.randf_range(0.18, 0.42), 0)))
	for i in range(3):
		_tante("fonte_grappolo_" + "abc"[i], n, grappoli[i], 130.0)
	for i in range(2):
		_tante("fonte_fronda_" + "ab"[i], n, fronde[i], 110.0)


static func _aiuole(n: Node3D, rng: RandomNumberGenerator) -> void:
	var fiori := [[], [], []]
	for i in range(AIUOLE.size()):
		Scolpiti.crea("fonte_aiuola", n, AIUOLE[i], rng.randf() * TAU, 1.0, {}, 130.0)
		for k in range(21):
			var r := 1.46 * sqrt((k + 0.5) / 21.0)
			var g := k * 2.39996 + i
			var qui := AIUOLE[i] + Vector3(sin(g) * r, 0, cos(g) * r)
			var guarda := atan2(-qui.x, -qui.z) + rng.randf_range(-0.16, 0.16)          # tutti verso l'acqua, come girasoli
			var quale := 2 if k % 7 == 6 else rng.randi() % 2
			(fiori[quale] as Array).append(Transform3D(Basis(Vector3.UP, guarda).scaled(Vector3.ONE * rng.randf_range(0.85, 1.32)), qui + Vector3(0, 0.27 - 0.09 * smoothstep(1.0, 1.5, r), 0)))
	for i in range(3):
		_tante("giardino_fiore_" + "abc"[i], n, fiori[i], 95.0)


static func _tante(nome: String, n: Node3D, dove: Array, vista: float) -> void:
	var tutti: Array[Transform3D] = []
	tutti.assign(dove)
	if not tutti.is_empty():
		Scolpiti.tante(nome, n, tutti, {}, vista)


# ------------------------------------------------------------------ l'acqua
static func _acqua(n: Node3D) -> void:
	var luna := Luna.new()
	luna.position = Vector3(0, ALTA, 0)
	n.add_child(luna)
	# il pelo della vasca: un disco, e i cerchi che si stringono invece di allargarsi li fa lo shader
	var filo := preload("res://shader/fonte_filo.gdshader")
	var pelo := ShaderMaterial.new()
	pelo.shader = filo
	pelo.set_shader_parameter("pelo", 1.0)
	n.add_child(_foglia(_disco(2.03), pelo, Vector3(0, PELO, 0), 120.0))
	# gli otto fili, e il nono, piccolo, dalla pozza al secchio capovolto
	var su := ShaderMaterial.new()
	su.shader = filo
	var fili: Array[PackedVector3Array] = []
	for i in range(8):
		var a := TAU * i / 8.0
		var d := Vector3(sin(a), 0, cos(a))
		fili.append(PackedVector3Array([d * 1.90 + Vector3(0, 0.80, 0), d * 1.84 + Vector3(0, 1.75, 0), d * 1.02 + Vector3(0, 2.20, 0), d * 0.40 + Vector3(0, ALTA - RAGGIO * 0.86, 0)]))
	n.add_child(_foglia(_fili(fili, 0.034), su, Vector3.ZERO, 120.0))
	var base := Transform3D(Basis(Vector3.UP, -2.3), TREPPIEDE)
	var p := Scolpiti.punti("giardino_treppiede", "fiamme")
	if p.size() >= 4:
		var sotto := base * p[0]
		var bocca := base * p[1]
		var piccoli: Array[PackedVector3Array] = [PackedVector3Array([sotto, sotto.lerp(bocca, 0.33), sotto.lerp(bocca, 0.66), bocca + Vector3(0, 0.12, 0)])]
		for k in range(2, p.size()):                          # dalle fessure del coperchio ne scappa un po' lo stesso
			var q := base * p[k]
			piccoli.append(PackedVector3Array([q, q + Vector3(0.02, 0.12, 0.01), q + Vector3(0.05, 0.26, 0.02), q + Vector3(0.05, 0.42, 0.0)]))
		n.add_child(_foglia(_fili(piccoli, 0.017), su, Vector3.ZERO, 70.0))
		n.add_child(_foglia(_disco(0.36), pelo, base * Vector3(0, 0.055, 0), 60.0))
	Luoghi._pulviscolo(n, Vector3(0, 1.1, 0), Vector3(1.7, 0.4, 1.7), 34, Color(0.86, 0.80, 0.62))
	Edifici.luce_notte(Vector3(0, ALTA - 0.2, 0), Color(0.90, 0.86, 0.68), 2.6, 18.0, n)


static func _foglia(m: Mesh, mat: Material, dove: Vector3, vista: float) -> MeshInstance3D:
	var q := MeshInstance3D.new()
	q.mesh = m
	q.material_override = mat
	q.position = dove
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	q.visibility_range_end = vista
	return q


static func _disco(r: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(40):
		for q in [Vector3.ZERO, Vector3(sin(TAU * (i + 1) / 40.0), 0, cos(TAU * (i + 1) / 40.0)) * r, Vector3(sin(TAU * i / 40.0), 0, cos(TAU * i / 40.0)) * r]:          # in senso orario visti da sopra: al contrario, l'acqua non si vedeva
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2.ZERO)
			st.add_vertex(q)
	st.index()
	return st.commit()


## I fili: tubi lungo una curva di quattro punti, UV.y dal basso in alto, nel rosso del vertice la fase di ognuno.
static func _fili(curve: Array[PackedVector3Array], grosso: float) -> ArrayMesh:
	const TRATTI := 30
	const LATI := 7
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var o := 0
	for c in range(curve.size()):
		var p := curve[c]
		for i in range(TRATTI + 1):
			var v := float(i) / TRATTI
			var q := p[0].bezier_interpolate(p[1], p[2], p[3], v)
			var d := (p[0].bezier_interpolate(p[1], p[2], p[3], minf(v + 0.02, 1.0)) - p[0].bezier_interpolate(p[1], p[2], p[3], maxf(v - 0.02, 0.0))).normalized()
			var e := d.cross(Vector3(0.31, 0.12, 0.94)).normalized()
			var f := d.cross(e)
			var r := grosso * lerpf(0.75, 1.25, v)
			for j in range(LATI):
				var g := TAU * j / LATI
				var su := e * cos(g) + f * sin(g)
				st.set_color(Color(fmod(c * 0.618, 1.0), 0, 0))
				st.set_uv(Vector2(float(j) / LATI, v))
				st.set_normal(su)
				st.add_vertex(q + su * r)
		for i in range(TRATTI):
			for j in range(LATI):
				var a := o + i * LATI + j
				var b := o + i * LATI + (j + 1) % LATI
				for k in [a, a + LATI, b, b, a + LATI, b + LATI]:
					st.add_index(k)
		o += (TRATTI + 1) * LATI
	return st.commit()


## La luna d'acqua. Il disegno e l'onda sono nello shader; qui c'è chi guarda: da che parte sta, e quanto è vicino. La goccia ha un suo peso: arriva in ritardo, passa oltre, torna indietro.
class Luna extends Node3D:
	var _mat: ShaderMaterial
	var _verso := Vector3.BACK
	var _gonfia := 0.0
	var _spinta := 0.0
	var _cielo := 0.0
	var _goccia := 2.0
	var _teso := false

	func _ready() -> void:
		_mat = ShaderMaterial.new()
		_mat.shader = preload("res://shader/fonte_luna.gdshader")
		var sfera := SphereMesh.new()
		sfera.radius = RAGGIO
		sfera.height = RAGGIO * 2.0
		sfera.radial_segments = 60
		sfera.rings = 30
		var m := MeshInstance3D.new()
		m.mesh = sfera
		m.material_override = _mat
		m.extra_cull_margin = 0.8
		m.visibility_range_end = 260.0
		add_child(m)
		_mat.set_shader_parameter("fonte_mezzo", global_position)
		_mat.set_shader_parameter("fonte_suolo", global_position.y - ALTA)
		Tenebra.copia_cielo(_mat)

	func _process(dt: float) -> void:
		var chi := Tenebra.chi
		var lontano := INF if chi == Vector3.INF else chi.distance_to(global_position)
		if lontano > 130.0 and chi != Vector3.INF:
			return
		_cielo -= dt
		if _cielo <= 0.0:
			_cielo = 0.2
			Tenebra.copia_cielo(_mat)
		var vuole := 0.0
		if lontano < 14.0:
			var d := (global_basis.inverse() * (chi + Vector3(0, 0.4, 0) - global_position)).normalized()
			_verso = _verso.slerp(d, 1.0 - exp(-2.6 * dt)).normalized()
			vuole = smoothstep(9.0, 3.4, lontano)
		dt = minf(dt, 0.05)
		_spinta += ((vuole - _gonfia) * 15.0 - _spinta * 2.4) * dt
		_gonfia = clampf(_gonfia + _spinta * dt, 0.0, 1.15)
		_mat.set_shader_parameter("fonte_verso", _verso)
		_mat.set_shader_parameter("fonte_gonfia", _gonfia)
		if lontano > 20.0:
			return
		# le gocce che arrivano: una ogni tanto, acuta; e quando la luna si tende verso qualcuno, una grossa e bassa
		_goccia -= dt
		if _goccia <= 0.0:
			_goccia = randf_range(0.9, 3.4)
			Suoni.qui("goccia", global_position, randf_range(-17.0, -11.0), randf_range(1.15, 1.9))
		if not _teso and _gonfia > 0.72:
			_teso = true
			Suoni.qui("goccia", global_position, -5.0, 0.52)
		elif _teso and _gonfia < 0.30:
			_teso = false
