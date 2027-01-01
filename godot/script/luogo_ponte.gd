extends RefCounted
## La Passerella delle Lucciole, scolpita (Blocco 36; tools/effetti/luogo_ponte.py). Il ponte è vivo: i pali erano rami di salice appena tagliati, hanno messo radici nel fondo e in cima sono tornati a buttare; le fronde
## ricadono sull'acqua, il corrimano è intrecciato coi loro rami. Dalle piante dei quattro capi pende un cestino di vimini col letto di muschio: di giorno sono vuoti, perché chi ci abita è fuori.
## Quello che risponde: di notte le lucciole tornano a dormire nei cestini e li accendono; quando qualcuno sale sul ponte escono e gli fanno strada fino in fondo, poi tornano a letto (`Lucciole`).

const BORGO := preload("res://shader/borgo.gdshader")
const FIANCO := 1.80                                # a che distanza dal mezzo stanno i salici (LARGO / 2 + 0,10 in luogo_ponte.py)
const PALI := 7
const MATERIE := {
	# le assi: grigie d'argento dove batte la pioggia, verdi negli angoli
	"ponte": {"shader": BORGO, "legno": Color(0.375, 0.330, 0.255), "legno_grigio": Color(0.480, 0.455, 0.370), "testa_segata": Color(0.700, 0.545, 0.360), "testa_vecchia": Color(0.400, 0.345, 0.270), "tavola": Color(0.690, 0.545, 0.375),
		"tavola_vecchia": Color(0.385, 0.355, 0.310), "paglia": Color(0.800, 0.690, 0.430), "paglia_scura": Color(0.470, 0.370, 0.220), "stoffa_0": Color(0.735, 0.130, 0.090), "pietra": Color(0.520, 0.535, 0.520), "pietra_scura": Color(0.285, 0.330, 0.300),
		"muschio": 1.0, "verde": Color(0.225, 0.350, 0.110)},
	"salici": {"shader": BORGO, "legno": Color(0.330, 0.290, 0.215), "legno_grigio": Color(0.430, 0.395, 0.300), "testa_segata": Color(0.560, 0.450, 0.300), "testa_vecchia": Color(0.330, 0.290, 0.225), "paglia": Color(0.720, 0.600, 0.360),
		"muschio": 1.0, "verde": Color(0.240, 0.380, 0.120)},
	"fronde": {"shader": BORGO, "foglia": Color(0.255, 0.430, 0.130), "foglia_chiara": Color(0.640, 0.760, 0.300)},
	"culla": {"shader": BORGO, "paglia": Color(0.780, 0.600, 0.330), "paglia_scura": Color(0.400, 0.275, 0.150), "foglia": Color(0.150, 0.300, 0.080), "foglia_chiara": Color(0.380, 0.560, 0.150), "stoffa_0": Color(0.735, 0.130, 0.090)},
}
const DI_CHE := {
	"ponte_impalcato": "ponte", "ponte_soglia": "ponte", "ponte_salice_a": "salici", "ponte_salice_b": "salici", "ponte_salice_c": "salici", "ponte_salice_p": "salici",
	"ponte_fronda_a": "fronde", "ponte_fronda_b": "fronde", "ponte_fronda_c": "fronde", "ponte_culla": "culla",
}


static func costruisci(n: Node3D, _s: Node3D, l: Dictionary) -> void:
	Scolpiti.unisci("luogo_ponte", DI_CHE, MATERIE)
	var p: Dictionary = l.ponte
	var rng := RandomNumberGenerator.new()
	rng.seed = 116169
	Scolpiti.crea("ponte_impalcato", n, Vector3.ZERO, 0.0, 1.0, {}, 200.0)
	# dove si sale: i lastroni stanno dove le assi escono dalla terra (a ponente la riva ha già mangiato l'ultimo metro)
	for capo: Vector2 in [Vector2(-9.35, 0.05), Vector2(9.80, PI - 0.06)]:
		Scolpiti.crea("ponte_soglia", n, Vector3(capo.x, Luoghi._quota(l, capo.x, 0.0) + 0.03, 0), capo.y, 1.0, {}, 120.0)
	var fronde: Array[Array] = [[], [], []]
	var culle: Array[Transform3D] = []
	for lato in [-1.0, 1.0]:
		for i in range(PALI):
			var lx := -9.1 + 3.05 * i
			var capo := i == 0 or i == PALI - 1
			var quale := "p" if capo else "abc"[(i + (0 if lato > 0.0 else 1)) % 3]
			# quelli dei capi tengono il ramo col cestino verso il mezzo del ponte: due sono allo specchio
			var specchio := -1.0 if capo and (i == 0) == (lato < 0.0) else 1.0
			var dove := Vector3(lx, Luoghi.quota_ponte(p, lx) - 0.03, lato * FIANCO)
			var misura := Vector3(specchio, 1.0, 1.0) * (1.0 if capo else rng.randf_range(0.92, 1.10))
			var a := Scolpiti.crea("ponte_salice_" + quale, n, dove, (0.0 if lato > 0.0 else PI) + rng.randf_range(-0.12, 0.12), misura, {}, 170.0)
			for q in Scolpiti.punti("ponte_salice_" + quale, "appigli"):
				var qui := a.transform * q
				var spazio := qui.y - 0.05                                   # quanto c'è fino all'acqua: le più lunghe la toccano
				fronde[rng.randi() % 3].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * minf(rng.randf_range(0.85, 1.35), spazio / 1.3)), qui))
			if capo:
				culle.append(Transform3D(Basis(Vector3.UP, (PI if lato > 0.0 else 0.0) + (0.55 if (lx < 0.0) == (lato > 0.0) else -0.55)), a.transform * Scolpiti.punti("ponte_salice_p", "culla")[0]))
	for i in range(3):
		var t: Array[Transform3D] = []
		t.assign(fronde[i])
		var f := Scolpiti.tante("ponte_fronda_" + "abc"[i], n, t, {}, 150.0)
		f.set_instance_shader_parameter(&"dondola", 1.0)
		f.extra_cull_margin = 0.6
	for c in culle:
		var nido := Scolpiti.crea("ponte_culla", n, c.origin, c.basis.get_euler().y, 1.0, {}, 110.0)
		nido.set_instance_shader_parameter(&"dondola", 0.35)
	var v := Lucciole.new()
	v.name = "Lucciole"
	v.culle = culle
	v.letto = Scolpiti.punti("ponte_culla", "letto")[0]
	n.add_child(v)


## Settantadue lucciole, diciotto per cestino, e quattro luci piccole che vanno con loro. La strada di ognuna la calcola `ponte_lucciole.gdshader`.
class Lucciole extends Node3D:
	const PER_CESTINO := 18
	var culle: Array[Transform3D] = []
	var letto := Vector3.ZERO
	var _m: ShaderMaterial
	var _luci: Array[OmniLight3D] = []
	var _sveglie := 0.0
	var _centro := Vector3.ZERO
	var _prima := Vector3.INF

	func _ready() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 7200
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		var quadro := QuadMesh.new()
		quadro.size = Vector2(2, 2)
		mm.mesh = quadro
		mm.instance_count = culle.size() * (PER_CESTINO + 1)
		var k := 0
		for c in culle:
			for i in range(PER_CESTINO):
				var a := rng.randf() * TAU
				var r := sqrt(rng.randf()) * 0.105
				mm.set_instance_transform(k, Transform3D(Basis(), c * (letto + Vector3(cos(a) * r, rng.randf_range(0.0, 0.06), sin(a) * r + 0.02))))
				mm.set_instance_custom_data(k, Color(rng.randf(), rng.randf(), rng.randf_range(0.7, 2.7), rng.randf_range(0.35, 2.3)))
				k += 1
			mm.set_instance_transform(k, Transform3D(Basis(), c * (letto + Vector3(0, 0.06, 0.05))))
			mm.set_instance_custom_data(k, Color(0, 0, 0, -1))
			k += 1
		_m = ShaderMaterial.new()
		_m.shader = preload("res://shader/ponte_lucciole.gdshader")
		var v := MultiMeshInstance3D.new()
		v.multimesh = mm
		v.material_override = _m
		v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		v.custom_aabb = AABB(Vector3(-20, -1, -12), Vector3(40, 8, 24))          # le muove la scheda: qui dentro ci stanno sempre
		v.visibility_range_end = 120.0
		add_child(v)
		for c in culle:
			var l := OmniLight3D.new()
			l.light_color = Color(0.96, 0.80, 0.42)
			l.omni_range = 3.6
			l.omni_attenuation = 1.3
			l.distance_fade_enabled = true
			l.distance_fade_begin = 45.0
			l.distance_fade_length = 15.0
			l.visible = false
			add_child(l)
			_luci.append(l)

	func _process(dt: float) -> void:
		var notte := smoothstep(0.30, 0.80, Tenebra.buio)
		visible = notte > 0.01
		var c_e := Tenebra.chi != Vector3.INF                     # nel banco non gioca nessuno: loro dormono lo stesso
		if not visible or (c_e and global_position.distance_squared_to(Tenebra.chi) > 16000.0):
			return
		var qui := to_local(Tenebra.chi) if c_e else Vector3(0, -99, 0)
		var sopra := absf(qui.x) < 11.0 and absf(qui.z) < 2.4 and qui.y > 0.0 and qui.y < 5.0
		var va := (qui - _prima) / maxf(dt, 0.001) if _prima != Vector3.INF else Vector3.ZERO
		_prima = qui
		if sopra:
			if _sveglie < 0.02:
				_centro = qui
				Suoni.qui("campanelle", Tenebra.chi + Vector3(0, 0.6, 0), -17.0, 1.75)
			_centro = _centro.lerp(qui + Vector3(clampf(va.x, -6.0, 6.0) * 0.32, 0.35, 0), 1.0 - exp(-dt * 2.4))          # stanno un passo avanti
		_sveglie = move_toward(_sveglie, 1.0 if sopra else 0.0, dt / (2.0 if sopra else 4.5))
		var ora := Time.get_ticks_msec() * 0.001
		var respiro := 0.55 + 0.45 * sin(ora * 1.15)
		_m.set_shader_parameter("venute", notte)
		_m.set_shader_parameter("sveglie", _sveglie)
		_m.set_shader_parameter("respiro", respiro)
		_m.set_shader_parameter("fa_strada_a", to_global(_centro))
		for i in range(_luci.size()):
			var s := smoothstep(i * 0.10, 0.55 + i * 0.10, _sveglie)
			var a := ora * 0.7 + i * PI
			var casa := culle[i] * (letto + Vector3(0, 0.10, 0.30))                    # appena fuori dalla bocca: rischiara il bordo, le assi e le foglie
			_luci[i].position = casa.lerp(_centro + Vector3(cos(a) * 1.3, 0.35 + 0.2 * sin(a * 1.7), sin(a) * 0.9), s) + Vector3(0, sin(s * PI) * 0.5, 0)
			_luci[i].light_energy = notte * lerpf(0.75 + 0.45 * respiro, 1.25 if i < 2 else 0.0, s)
			_luci[i].visible = _luci[i].light_energy > 0.02
