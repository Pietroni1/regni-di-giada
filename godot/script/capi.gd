class_name Capi
extends RefCounted
## Le figure proprie dei boss: quello che si aggiunge sopra la ricetta di base (mostri.gd) perché ogni capo si
## riconosca dalla sagoma. Yan (scolpito) ha il mantice che respira, il fumo dei camini, le gocce del crogiolo; il Re del Miraggio (scolpito)
## i cerchi di vetro spezzati, la città capovolta che vede ancora e la sabbia che non smette di cadergli; la Madre delle Canne (scolpita)
## il canneto che dondola sulla schiena, i cuccioli di germoglio nel nido, i campanelli; il Colosso Ardente lo sportello del forno e la brace che batte come un
## cuore; il Dormiente del Lago la barca ormeggiata al fianco e l'acqua che gli cola di dosso; Lian la falce di luna dietro il capo e la tiara di petali; il Generale Senza
## Volto la maschera liscia e la raggiera delle facce che ha preso ai suoi soldati; Shen, il Custode Insonne, il giogo
## con le lanterne e l'aureola di occhi che non si chiudono; il Giurato una fiamma fredda al posto della testa; il
## Custode della Serra la campana di vetro col fiore acceso, e i petali che gli cadono.
## Tutto è agganciato alle ossa (o ai perni delle figure fluttuanti): segue le animazioni senza conti in più.

const Forme := preload("res://script/forme_armi.gd")
const CHI := ["yan_fornace", "re_miraggio", "madre_canne", "dama_luna", "colui_che_sedeva", "generale", "custode_insonne", "giurato_caduto", "custode_serra", "colosso_ardente", "dormiente_lago"]


static func vesti(p: Personaggio, ty: String) -> void:
	match ty:
		"yan_fornace": _yan(p)
		"re_miraggio": _re(p)
		"madre_canne": _madre(p)
		"dama_luna": _lian(p)
		"colui_che_sedeva": _sedeva(p)
		"generale": _generale(p)
		"custode_insonne": _insonne(p)
		"giurato_caduto": _giurato(p)
		"custode_serra": _serra(p)
		"colosso_ardente": _colosso(p)
		"dormiente_lago": _dormiente(p)


## Dallo spazio della scultura (la figura ferma a braccia aperte, in metri: quello di tools/effetti/capo_*.py) a quello di un osso. Non basta togliere la sua origine: a riposo
## le ossa sono girate (il petto pende di tredici gradi, il bacino e il collo di sedici, le braccia di novanta).
static func _riposo(p: Personaggio, osso: String) -> Transform3D:
	return p.scheletro.get_bone_global_rest(p.scheletro.find_bone(osso)).affine_inverse()


## Il sostegno agganciato a un osso di mostri.glb, e dove sta quell'osso a riposo; vuoto se non c'è.
static func _su(p: Personaggio, osso: String) -> Array:
	# Godot rinomina le ossa degli scheletri dopo il primo dello stesso file (chest → chest_7…): si cerca anche così
	var i := p.scheletro.find_bone(osso)
	if i < 0:
		for b in range(p.scheletro.get_bone_count()):
			var nome := p.scheletro.get_bone_name(b)
			if nome.begins_with(osso + "_") and nome.substr(osso.length() + 1).is_valid_int():
				i = b
				break
	if i < 0:
		return []
	return [Mostri._osso(p, p.scheletro.get_bone_name(i)), p.scheletro.get_bone_global_rest(i)]


static func _senza_ombra(mi: MeshInstance3D) -> MeshInstance3D:
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


# ------------------------------------------------------------------ Yan, il Cuore della Fornace
## Il corpo è scolpito (tools/effetti/capo_yan.py, da cui vengono i numeri; la pelle è capo_yan.gdshader). Qui resta quello che si muove: il mantice che gli respira sulla
## schiena, il fumo dei quattro camini, le faville, le gocce che cadono dal crogiolo e la luce della bocca, che si ravviva a ogni soffio.
static func _yan(p: Personaggio) -> void:
	if p.scheletro == null:
		return
	var petto := Mostri._osso(p, "chest")
	var q := _riposo(p, "chest")
	var luce := OmniLight3D.new()
	luce.position = q * Vector3(0, 1.66, 0.58)
	luce.light_color = Color(1.0, 0.80, 0.60)
	luce.light_energy = 1.4
	luce.omni_range = 9.0
	luce.shadow_enabled = false
	luce.distance_fade_enabled = true
	luce.distance_fade_begin = 50.0
	luce.distance_fade_length = 20.0
	petto.add_child(luce)
	var perno := Node3D.new()                                   # dove il mantice è imbullonato (MONTA in capo_yan.py): cade con lui, il soffietto ci si muove sopra
	perno.transform = q * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-15.0)).scaled(Vector3.ONE * 1.22), Vector3(0, 1.640, -0.268))
	petto.add_child(perno)
	var m := Soffietto.new()
	m.mesh = (Mostri._gusci["capo_yan"]["mantice_yan"] as Array)[0]
	m.material_override = Mostri._mat["cavo:yan_fornace:arma"]
	m.chi = p
	m.luce = luce
	perno.add_child(m)
	# il fumo e le faville: un disegno solo per tutte le bocche
	var bocche := PackedVector3Array([q * Vector3(0.266, 2.756, -0.641), q * Vector3(-0.253, 2.484, -0.519), q * Vector3(0.462, 2.224, -0.335), q * Vector3(-0.540, 2.340, -0.430)])
	var fumo := Equip.particelle(petto, 40, 1.05, 3.0, Color(0.20, 0.16, 0.15), Color(0.06, 0.06, 0.075), 0.62, true)
	fumo.color_ramp.offsets = PackedFloat32Array([0.0, 0.05, 0.22, 1.0])                                          # appena uscito lo tinge il fuoco che ha sotto
	fumo.color_ramp.colors = PackedColorArray([Color(0.60, 0.24, 0.08, 0.0), Color(0.46, 0.20, 0.09, 0.62), Color(0.17, 0.14, 0.14, 0.60), Color(0.06, 0.06, 0.075, 0.0)])
	var faville := Equip.particelle(petto, 26, 0.060, 1.5, Color(1.0, 0.42, 0.08), Color(0.85, 0.12, 0.02), 0.95)
	for c: CPUParticles3D in [fumo, faville]:
		c.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
		c.emission_points = bocche if c == fumo else bocche + PackedVector3Array([q * Vector3(0.05, 1.60, 0.34), q * Vector3(-0.07, 1.58, 0.34)])
		c.direction = q.basis * Vector3(0, 0.906, -0.423)
		c.spread = 14.0 if c == fumo else 34.0
	fumo.gravity = Vector3(0.18, 0.95, 0.08)
	fumo.initial_velocity_min = 0.18
	fumo.initial_velocity_max = 0.36
	faville.gravity = Vector3(0.2, 1.7, 0.1)
	faville.initial_velocity_min = 0.25
	faville.initial_velocity_max = 0.80
	# le gocce che si staccano dalla colata del crogiolo
	var gocce := Equip.particelle(Mostri._osso(p, "shoulder_R"), 5, 0.085, 0.80, Color(1.0, 0.46, 0.10), Color(0.90, 0.16, 0.02), 1.0)
	gocce.position = _riposo(p, "shoulder_R") * Vector3(-0.597, 1.767, -0.043)
	gocce.gravity = Vector3(0, -7.0, 0)
	gocce.spread = 6.0
	gocce.initial_velocity_max = 0.05


## Il mantice di Yan: si gonfia piano, soffia in fretta, e quando soffia la bocca del forno fa più luce.
class Soffietto:
	extends MeshInstance3D
	var chi: Personaggio
	var luce: OmniLight3D
	var _t := 0.0

	func _process(dt: float) -> void:
		if not is_instance_valid(chi) or chi.morto:               # da morto tace; se lo si rialza riprende a respirare
			return
		_t = fmod(_t + dt / 2.6, 1.0)
		var pieno := smoothstep(0.0, 0.66, _t) * (1.0 - smoothstep(0.70, 0.96, _t))
		scale.z = 0.66 + 0.46 * pieno
		luce.light_energy = 1.4 + 1.4 * smoothstep(0.68, 0.80, _t) * (1.0 - smoothstep(0.84, 1.0, _t))


# ------------------------------------------------------------------ il Re del Miraggio Rosso
## La figura è tutta scolpita (tools/effetti/capo_re.py). Qui resta quello che si muove da sé: i due cerchi di vetro spezzati, la città d'aria capovolta sopra la corona, la
## sabbia che cade dal quartiere crollato e dagli orli della veste, la luce che esce dalle finestre.
static func _re(p: Personaggio) -> void:
	if p.scheletro == null:
		return
	p.set_meta("cima", 3.5)                                  # la corona è una città, e sopra pende quella capovolta: il nome sta più su di tutt'e due
	var testa := Mostri._osso(p, "head")
	var fianchi := Mostri._osso(p, "hips")
	var qt := _riposo(p, "head")
	var qf := _riposo(p, "hips")
	for k in range(2):
		var a := Girevole.new()
		a.mesh = (Mostri._gusci["capo_re"]["anello_re"] as Array)[0]
		a.material_override = Mostri._mat["cavo:re_miraggio:arma"]
		a.set_instance_shader_parameter("suo", 0.3 + 0.4 * k)
		a.giri = -0.17 if k == 1 else 0.24
		a.transform = qf * Transform3D(Basis.from_euler(Vector3(0.20 - 0.38 * k, 1.3 * k, 0.15 - 0.33 * k)) * Basis.from_scale(Vector3.ONE * (0.98 + 0.20 * k)), Vector3(0, 1.36 - 0.44 * k, -0.08))
		fianchi.add_child(a)
	# la città che lui vede ancora: intera, capovolta sopra quella che gli resta in testa, come le città che appaiono in cielo nei giorni di calura
	var aria := MeshInstance3D.new()
	aria.mesh = (Mostri._gusci["capo_re"]["miraggio_re"] as Array)[0]
	aria.material_override = _aria_calda()
	aria.transform = qt * Transform3D(Basis.from_scale(Vector3(1.0, -1.0, 1.0)), Vector3(0, 6.13, 0))
	aria.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	aria.set_meta("svanisce", true)
	testa.add_child(aria)
	# la sabbia non smette di cadere: dal quartiere crollato della corona, e dagli orli della veste (la balza di sopra e quella di sotto, su tutt'e due le gambe).
	# L'osso, la forma dell'orlo, da che grado a che grado, di quanti metri cade
	for orlo: Array in [["head", _orlo_citta, -190.0, -92.0, 1.5],
			["thigh_L", _orlo_sopra, 12.0, 168.0, 1.05], ["thigh_R", _orlo_sopra, 12.0, 168.0, 1.05],
			["shin_L", _orlo_sotto, -180.0, 180.0, 0.80], ["shin_R", _orlo_sotto, -180.0, 180.0, 0.80]]:
		var osso := String(orlo[0])
		var velo := MeshInstance3D.new()
		velo.mesh = _tenda(osso.trim_suffix("_L").trim_suffix("_R"), orlo[1], deg_to_rad(orlo[2]), deg_to_rad(orlo[3]))
		velo.material_override = _sabbia_che_cade()
		velo.set_instance_shader_parameter("lunga", orlo[4])
		velo.extra_cull_margin = 1.0
		velo.transform = _riposo(p, osso) * Transform3D(Basis.from_scale(Vector3(-1.0 if osso.ends_with("_R") else 1.0, 1.0, 1.0)), Vector3.ZERO)
		velo.set_meta("svanisce", true)
		Mostri._osso(p, osso).add_child(_senza_ombra(velo))
	var luce := OmniLight3D.new()
	luce.position = qt * Vector3(0, 2.62, 0.46)
	luce.light_color = Color(1.0, 0.82, 0.60)
	luce.light_energy = 0.7
	luce.omni_range = 7.0
	luce.shadow_enabled = false
	testa.add_child(luce)


## Gli orli da cui cade la sabbia, nella posa ferma: a = da che parte, 0 davanti. Il ciglio della città dov'è crollata, e gli orli della veste a sinistra (le stesse misure
## di `corona`, `_veste` e `_balza` in tools/effetti/capo_re.py).
static func _orlo_citta(a: float) -> Vector3:
	return Vector3(0.216 * sin(a), 2.372 + 0.014 * sin(a * 9.0), -0.030 + 0.216 * cos(a))


static func _orlo_sopra(a: float) -> Vector3:
	var x := 0.350 * sin(a)
	return Vector3(x, 0.552 - 0.22 * x, -0.036 + (0.316 if cos(a) > 0.0 else 0.198) * cos(a))


static func _orlo_sotto(a: float) -> Vector3:
	var r := 0.168 * (1.0 - 0.22 * smoothstep(0.25, -0.70, cos(a)))
	return Vector3(0.156 + r * sin(a), 0.250 + 0.048 * cos(a) + 0.016 * cos(a * 5.0 + 2.0), -0.094 + r * cos(a))


## Una striscia appesa a un orlo: due file di punti nello stesso posto, quella di sotto la fa scendere lo shader (sabbia_re.gdshader).
static func _tenda(nome: String, orlo: Callable, da: float, a: float) -> Mesh:
	if Mostri._mesh.has("tenda_" + nome):
		return Mostri._mesh["tenda_" + nome]
	const PASSI := 28
	var punti := PackedVector3Array()
	var uv := PackedVector2Array()
	var lati := PackedInt32Array()
	var lunga := 0.0
	for i in range(PASSI + 1):
		var q: Vector3 = orlo.call(lerpf(da, a, float(i) / PASSI))
		if i > 0:
			lunga += q.distance_to(punti[-1])
		for v in range(2):
			punti.append(q)
			uv.append(Vector2(lunga, v))
		if i > 0:
			var k := i * 2
			lati.append_array([k - 2, k, k - 1, k, k + 1, k - 1])
	var pezzi := []
	pezzi.resize(Mesh.ARRAY_MAX)
	pezzi[Mesh.ARRAY_VERTEX] = punti
	pezzi[Mesh.ARRAY_TEX_UV] = uv
	pezzi[Mesh.ARRAY_INDEX] = lati
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, pezzi)
	Mostri._mesh["tenda_" + nome] = m
	return m


static func _sabbia_che_cade() -> ShaderMaterial:
	if not Mostri._mat.has("sabbia_re"):
		var m := ShaderMaterial.new()
		m.shader = load("res://shader/sabbia_re.gdshader")
		Mostri._mat["sabbia_re"] = m
	return Mostri._mat["sabbia_re"]


static var _calura: ShaderMaterial = null

## Il materiale del miraggio: prima il fondo, che scrive solo la profondità (delle torri si vede quella davanti e basta), poi la città d'aria.
static func _aria_calda() -> ShaderMaterial:
	if _calura == null:
		_calura = ShaderMaterial.new()
		_calura.shader = load("res://shader/miraggio_re_fondo.gdshader")
		_calura.render_priority = -1
		var su := ShaderMaterial.new()
		su.shader = load("res://shader/miraggio_re.gdshader")
		_calura.next_pass = su
	return _calura


## Un pezzo che gira piano attorno al suo asse (giri: radianti al secondo).
class Girevole:
	extends MeshInstance3D
	var giri := 0.2

	func _process(dt: float) -> void:
		rotate_object_local(Vector3.UP, dt * giri)


# ------------------------------------------------------------------ la Madre delle Canne Cantanti
## Tutta la figura è scolpita (tools/effetti/gigante_madre.py, da cui vengono i numeri; la pelle, e il vuoto che si vede fra le canne, è capo_madre.gdshader). Qui resta quello che si muove: il canneto
## che dondola, i tre cuccioli di germoglio che respirano nel nido, la luce che ne esce, i campanelli e le tavolette votive che i pellegrini le hanno legato addosso, le foglie che perde.
static func _madre(p: Personaggio) -> void:
	if p.scheletro == null or p.scheletro.find_bone("fuso_canneto") < 0:
		return
	var petto := Mostri._osso(p, "chest")
	var q := _riposo(p, "chest")
	var canneto := Canneto.new()
	canneto.di = p
	p.add_child(canneto)
	var luce := OmniLight3D.new()                              # davanti al nido: verde chiaro sul petto, sulle zampe e sull'erba
	luce.position = q * Vector3(0, 0.66, 0.98)
	luce.light_color = Color(0.62, 1.0, 0.60)
	luce.omni_range = 6.5
	luce.omni_attenuation = 1.3
	luce.shadow_enabled = false
	luce.distance_fade_enabled = true
	luce.distance_fade_begin = 50.0
	luce.distance_fade_length = 20.0
	petto.add_child(luce)
	canneto.luce = luce
	var cime := Mostri._osso(p, "fuso_canneto")
	var qc := _riposo(p, "fuso_canneto")
	for a: Array in APPESI:
		var c := Appesa.new()
		c.mesh = (Mostri._gusci["creatura_madre"][String(a[0])] as Array)[0]
		c.material_override = Mostri._mat["cavo:madre_canne"]
		c.di = p
		c.perno = qc * (a[1] as Vector3)
		c.gancio = 0.10
		c.fianco = qc.basis * Vector3(cos(float(a[2])), 0.0, sin(float(a[2])))
		c.set_meta("peso", 0.2)
		cime.add_child(_senza_ombra(c))
	var lucciole := _faville(Color(0.66, 1.0, 0.34))
	lucciole.amount = 10
	lucciole.lifetime = 4.5
	lucciole.preprocess = 4.5
	lucciole.position = _riposo(p, "spine") * Vector3(0, 0.98, -0.05)
	lucciole.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	lucciole.emission_box_extents = Vector3(0.26, 0.30, 0.50)
	lucciole.spread = 180.0
	lucciole.initial_velocity_min = 0.10
	lucciole.initial_velocity_max = 0.35
	lucciole.gravity = Vector3(0.05, 0.06, 0.03)
	Mostri._osso(p, "spine").add_child(lucciole)


## Che cosa pende dal canneto, da dove (nella scultura) e da che parte guarda. I punti li scrive `python3 tools/effetti/gigante_madre.py`.
const APPESI := []


## Il canneto sulla schiena della Madre, e quello che le vive dentro. Le cime delle canne sono legate a un osso loro (`fuso_canneto`): il vento le muove piano, i balzi e le zampate le lasciano indietro e le
## frustano avanti. I cuccioli respirano (`fuso_cuccioli`), e la luce del nido col loro respiro: è lo stesso ritmo di `respiro` in capo_madre.gdshader. Quando muore le canne si piegano e la luce va via.
class Canneto:
	extends Node
	var di: Personaggio = null
	var luce: OmniLight3D = null
	var _canne := -1
	var _cuccioli := -1
	var _da := -1                             # l'osso da cui si misurano gli strattoni
	var _dritte := Quaternion.IDENTITY        # com'è girato l'osso a riposo
	var _a := Vector2.ZERO                    # quanto pendono in avanti e di lato (radianti)
	var _v := Vector2.ZERO
	var _qui := Vector3.INF
	var _va := Vector3.ZERO
	var _t := randf() * 9.0
	var _spenta := 0.0

	func _ready() -> void:
		var sk := di.scheletro
		_canne = sk.find_bone("fuso_canneto")
		_cuccioli = sk.find_bone("fuso_cuccioli")
		_da = sk.get_bone_parent(_canne)
		_dritte = sk.get_bone_rest(_canne).basis.get_rotation_quaternion()

	func _process(dt: float) -> void:
		if di == null or dt <= 0.0 or not di.is_visible_in_tree():
			return
		dt = minf(dt, 0.05)
		_t += dt
		_spenta = move_toward(_spenta, 1.0 if di.morto else 0.0, dt / 1.4)
		var ferite := clampf(1.0 - di._vita_vista, 0.0, 1.0)
		var soffio := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.001 * 1.25)
		luce.light_energy = lerpf(0.5, 1.25, soffio) * (1.0 + 0.6 * ferite) * (1.0 - _spenta)
		var sk := di.scheletro
		sk.set_bone_pose_scale(_cuccioli, Vector3.ONE * (1.0 + 0.045 * soffio * (1.0 - _spenta)))
		var w := sk.global_transform * sk.get_bone_global_pose(_da)
		var alto := w * Vector3(0, 0.35, 0)              # si misura un poco sopra alla schiena: conta anche quanto si impenna
		var ora := (alto - _qui) / dt if _qui != Vector3.INF else Vector3.ZERO
		var spinta := ((ora - _va) / dt).limit_length(40.0) if _qui != Vector3.INF else Vector3.ZERO
		_va = ora
		_qui = alto
		var s := w.basis.orthonormalized().inverse() * spinta
		var vento := Vector2(sin(_t * 0.61 + 2.0) + 0.4 * sin(_t * 1.7), sin(_t * 0.83) + 0.45 * sin(_t * 1.9 + 1.0)) * 0.018 * (1.0 - _spenta) + Vector2(0.10, 0.24) * _spenta
		_v += (Vector2(-s.z, -s.x) * 0.55 - (_a - vento) * 60.0) * dt
		_v *= exp(-3.2 * dt)
		_a = (_a + _v * dt).limit_length(0.34)
		sk.set_bone_pose_rotation(_canne, _dritte * Quaternion(Vector3.RIGHT, _a.x) * Quaternion(Vector3.BACK, -_a.y))


# ------------------------------------------------------------------ Lian, la Dama della Luna Sommersa
static func _lian(p: Personaggio) -> void:
	var capo: Node3D = p.get("cappuccio")
	if capo == null:
		return
	var luna := Forme.luce(Color(0.86, 0.88, 1.0), 2.8)
	var rosa := Forme.luce(Color(1.0, 0.7, 0.9), 1.8)
	# la falce di luna dietro il capo: un arco di tre quarti, più spesso al centro
	var falce := Node3D.new()
	falce.position = Vector3(0, 0.12, -0.16)
	capo.add_child(falce)
	for k in range(40):
		var a := -2.2 + 4.4 * k / 39.0
		var grosso := 0.02 + 0.055 * (1.0 - absf(a) / 2.2)
		var s := _senza_ombra(Mostri._sfera(grosso, Vector3(sin(a) * 0.4, -cos(a) * 0.4 + 0.05, 0), luna, falce, Vector3(1.6, 1.0, 0.4)))
		s.rotation.z = a
	# la tiara: cinque petali aperti sopra il cappuccio
	for k in range(5):
		var a := (k - 2.0) * 0.42
		var pet := Mostri._cil(0.0, 0.035, 0.2, Vector3(sin(a) * 0.11, 0.24 + cos(a) * 0.05, 0.05), rosa, capo, Vector3(-0.2, 0, -a * 0.9), 5)
		pet.scale = Vector3(1.0, 1.0, 0.35)
		_senza_ombra(pet)
	# due veli lunghi dalle spalle
	var corpo := capo.get_parent() as Node3D
	for sx in [-1.0, 1.0]:
		var velo := MeshInstance3D.new()
		velo.mesh = Mostri._striscia(0.2, 1.5)
		velo.material_override = Mostri._nastro(Color(0.55, 0.5, 0.9), Color(0.9, 0.88, 1.0), 0.16, 0.0, 0.6, 1.0)
		velo.position = Vector3(sx * 0.26, 1.5, -0.14)
		velo.rotation.z = sx * 0.12
		_senza_ombra(velo)
		corpo.add_child(velo)


# ------------------------------------------------------------------ Colui che Sedeva (Vestigia del Trono Vuoto)
## L'ultimo re è rimasto seduto così a lungo che quando si alza il trono viene con lui (tools/effetti/capo_sedeva.py). Qui c'è quello che la pietra non può fare: la luna che si
## vede dal foro dello schienale, i pezzi della lama rotta che le stanno sospesi sopra, dove dovrebbero essere, i giuramenti inchiodati da chi si è inchinato, e il fiato.
static func _sedeva(p: Personaggio) -> void:
	if p.scheletro == null:
		return
	var pezzi: Dictionary = Mostri._gusci["capo_sedeva"]
	var petto := Mostri._osso(p, "chest")
	var qp := _riposo(p, "chest")
	const ZS := -0.318                                          # il mezzo dello schienale, il foro e le lame: i numeri di ZS, FORO e LAME in capo_sedeva.py
	var foro := Vector3(0, 2.785, ZS)
	# ---- la luna nel foro, e la luce che trabocca sulla pietra davanti e dietro
	if not Mostri._mat.has("sedeva:luna"):
		var ml := ShaderMaterial.new()
		ml.shader = load("res://shader/luna_foro.gdshader")
		Mostri._mat["sedeva:luna"] = ml
		var qm := QuadMesh.new()
		qm.size = Vector2.ONE * 2.0
		Mostri._mesh["sedeva:luna"] = qm
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Mostri._mesh["sedeva:luna"]
	mm.instance_count = 3
	mm.set_instance_transform(0, Transform3D(Basis.from_scale(Vector3(0.152, 0.152, 1)), foro))
	mm.set_instance_transform(1, Transform3D(Basis.from_scale(Vector3(0.47, 0.47, 1)), foro + Vector3(0, 0, 0.075)))
	mm.set_instance_transform(2, Transform3D(Basis.from_scale(Vector3(0.47, 0.47, 1)), foro - Vector3(0, 0, 0.075)))
	var luna := MultiMeshInstance3D.new()
	luna.multimesh = mm
	luna.transform = qp
	luna.material_override = Mostri._mat["sedeva:luna"]
	luna.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	luna.set_meta("svanisce", true)
	petto.add_child(luna)
	var luce := OmniLight3D.new()
	luce.position = qp * Vector3(0, 2.86, 0.16)
	luce.light_color = Color(0.84, 0.78, 1.0)
	luce.light_energy = 1.3
	luce.omni_range = 7.0
	luce.shadow_enabled = false
	petto.add_child(luce)
	# ---- la lama rotta: i suoi quattro pezzi stanno su da soli, staccati, e non smettono di provare a tornare a posto
	for k in range(4):
		var v: float = [2.370, 2.475, 2.590, 2.735][k] - 1.34 + 0.050 + 0.052 * k
		var u: float = [0.022, -0.030, 0.034, -0.012][k]
		var s := Sospesa.new()
		s.mesh = (pezzi["scheggia_sedeva_%d" % k] as Array)[0]
		s.material_override = Mostri._mat["cavo:colui_che_sedeva:arma"]
		s.sta = qp * Transform3D(Basis(Vector3(0, 0, 1), 0.10472), Vector3(-0.262 - v * sin(0.10472), 1.34 + v * cos(0.10472), ZS)) * Transform3D(Basis.IDENTITY, Vector3(-u, 0, [0.010, -0.022, 0.030, 0.006][k]))
		s.storto = Vector3([0.10, -0.16, 0.12, -0.08][k], [0.22, -0.34, 0.30, 0.16][k], [0.13, -0.20, 0.26, -0.10][k])
		s.fase = k * 1.9
		s.transform = s.sta
		petto.add_child(s)
	# ---- i giuramenti, inchiodati allo schienale: davanti e dietro. [lama, lato, quanto in alto, di fianco, dietro?, lungo]
	var mn := MultiMesh.new()
	mn.transform_format = MultiMesh.TRANSFORM_3D
	mn.mesh = Mostri._striscia(0.092, 0.46)
	const LAME := [[0.0, 1.30, 0.0, 0.040], [0.262, 1.34, 0.10472, 0.034], [0.410, 1.38, 0.24435, 0.031], [0.520, 1.44, 0.41888, 0.028]]
	const FOGLI := [[1, 1.0, 2.33, 0.030, false, 1.0], [2, 1.0, 1.96, -0.012, false, 0.78], [2, -1.0, 2.05, 0.014, false, 0.90], [3, -1.0, 1.78, -0.010, false, 0.62], [1, -1.0, 2.10, -0.026, false, 0.72],
		[0, 1.0, 2.30, 0.128, true, 1.05], [0, 1.0, 2.44, -0.136, true, 0.86], [1, 1.0, 2.16, 0.0, true, 0.80], [2, -1.0, 1.92, 0.0, true, 0.92]]
	mn.instance_count = FOGLI.size()
	for k in range(FOGLI.size()):
		var f: Array = FOGLI[k]
		var l: Array = LAME[int(f[0])]
		var su: float = float(f[2]) - float(l[1])
		var x: float = float(l[0]) + float(f[3]) * cos(float(l[2])) + su * sin(float(l[2]))
		var y: float = float(l[1]) - float(f[3]) * sin(float(l[2])) + su * cos(float(l[2]))
		var fuori: float = float(l[3]) + 0.012
		var gira := Basis(Vector3(0, 0, 1), 0.10 * sin(k * 2.4)) * (Basis(Vector3(0, 1, 0), PI) if f[4] else Basis.IDENTITY)
		mn.set_instance_transform(k, Transform3D(gira * Basis.from_scale(Vector3(1, float(f[5]), 1)), Vector3(x * float(f[1]), y, ZS - fuori if f[4] else ZS + fuori)))
	var fogli := MultiMeshInstance3D.new()
	fogli.multimesh = mn
	fogli.transform = qp
	var mat_n := Mostri._nastro(Color(0.80, 0.70, 0.54), Color(0.46, 0.07, 0.10), 0.050, 0.0, 0.06, 1.0)
	mat_n.set_shader_parameter("scritto", 0.092 / 0.46)
	fogli.material_override = mat_n
	fogli.set_meta("peso", 0.2)
	petto.add_child(fogli)
	petto.add_child(Alzato.new())
	# ---- il fiato di una parola che non finisce
	var testa := Mostri._osso(p, "head")
	var fiato := Equip.particelle(testa, 9, 0.17, 1.9, Color(0.74, 0.62, 1.0), Color(0.42, 0.30, 0.85), 0.42, true)
	fiato.position = _riposo(p, "head") * Vector3(0, 2.120, 0.150)
	fiato.direction = Vector3(0, -0.15, 1)
	fiato.spread = 16.0
	fiato.initial_velocity_min = 0.25
	fiato.initial_velocity_max = 0.55
	fiato.damping_min = 0.15
	fiato.damping_max = 0.35
	fiato.gravity = Vector3(0, 0.16, 0)


## Finché il re cammina, corona e manto non stanno sul seggio (Vestigia: gruppo «seggio_del_re»): li ha addosso. Conta solo quello del mondo: nei ritratti e al banco non c'è
## un'entità sopra di lui.
class Alzato:
	extends Node
	static var in_piedi := 0
	var _conta := false

	func _enter_tree() -> void:
		var su := get_parent()
		while su != null and not (su is Entita):
			su = su.get_parent()
		if su != null and not _conta:
			_conta = true
			in_piedi += 1
			get_tree().set_group("seggio_del_re", "visible", false)

	func _exit_tree() -> void:
		if _conta:
			_conta = false
			in_piedi -= 1
			get_tree().set_group("seggio_del_re", "visible", in_piedi == 0)


## Un pezzo che sta sospeso accanto a dove dovrebbe essere: ondeggia, si avvicina, e non ci arriva mai.
class Sospesa:
	extends MeshInstance3D
	var sta := Transform3D.IDENTITY
	var storto := Vector3.ZERO
	var fase := 0.0
	var _t := 0.0

	func _process(dt: float) -> void:
		if get_parent() is Cocci or not is_visible_in_tree():
			return
		_t += dt
		var prova := 0.5 + 0.5 * sin(_t * 0.55 + fase * 0.4)                       # 0 lontano, 1 quasi a posto
		var via := (1.0 - prova * prova)
		transform = sta * Transform3D(Basis.from_euler(storto * (0.35 + 0.65 * via) + Vector3(0.05, 0.07, 0.04) * sin(_t * 0.9 + fase)), Vector3(0.012 * sin(_t * 0.7 + fase), 0.034 * via + 0.010 * sin(_t * 1.1 + fase * 2.0), 0.0))


# ------------------------------------------------------------------ il Generale Senza Volto (Altopiano)
## È scolpito (tools/effetti/capo_generale.py). Qui gli si piantano nella schiena i sei stendardi: cinque portano la faccia di uno dei suoi, accesa da dentro, e una
## bandiera del colore che quello aveva addosso; il sesto ha la cornice vuota e un telo grezzo, e aspetta. Poi le faville che escono dal buco della porcellana.
static func _generale(p: Personaggio) -> void:
	if p.scheletro == null:
		return
	var pezzi: Dictionary = Mostri._gusci["capo_generale"]
	var petto := Mostri._osso(p, "chest")
	var qp := _riposo(p, "chest")
	if not Mostri._mat.has("generale:bandiera"):
		var mb := ShaderMaterial.new()
		mb.shader = load("res://shader/stendardo_volto.gdshader")
		mb.set_shader_parameter("misura", Vector2(Stendardo.LARGO, Stendardo.LUNGO))
		Mostri._mat["generale:bandiera"] = mb
		var t := PlaneMesh.new()
		t.orientation = PlaneMesh.FACE_Z
		t.size = Vector2.ONE
		t.center_offset = Vector3(0, -0.5, 0)
		t.subdivide_width = 3
		t.subdivide_depth = 9
		Mostri._mesh["generale:bandiera"] = t
	# da sinistra a destra di chi lo guarda di spalle (la cornice vuota sta a sinistra, dove l'arma non la copre): [faccia, da che parte, x della base, gradi, quanto scorre lungo l'asta, il colore]. Sono i numeri di ASTE, BASE_Y,
	# BASE_Z e INDIETRO in capo_generale.py.
	for z: Array in [[0, 1.0, 0.212, 63.0, -0.025, Color(0.80, 0.13, 0.07)], [1, 1.0, 0.135, 38.0, 0.005, Color(0.86, 0.53, 0.11)], [3, 1.0, 0.052, 14.0, 0.020, Color(0.80, 0.74, 0.62)],
			[2, -1.0, 0.052, 14.0, 0.020, Color(0.11, 0.21, 0.56)], [4, -1.0, 0.135, 38.0, 0.005, Color(0.07, 0.48, 0.36)], [5, -1.0, 0.212, 63.0, -0.025, Color(0.46, 0.17, 0.58)]]:
		var g := deg_to_rad(float(z[3]))
		var su := Vector3(sin(g) * float(z[1]), cos(g), -0.15).normalized()
		var avanti := (Vector3(0, 0, 1) - su * su.z).normalized()
		var s := Stendardo.new()
		s.mesh = (pezzi["stendardo_%d" % int(z[0])] as Array)[0]
		s.material_override = Mostri._mat["cavo:generale:arma"]
		s.set_instance_shader_parameter("suo", fposmod(int(z[0]) * 0.618, 1.0))
		s.sta = qp * Transform3D(Basis(su.cross(avanti), su, avanti), Vector3(float(z[2]) * float(z[1]), 1.700, -0.292) + su * float(z[4]))
		s.fase = int(z[0]) * 1.7
		s.transform = s.sta
		petto.add_child(s)
		var telo := MeshInstance3D.new()
		telo.mesh = Mostri._mesh["generale:bandiera"]
		telo.material_override = Mostri._mat["generale:bandiera"]
		telo.set_instance_shader_parameter("tinta", Color(z[5] as Color, 0.05 + 0.15 * int(z[0])))
		telo.set_meta("peso", 0.25)
		s.telo = telo
		s.appendi(qp.basis * Vector3.DOWN)
		petto.add_child(_senza_ombra(telo))
	# le facce accese gli fanno luce sulle spalle e sull'elmo
	var luce := OmniLight3D.new()
	luce.position = qp * Vector3(0, 2.66, -0.66)                # dietro al pennacchio: più vicino lo brucia
	luce.light_color = Color(1.0, 0.78, 0.55)
	luce.light_energy = 1.0
	luce.omni_range = 6.5
	luce.shadow_enabled = false
	petto.add_child(luce)
	# dal buco del volto escono le faville
	var fa := Equip.particelle(Mostri._osso(p, "head"), 9, 0.026, 1.25, Color(1.0, 0.78, 0.36), Color(1.0, 0.26, 0.05), 1.0)
	fa.position = _riposo(p, "head") * Vector3(0.052, 2.232, 0.126)
	fa.direction = Vector3(0.25, 0.75, 0.65)
	fa.spread = 24.0
	fa.initial_velocity_min = 0.10
	fa.initial_velocity_max = 0.42
	fa.gravity = Vector3(0, 0.45, 0)


## Uno stendardo piantato nella schiena: quando chi lo porta scatta o si gira la cima resta indietro, poi torna. La bandiera pende a piombo qualunque cosa faccia l'asta.
class Stendardo:
	extends MeshInstance3D
	const LARGO := 0.27
	const LUNGO := 0.66
	var sta := Transform3D.IDENTITY                 # com'è piantato, nello spazio del petto
	var telo: MeshInstance3D = null
	var fase := 0.0
	var _qui := Vector3.INF
	var _v := Vector3.ZERO
	var _molla := Vector2.ZERO
	var _corre := Vector2.ZERO
	var _t := 0.0

	## Il telo sta appeso alla traversa e cade verso `giu` (nello spazio del petto).
	func appendi(giu: Vector3) -> void:
		var x := transform.basis.x.normalized()
		var y := -giu.normalized()
		var z := x.cross(y)
		if z.length() < 0.25:                        # l'asta è quasi coricata: il telo non può chiudersi del tutto
			y = (y + transform.basis.y.normalized() * 0.5).normalized()
			z = x.cross(y)
		telo.transform = Transform3D(Basis(x * LARGO, y * LUNGO, z.normalized()), transform * Vector3(0, 0.757, 0.034))

	func _process(dt: float) -> void:
		var da := get_parent() as Node3D
		if da == null or da is Cocci or dt <= 0.0 or not is_visible_in_tree():
			return
		dt = minf(dt, 0.05)
		_t += dt
		var w := da.global_transform
		var s := maxf(0.05, absf(w.basis.get_scale().y))
		var gira := w.basis.orthonormalized().inverse()
		var q := w * (sta * Vector3(0, 0.9, 0))
		if _qui == Vector3.INF or _qui.distance_to(q) > 3.0 * s:
			_qui = q
			_v = Vector3.ZERO
		var v := ((q - _qui) / (dt * s)).limit_length(9.0)
		_qui = q
		var spinta := gira * (v - _v)                  # quanto è cambiata la corsa: la cima non le sta dietro
		_v = _v.lerp(v, 1.0 - exp(-7.0 * dt))
		_corre += (Vector2(-spinta.z, spinta.x) * 3.0 - _molla * 70.0 - _corre * 5.0) * dt
		_molla = (_molla + _corre * dt).limit_length(0.16)
		transform = Transform3D(Basis.from_euler(Vector3(_molla.x + 0.013 * sin(_t * 0.9 + fase), 0.0, _molla.y + 0.015 * sin(_t * 0.7 + fase * 1.7))) * sta.basis, sta.origin)
		if telo != null and is_instance_valid(telo) and telo.get_parent() == da:
			appendi(gira * (Vector3.DOWN - _v.limit_length(3.0) * 0.20))


# ------------------------------------------------------------------ Shen, il Custode Insonne (Cripta delle Mille Lanterne)
## Veglia da mille anni sulle lanterne della Cripta e se ne porta addosso una parte: un giogo di ferro sulle spalle da
## cui pendono, candele colate sugli spallacci, e dietro il capo l'aureola di occhi che non ha mai potuto chiudere.
## Quello che di Shen si muove o arde (il corpo è scolpito: tools/effetti/capo_shen.py, da cui vengono i numeri): l'aureola di nove occhi che guardano per conto loro, quello
## nel petto, i due dietro la maschera; le fiammelle sulle candele, in testa e sul giogo; le lanterne di turno, che pendono a piombo; i nastri coi nomi di chi dorme.
static func _insonne(p: Personaggio) -> void:
	if p.scheletro == null:
		return
	var pezzi: Dictionary = Mostri._gusci["capo_shen"]
	var pelle: Material = Mostri._mat["cavo:custode_insonne:arma"]
	var petto := Mostri._osso(p, "chest")
	var testa := Mostri._osso(p, "head")
	var qp := _riposo(p, "chest")
	var qt := _riposo(p, "head")
	if not Mostri._mat.has("occhi:insonne"):
		var mo := ShaderMaterial.new()
		mo.shader = load("res://shader/occhio_insonne.gdshader")
		Mostri._mat["occhi:insonne"] = mo
	# ---- l'aureola: sta sul giogo, non sulla testa, e resta ferma mentre lui si guarda attorno
	var au := MeshInstance3D.new()
	au.mesh = (pezzi["aureola_shen"] as Array)[0]
	au.material_override = pelle
	var centro := Vector3(0, 2.480, -0.262)
	au.transform = qp * Transform3D(Basis.IDENTITY, centro)
	petto.add_child(au)
	var q := _bulbo()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = q
	mm.instance_count = 10
	for k in range(9):
		var a := (k - 4.0) * 0.56
		var g := 0.172 if k == 4 else 0.130
		mm.set_instance_transform(k, Transform3D(Basis(Vector3(0, 0, 1), -a) * Basis.from_scale(Vector3.ONE * g), centro + Vector3(sin(a) * 0.440, cos(a) * 0.440, 0.0)))
	mm.set_instance_transform(9, Transform3D(Basis.from_scale(Vector3.ONE * 0.204), Vector3(0, 1.772, 0.186)))
	var occhi := MultiMeshInstance3D.new()
	occhi.multimesh = mm
	occhi.transform = qp
	occhi.material_override = Mostri._mat["occhi:insonne"]
	occhi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	occhi.set_meta("svanisce", true)
	petto.add_child(occhi)
	# gli occhi dietro la maschera: una mesh sola, perché guardino tutti e due dalla stessa parte
	if not Mostri._mesh.has("insonne:sguardo"):
		var st := SurfaceTool.new()
		for lato in [-1.0, 1.0]:
			st.append_from(q, 0, Transform3D(Basis(Vector3(0, 1, 0), lato * 0.22) * Basis(Vector3(0, 0, 1), lato * 0.12) * Basis.from_scale(Vector3.ONE * 0.060), Vector3(lato * 0.0462, 2.2263, 0.086)))
		Mostri._mesh["insonne:sguardo"] = st.commit()
	var sg := MeshInstance3D.new()
	sg.mesh = Mostri._mesh["insonne:sguardo"]
	sg.transform = qt
	sg.material_override = Mostri._mat["occhi:insonne"]
	sg.set_meta("svanisce", true)
	testa.add_child(_senza_ombra(sg))
	# ---- le fiammelle: salgono dritte anche quando si china
	if not Mostri._mesh.has("insonne:fiammella"):
		var qf := QuadMesh.new()
		qf.size = Vector2(0.24, 0.150)                       # la larghezza è in metri veri (vedi fiammella.gdshader), l'altezza cresce con lui
		qf.center_offset = Vector3(0, 0.064, 0)
		Mostri._mesh["insonne:fiammella"] = qf
		var mf := Famiglie._fiamma("insonne", Color(1.0, 0.60, 0.20), 2.3) as ShaderMaterial
		mf.set_shader_parameter("ritta", 1.0)
	for z: Array in [[testa, qt, [Vector3(0.000, 2.678, -0.030), Vector3(0.087, 2.583, -0.010), Vector3(-0.079, 2.548, 0.004), Vector3(0.053, 2.603, -0.100), Vector3(-0.060, 2.523, -0.088), Vector3(0.010, 2.498, 0.046),
				Vector3(0.115, 2.488, -0.066), Vector3(-0.117, 2.473, -0.042)]],
			[petto, qp, [Vector3(0.300, 2.252, -0.200), Vector3(0.380, 2.191, -0.200), Vector3(0.590, 2.307, -0.200), Vector3(0.815, 2.187, -0.200), Vector3(-0.300, 2.252, -0.200), Vector3(-0.380, 2.191, -0.200),
				Vector3(-0.590, 2.307, -0.200), Vector3(-0.815, 2.187, -0.200)]]]:
		var mf := MultiMesh.new()
		mf.transform_format = MultiMesh.TRANSFORM_3D
		mf.mesh = Mostri._mesh["insonne:fiammella"]
		mf.instance_count = (z[2] as Array).size()
		for k in range(mf.instance_count):
			mf.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * (0.86 + 0.28 * fposmod(k * 0.618, 1.0))), (z[2] as Array)[k]))
		var fi := MultiMeshInstance3D.new()
		fi.multimesh = mf
		fi.transform = z[1]
		fi.material_override = Famiglie._fiamma("insonne", Color(1.0, 0.60, 0.20), 2.3)
		fi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fi.set_meta("svanisce", true)
		(z[0] as Node3D).add_child(fi)
	var luce := OmniLight3D.new()
	luce.position = qp * Vector3(0, 2.92, 0.42)
	luce.light_color = Color(1.0, 0.82, 0.62)
	luce.light_energy = 1.1
	luce.omni_range = 7.0
	luce.shadow_enabled = false
	petto.add_child(luce)
	# ---- le lanterne: quattro al giogo, e la più grande al pastorale
	var viola := Color(0.60, 0.33, 1.0)
	var ambra := Color(1.0, 0.56, 0.18)
	for z: Array in [[Vector3(-0.900, 1.912, -0.198), 1.30, viola], [Vector3(-0.700, 1.974, -0.198), 1.02, ambra], [Vector3(0.700, 1.974, -0.198), 1.12, viola], [Vector3(0.900, 1.912, -0.198), 1.22, ambra]]:
		petto.add_child(_lanterna(p, pezzi, pelle, qp * (z[0] as Vector3), float(z[1]), z[2]))
	for a in p.armi:
		(a as Node3D).add_child(_lanterna(p, pezzi, pelle, Vector3(0, 1.646, 0.385), 1.62, viola))
	# ---- i nomi di chi dorme, scritti sui nastri
	var mn := MultiMesh.new()
	mn.transform_format = MultiMesh.TRANSFORM_3D
	mn.mesh = Mostri._striscia(0.105, 0.66)
	mn.instance_count = 4
	for k in range(4):
		var x: float = [-0.985, -0.500, 0.500, 0.985][k]
		mn.set_instance_transform(k, Transform3D(Basis(Vector3(0, 1, 0), 0.22 * signf(x)) * Basis.from_scale(Vector3(1, [1.10, 0.78, 0.92, 1.0][k], 1)), Vector3(x, 1.915 if absf(x) > 0.6 else 2.000, -0.236)))
	var nastri := MultiMeshInstance3D.new()
	nastri.multimesh = mn
	nastri.transform = qp
	var mat_n := Mostri._nastro(Color(0.86, 0.79, 0.64), Color(0.62, 0.36, 0.70), 0.055, 0.0, 0.10, 1.0)
	mat_n.set_shader_parameter("scritto", 0.105 / 0.66)
	nastri.material_override = mat_n
	nastri.set_meta("peso", 0.2)
	petto.add_child(nastri)


## La faccia di un occhio, larga 1,6 volte l'altezza e tonda come un bulbo: di sbieco si vede che sporge.
static func _bulbo() -> ArrayMesh:
	if Mostri._mesh.has("insonne:bulbo"):
		return Mostri._mesh["insonne:bulbo"]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in range(7):
		for k in range(11):
			var u := Vector2(k / 10.0, r / 6.0)
			var q := Vector2(u.x - 0.5, 0.5 - u.y)
			st.set_uv(u)
			st.set_normal(Vector3.BACK)
			st.add_vertex(Vector3(q.x * 1.6, q.y, 0.17 * (1.0 - 4.0 * q.x * q.x) * (1.0 - 2.4 * q.y * q.y)))
	for r in range(6):
		for k in range(10):
			var a := r * 11 + k
			for i in [a, a + 1, a + 11, a + 1, a + 12, a + 11]:
				st.add_index(i)
	Mostri._mesh["insonne:bulbo"] = st.commit()
	return Mostri._mesh["insonne:bulbo"]


static func _lanterna(p: Personaggio, pezzi: Dictionary, pelle: Material, perno: Vector3, taglia: float, tinta: Color) -> Appesa:
	var l := Appesa.new()
	l.mesh = (pezzi["lanterna_shen"] as Array)[0]
	l.material_override = pelle
	l.set_instance_shader_parameter("veste", Color(tinta, 1.0))
	l.set_instance_shader_parameter("suo", fposmod(perno.x * 1.7 + 0.5, 1.0))
	l.di = p
	l.perno = perno
	l.taglia = taglia
	l.gancio = 0.327
	l.position = perno + Vector3.DOWN * l.gancio * taglia
	l.scale = Vector3.ONE * taglia
	return l


## Una cosa che pende da un osso o da un'arma: resta a piombo mentre chi la porta si muove, e dondola. `perno` è il punto da cui pende, nello spazio di chi la tiene; la mesh
## ha il suo anello in (0, gancio, 0). Quando chi la porta va in pezzi ed è rimasta fra i cocci, la muovono loro.
class Appesa:
	extends MeshInstance3D
	var di: Personaggio = null
	var perno := Vector3.ZERO
	var gancio := 0.3
	var taglia := 1.0
	var fianco := Vector3.RIGHT               # il suo fianco destro, nello spazio di chi la tiene
	var _qui := Vector3.INF
	var _v := Vector3.ZERO
	var _x := Vector3.ZERO
	var _t := randf() * 9.0

	func _process(dt: float) -> void:
		var da := get_parent() as Node3D
		if da == null or da is Cocci or dt <= 0.0 or not is_visible_in_tree():
			return
		dt = minf(dt, 0.05)
		_t += dt
		var w := da.global_transform
		var s := absf(w.basis.get_scale().y) * taglia
		var q := w * perno
		var lungo := gancio * s
		if _qui == Vector3.INF or _qui.distance_to(q) > lungo * 4.0:
			_qui = q + Vector3.DOWN * lungo
			_v = Vector3.ZERO
		_v += (Vector3.DOWN * 12.0 + Vector3(sin(_t * 1.3), 0.0, cos(_t * 0.9)) * 0.35) * dt
		_v *= exp(-1.3 * dt)
		var nuovo := _qui + _v * dt
		nuovo = q + (nuovo - q).normalized() * lungo
		# non sale mai ritta sopra il suo perno (i colpi di un'arma lunga, più veloci di come cade, la lasciavano a testa in giù sull'uncino) e a terra si corica di fianco
		var piedi := di.global_position if di != null else q + Vector3.DOWN * 99.0
		var alto := q.y + 0.30 * lungo
		var y := clampf(nuovo.y, minf(piedi.y + 0.135 * s, alto), alto)
		if y != nuovo.y:
			var fuori := Vector3(nuovo.x - q.x, 0.0, nuovo.z - q.z)
			if fuori.length() < 0.05 * lungo:
				fuori = Vector3(q.x - piedi.x, 0.0, q.z - piedi.z) + Vector3(0.01, 0.0, 0.0)
			nuovo = Vector3(q.x, y, q.z) + fuori.normalized() * sqrt(maxf(lungo * lungo - (y - q.y) * (y - q.y), 0.1 * lungo * lungo))
		_v = ((nuovo - _qui) / dt).limit_length(14.0)
		_qui = nuovo
		var su := (q - _qui).normalized()
		# da che parte guarda: segue chi la porta, ma piano, sennò quando si corica gira su sé stessa di scatto
		var x := (w.basis * fianco).normalized()
		x = _x.lerp(x, minf(4.0 * dt, 1.0)) if _x != Vector3.ZERO else x
		x -= su * su.dot(x)
		_x = x.normalized() if x.length() > 0.05 else su.cross(w.basis.z).normalized()
		x = _x.rotated(su, 0.25 * sin(_t * 0.7))
		global_transform = Transform3D(Basis(x * s, su * s, x.cross(su) * s), q - su * lungo)


# ------------------------------------------------------------------ il Giurato Senza Riposo (Tempio dei Giuramenti Infranti)
## È la statua del tempio, quella in ginocchio e senza testa, che si è alzata: tutta la figura è scolpita (tools/effetti/capo_giurato.py) e dipinta (capo_giurato.gdshader).
## Qui resta quello che si muove: la fiamma fredda del rito, che gli esce dal collo mozzo (un quadrato solo: le cinque lingue le disegna capo_giurato_fiamma.gdshader), il suo
## chiarore sulle spalle e a terra, e le faville che salgono.
static func _giurato(p: Personaggio) -> void:
	if p.scheletro == null:
		return
	var collo := Mostri._osso(p, "neck")
	var fredda := Color(0.30, 0.98, 0.80)
	var bocca := _riposo(p, "neck") * Transform3D(Basis.IDENTITY, Vector3(0.0, 2.035, -0.026))          # dentro al collo, dritta come nella scultura
	if not Mostri._mat.has("giurato:fiamma"):
		var m := ShaderMaterial.new()
		m.shader = load("res://shader/capo_giurato_fiamma.gdshader")
		m.set_shader_parameter("colore", fredda)
		Mostri._mat["giurato:fiamma"] = m
	var fiamma := MeshInstance3D.new()          # un quadrato solo: lo mette in piedi e di fronte a chi guarda lo shader
	fiamma.mesh = Famiglie._quadro()
	fiamma.material_override = Mostri._mat["giurato:fiamma"]
	fiamma.transform = bocca
	fiamma.custom_aabb = AABB(Vector3(-0.7, -0.2, -0.7), Vector3(1.4, 1.6, 1.4))
	fiamma.set_meta("svanisce", true)
	collo.add_child(_senza_ombra(fiamma))
	var lume := OmniLight3D.new()              # quasi bianco: il verde lo danno la fiamma e la pelle, una luce tutta verde spegneva la ruggine e il muschio
	lume.light_color = Color(0.72, 1.0, 0.93)
	lume.light_energy = 0.7
	lume.omni_range = 5.0
	lume.omni_attenuation = 1.3
	lume.distance_fade_enabled = true
	lume.distance_fade_begin = 28.0
	lume.distance_fade_length = 10.0
	lume.position = bocca * Vector3(0.0, 0.62, 0.30)
	collo.add_child(lume)
	var su := _faville(fredda)
	su.transform = bocca * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.30, 0.0))
	collo.add_child(su)


## Faville che salgono da una fiamma: poche, e girano un poco salendo.
static func _faville(tinta: Color) -> CPUParticles3D:
	var c := CPUParticles3D.new()
	if not Mostri._mesh.has("favilla_fredda"):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.billboard_keep_scale = true
		m.albedo_texture = Fuoco._disco()
		var q := QuadMesh.new()
		q.size = Vector2(0.045, 0.045)
		q.material = m
		Mostri._mesh["favilla_fredda"] = q
	c.mesh = Mostri._mesh["favilla_fredda"]
	c.amount = 14
	c.lifetime = 1.7
	c.preprocess = 1.7
	c.local_coords = false
	c.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	c.emission_sphere_radius = 0.07
	c.direction = Vector3.UP
	c.spread = 18.0
	c.initial_velocity_min = 0.35
	c.initial_velocity_max = 0.95
	c.gravity = Vector3(0.0, 0.55, 0.0)
	c.scale_amount_min = 0.5
	c.scale_amount_max = 1.2
	var via := Curve.new()                     # si spengono salendo
	via.add_point(Vector2(0.0, 0.3))
	via.add_point(Vector2(0.2, 1.0))
	via.add_point(Vector2(1.0, 0.0))
	c.scale_amount_curve = via
	c.color = tinta
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.visibility_range_end = 40.0
	return c


# ------------------------------------------------------------------ il Colosso Ardente (Valle delle Braci)
## La fornata andata male: tutta la figura è scolpita (tools/effetti/gigante_colosso.py, da cui vengono i numeri) e dipinta (capo_colosso.gdshader). Qui resta lo sportello del forno, che pende
## da un cardine solo e gli sbatte sulla pancia, la luce della bocca che batte col cuore, il fumo e le faville.
static func _colosso(p: Personaggio) -> void:
	if p.scheletro == null or p.scheletro.find_bone("Spine") < 0:
		return
	var petto := Mostri._osso(p, "Spine")
	var q := _riposo(p, "Spine")
	var luce := Batticuore.new()
	luce.chi = p
	luce.position = q * Vector3(0, 1.98, 0.78)
	luce.light_color = Color(1.0, 0.78, 0.56)
	luce.omni_range = 13.0
	luce.shadow_enabled = false
	luce.distance_fade_enabled = true
	luce.distance_fade_begin = 60.0
	luce.distance_fade_length = 20.0
	petto.add_child(luce)
	var porta := Sportello.new()
	porta.mesh = (Mostri._gusci["creatura_colosso"]["sportello"] as Array)[0]
	porta.material_override = Mostri._mat["cavo:colosso_ardente"]
	porta.di = p
	porta.casa = q * Transform3D(Basis.IDENTITY, Vector3(0.214, 1.955, 0.372))              # CARDINE in gigante_colosso.py
	porta.transform = porta.casa
	petto.add_child(porta)
	# il fumo esce in cima all'arco e dalle crepe della schiena, le faville dalla bocca: un disegno per tutte
	var fumo := Equip.particelle(petto, 26, 1.15, 3.2, Color(0.20, 0.16, 0.15), Color(0.06, 0.06, 0.075), 0.50, true)
	fumo.color_ramp.offsets = PackedFloat32Array([0.0, 0.06, 0.24, 1.0])
	fumo.color_ramp.colors = PackedColorArray([Color(0.66, 0.26, 0.08, 0.0), Color(0.46, 0.20, 0.09, 0.30), Color(0.17, 0.14, 0.14, 0.34), Color(0.06, 0.06, 0.075, 0.0)])
	fumo.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	fumo.emission_points = PackedVector3Array([q * Vector3(-0.09, 2.24, 0.36), q * Vector3(0.10, 2.50, -0.26), q * Vector3(-0.26, 2.46, -0.22), q * Vector3(0.22, 2.44, -0.20)])
	fumo.direction = q.basis * Vector3(0, 0.96, 0.26)
	fumo.spread = 16.0
	fumo.gravity = Vector3(0.15, 0.95, 0.08)
	fumo.initial_velocity_min = 0.20
	fumo.initial_velocity_max = 0.45
	var faville := Equip.particelle(petto, 26, 0.075, 1.7, Color(1.0, 0.46, 0.09), Color(0.85, 0.12, 0.02), 0.95)
	faville.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	faville.emission_box_extents = Vector3(0.11, 0.09, 0.02)
	faville.position = q * Vector3(0, 2.02, 0.32)
	faville.direction = q.basis * Vector3(0, 0.55, 0.84)
	faville.spread = 34.0
	faville.gravity = Vector3(0.2, 1.6, 0.1)
	faville.initial_velocity_min = 0.35
	faville.initial_velocity_max = 1.25


## La luce che esce dalla bocca del Colosso: batte come il suo cuore (gli stessi tempi di capo_colosso.gdshader), più in fretta quando è ferito.
class Batticuore:
	extends OmniLight3D
	var chi: Personaggio
	var _t := 0.0

	func _process(dt: float) -> void:
		if not is_instance_valid(chi) or chi.morto:
			return
		_t += dt
		var ferite := clampf(1.0 - chi._vita_vista, 0.0, 1.0)
		var lento := fposmod(_t * 0.80, 1.0)
		var svelto := fposmod(_t * 1.60, 1.0)
		var colpo := lerpf(exp(-lento * 7.0) + 0.6 * exp(-absf(lento - 0.26) * 16.0), exp(-svelto * 5.0) + 0.6 * exp(-absf(svelto - 0.34) * 11.0), smoothstep(0.35, 0.65, ferite))
		light_energy = 0.65 + 0.35 * colpo + 0.50 * ferite


## Lo sportello del forno: pende da un cardine solo, davanti alla pancia. Dondola coi passi e coi colpi, non entra mai nel corpo (ci sbatte, e si sente), e quando il cuore è scoperto
## (sotto quattro decimi di vita, la terza fase) il cardine cede e cade a terra. Torna al suo posto se il Colosso si riprende.
class Sportello:
	extends MeshInstance3D
	var di: Personaggio = null
	var casa := Transform3D.IDENTITY          # dov'è il cardine, e com'è girato a riposo, nello spazio dell'osso
	var _a := Vector2.ZERO                    # in avanti, di lato (radianti)
	var _v := Vector2.ZERO
	var _qui := Vector3.INF
	var _va := Vector3.ZERO
	var _giu := 0.0                           # da quanto cade (secondi); 0 = è attaccato
	var _cade := Vector3.ZERO
	var _zitto := 0.0

	func _process(dt: float) -> void:
		var da := get_parent() as Node3D
		if da == null or da is Cocci or di == null or di.morto or dt <= 0.0 or not is_visible_in_tree():
			return
		dt = minf(dt, 0.05)
		_zitto = maxf(0.0, _zitto - dt)
		var ferite := 1.0 - di._vita_vista
		if _giu > 0.0:
			_a_terra(da, dt, ferite)
			return
		var w := da.global_transform * casa
		# il peso, meno quanto accelera il cardine: è così che i passi e i colpi lo fanno dondolare
		var ora := (w.origin - _qui) / dt if _qui != Vector3.INF else Vector3.ZERO
		var spinta := ((ora - _va) / dt).limit_length(26.0) if _qui != Vector3.INF else Vector3.ZERO
		_va = ora
		_qui = w.origin
		var g := w.basis.orthonormalized().inverse() * (Vector3.DOWN * 9.8 - spinta * 0.35)
		var lungo := 0.75
		_v += Vector2((g.z * cos(_a.x) + g.y * sin(_a.x)) / lungo, (g.x * cos(_a.y) + g.y * sin(_a.y)) / lungo) * dt
		_v *= exp(-1.1 * dt)
		_a += _v * dt
		if _a.x < 0.0:                                # la pancia
			if _v.x < -0.9 and _zitto <= 0.0:
				_zitto = 0.45
				Suoni.qui("bronzo_cade", global_position, -16.0, 0.72, 0)
			_a.x = 0.0
			_v.x *= -0.28
		_a.x = minf(_a.x, 1.35)
		_a.y = clampf(_a.y, -0.9, 0.9)
		transform = casa * Transform3D(Basis(Vector3.BACK, _a.y) * Basis(Vector3.LEFT, _a.x), Vector3.ZERO)
		if ferite > 0.60:
			_giu = 0.0001
			_cade = da.global_basis.z.normalized() * 1.6 + Vector3.UP * 1.2
			top_level = true
			global_transform = w * Transform3D(transform.basis, Vector3.ZERO)
			Suoni.qui("bronzo_rompe", global_position, -8.0, 0.7, 1)

	func _a_terra(da: Node3D, dt: float, ferite: float) -> void:
		var prima := _giu
		_giu += dt
		var suolo := di.global_position.y + 0.07
		var terra := global_position.y <= suolo + 0.02
		if not terra or prima < 0.1:
			_cade.y -= 9.8 * dt
			global_position += _cade * dt
			global_basis = Basis(global_basis.x.normalized(), -2.6 * dt) * global_basis      # si corica cadendo in avanti
			if global_position.y < suolo:
				global_position.y = suolo
				Suoni.qui("bronzo_cade", global_position, -5.0, 0.62, 1)
				var x := global_basis.x
				x = Vector3(x.x, 0.0, x.z).normalized()
				var s := global_basis.get_scale().y
				global_basis = Basis(x, Vector3.UP, x.cross(Vector3.UP)).orthonormalized() * Basis(Vector3.LEFT, -PI * 0.5 + 0.06) * Basis.from_scale(Vector3.ONE * s)
		if ferite < 0.30:                             # si è ripreso
			_giu = 0.0
			top_level = false
			_a = Vector2.ZERO
			_v = Vector2.ZERO
			_qui = Vector3.INF
			transform = casa


# ------------------------------------------------------------------ il Dormiente del Lago (Lago del Cielo Capovolto)
## L'isola che si è alzata: tutta la figura è scolpita (tools/effetti/gigante_dormiente.py, da cui vengono i numeri) e dipinta (capo_dormiente.gdshader). Qui resta l'acqua che non smette
## di colargli dagli orli, la barca legata al molo, il lume della cappella, le lucciole del pino, e la luce degli occhi quando, alla fine, li apre.
static func _dormiente(p: Personaggio) -> void:
	if p.scheletro == null or p.scheletro.find_bone("Spine") < 0:
		return
	var petto := Mostri._osso(p, "Spine")
	var q := _riposo(p, "Spine")
	var fianchi := Mostri._osso(p, "Hips")
	var qf := _riposo(p, "Hips")
	var barca := Appesa.new()
	barca.mesh = (Mostri._gusci["creatura_dormiente"]["barca"] as Array)[0]
	barca.material_override = Mostri._mat["cavo:dormiente_lago"]
	barca.di = p
	barca.perno = qf * Vector3(-0.5546, 1.5035, 0.4392)                                       # ORMEGGIO in gigante_dormiente.py
	barca.gancio = 0.12
	barca.fianco = qf.basis * Vector3(0.9135, 0.0, 0.4067)
	fianchi.add_child(barca)
	# l'acqua: l'osso, il nome dell'orlo, la sua forma, da dove a dove, di quanti metri cade, quanta ne scende
	for orlo: Array in [["LeftArm", "manica", _orlo_manica, -200.0, 25.0, 2.4, 1.0], ["LeftForeArm", "cuscino", _orlo_cuscino, 0.0, 57.3, 2.6, 0.8], ["LeftLeg", "calzone", _orlo_calzone, -180.0, 180.0, 0.72, 1.0],
			["RightLeg", "calzone", _orlo_calzone, -180.0, 180.0, 0.72, 0.7], ["Hips", "molo", _orlo_molo, 0.0, 57.3, 3.0, 0.40]]:
		var osso := String(orlo[0])
		var velo := MeshInstance3D.new()
		velo.mesh = _tenda("lago_" + String(orlo[1]), orlo[2], deg_to_rad(orlo[3]), deg_to_rad(orlo[4]))
		velo.material_override = _acqua_che_cola()
		velo.set_instance_shader_parameter("lunga", orlo[5])
		velo.set_instance_shader_parameter("portata", orlo[6])
		velo.extra_cull_margin = 1.5
		velo.transform = _riposo(p, osso) * Transform3D(Basis.from_scale(Vector3(-1.0 if osso.begins_with("Right") else 1.0, 1.0, 1.0)), Vector3.ZERO)
		velo.set_meta("svanisce", true)
		Mostri._osso(p, osso).add_child(_senza_ombra(velo))
	Edifici.luce_notte(q * Vector3(-0.255, 2.575, 0.055), Color(1.0, 0.78, 0.50), 1.5, 4.6, petto)       # davanti alla porta della cappella
	var occhi := Sveglio.new()
	occhi.chi = p
	occhi.position = _riposo(p, "Head") * Vector3(0.02, 2.60, 0.62)
	occhi.light_color = Color(0.66, 0.90, 1.0)
	occhi.omni_range = 9.0
	occhi.shadow_enabled = false
	occhi.visible = false
	Mostri._osso(p, "Head").add_child(occhi)
	var lucciole := _faville(Color(0.72, 1.0, 0.36))
	lucciole.amount = 12
	lucciole.lifetime = 4.2
	lucciole.preprocess = 4.2
	lucciole.position = q * Vector3(-0.56, 2.66, -0.10)
	lucciole.emission_sphere_radius = 0.30
	lucciole.spread = 180.0
	lucciole.initial_velocity_min = 0.10
	lucciole.initial_velocity_max = 0.35
	lucciole.gravity = Vector3(0.05, 0.02, 0.03)
	petto.add_child(lucciole)


## Gli orli da cui cola l'acqua, nella posa ferma (le misure di `_braccio`, `_cuscino`, `_stinco` e `_molo` in tools/effetti/gigante_dormiente.py): appena dentro al panno, così il filo
## ne esce da sotto. Il cuscino e il molo sono spezzate: a va da 0 a 1.
static func _orlo_manica(a: float) -> Vector3:
	return Vector3(0.704, 1.852, -0.024) + Vector3(0.866, 0.500, 0.0) * 0.176 * sin(a) + Vector3(0.0, 0.0, 0.178) * cos(a)


static func _orlo_calzone(a: float) -> Vector3:
	return Vector3(0.384 + 0.182 * sin(a), 0.326 + 0.018 * sin(a), 0.004 + 0.182 * cos(a))


static func _orlo_cuscino(a: float) -> Vector3:
	return Vector3(0.815, 1.322, 0.293).lerp(Vector3(1.089, 1.349, 0.045), a) + Vector3(0.0, 0.020 * sin(a * PI), 0.0)


static func _orlo_molo(a: float) -> Vector3:
	var su := [Vector3(-0.412, 1.525, 0.109), Vector3(-0.580, 1.498, 0.449), Vector3(-0.347, 1.502, 0.565), Vector3(-0.179, 1.529, 0.225)]
	var t := clampf(a, 0.0, 0.9999) * 3.0
	return (su[int(t)] as Vector3).lerp(su[int(t) + 1], fposmod(t, 1.0))


static func _acqua_che_cola() -> ShaderMaterial:
	if not Mostri._mat.has("acqua_dormiente"):
		var m := ShaderMaterial.new()
		m.shader = load("res://shader/acqua_dormiente.gdshader")
		Mostri._mat["acqua_dormiente"] = m
	return Mostri._mat["acqua_dormiente"]


## La luce degli occhi del Dormiente: spenta finché dorme, si accende quando li apre (gli stessi numeri di capo_dormiente.gdshader).
class Sveglio:
	extends OmniLight3D
	var chi: Personaggio
	var _t := 0.0

	func _process(dt: float) -> void:
		if get_parent() is Cocci or not is_instance_valid(chi) or chi.morto:
			return
		_t += dt
		var apre := smoothstep(0.845, 0.905, 1.0 - chi._vita_vista)
		visible = apre > 0.01
		light_energy = apre * (1.7 + 0.35 * sin(_t * 2.1) + 0.15 * sin(_t * 5.3))


# ------------------------------------------------------------------ il Custode della Serra (Giardino della Luna Sommersa)
## Tutta la figura è scolpita (tools/effetti/capo_serra.py) e dipinta (capo_serra.gdshader). Qui resta quello che una scultura non può fare: il vetro della campana, che
## quando lui cade va in frantumi per conto suo; il lume del fiore, che si posa sul petto e a terra; i petali che si staccano dal glicine e dal fiore.
static func _serra(p: Personaggio) -> void:
	if p.scheletro == null:
		return
	var testa := Mostri._osso(p, "head")
	var petto := Mostri._osso(p, "chest")
	var vetro := Campana.new()
	vetro.transform = _riposo(p, "head")
	testa.add_child(vetro)
	var lume := OmniLight3D.new()          # di un corallo molto schiarito: una luce color fiamma, sulla porcellana, sarebbe rossa
	lume.light_color = Color(1.0, 0.76, 0.66)
	lume.light_energy = 0.55
	lume.omni_range = 4.2
	lume.omni_attenuation = 1.3
	lume.distance_fade_enabled = true
	lume.distance_fade_begin = 28.0
	lume.distance_fade_length = 10.0
	lume.position = _riposo(p, "head") * Vector3(0.0, 2.30, 0.42)          # davanti alla campana: dentro bruciava il fiore
	testa.add_child(lume)
	# i petali: lilla dai grappoli, corallo dal fiore; pochi, e cadono piano girando
	for f: Array in [[Vector3(0.44, 2.05, 0.06), Vector3(0.14, 0.16, 0.08), 9, Color(0.62, 0.46, 0.98)], [Vector3(0.0, 1.62, 0.24), Vector3(0.16, 0.10, 0.04), 4, Color(1.0, 0.46, 0.36)]]:
		var c := _petali_che_cadono(int(f[2]), f[1], f[3])
		c.transform = _riposo(p, "chest") * Transform3D(Basis.IDENTITY, f[0])
		petto.add_child(c)


static func _petali_che_cadono(quanti: int, sparsi: Vector3, tinta: Color) -> CPUParticles3D:
	var c := CPUParticles3D.new()
	if not Mostri._mesh.has("petalo_che_cade"):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.4
		m.albedo_texture = Cielo._petalo()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.billboard_keep_scale = true
		var q := QuadMesh.new()
		q.size = Vector2(0.036, 0.050)
		q.material = m
		Mostri._mesh["petalo_che_cade"] = q
	c.mesh = Mostri._mesh["petalo_che_cade"]
	c.amount = quanti
	c.lifetime = 3.2
	c.preprocess = 3.0
	c.local_coords = false
	c.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	c.emission_box_extents = sparsi
	c.direction = Vector3(0.2, -1.0, 0.3)
	c.spread = 40.0
	c.initial_velocity_min = 0.05
	c.initial_velocity_max = 0.25
	c.gravity = Vector3(0.10, -0.62, 0.06)
	c.angle_min = -180.0
	c.angle_max = 180.0
	c.angular_velocity_min = -150.0
	c.angular_velocity_max = 150.0
	c.scale_amount_min = 0.7
	c.scale_amount_max = 1.25
	c.color = tinta
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.visibility_range_end = 32.0
	return c


## La campana di vetro, nella posa ferma: un tornio attorno al suo asse (le misure sono quelle di CAMPANA e VETRO in capo_serra.py). Quando il corpo va in pezzi Cocci
## nasconde quello che «svanisce»: in quel momento al suo posto cadono le schegge.
class Campana:
	extends MeshInstance3D

	func _init() -> void:
		mesh = Capi._vetri_campana()[0]
		if not Mostri._mat.has("vetro_serra"):
			var m := ShaderMaterial.new()
			m.shader = load("res://shader/capo_serra_vetro.gdshader")
			Mostri._mat["vetro_serra"] = m
		material_override = Mostri._mat["vetro_serra"]
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		set_meta("svanisce", true)
		visibility_changed.connect(_in_frantumi)

	func _in_frantumi() -> void:
		var c := get_parent() as Cocci
		if visible or c == null:
			return
		for z: Array in Capi._vetri_campana()[1]:
			var mi := MeshInstance3D.new()
			mi.mesh = z[0]
			mi.material_override = material_override
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.transform = transform * Transform3D(Basis.IDENTITY, z[1])
			c.add_child(mi)
			c._lancia(mi, 0.02, Vector3.ZERO)
		Suoni.qui("lanterna_muore", global_position, -7.0, 1.25, 0)


## La campana intera, e le sue sedici schegge: [mesh, [[scheggia, dove sta], …]]. Si fanno una volta sola.
static func _vetri_campana() -> Array:
	if not Mostri._mesh.has("campana_serra"):
		const GIRI := 44
		const PIANI := 20
		var profilo: Array[Vector2] = []          # raggio, altezza: il muro dritto, poi la cupola
		for k in range(PIANI + 1):
			var u := k / float(PIANI)
			if u < 0.40:
				profilo.append(Vector2(0.190, lerpf(2.112, 2.352, u / 0.40)))
			else:
				var a := (u - 0.40) / 0.60 * PI * 0.5
				profilo.append(Vector2(0.190 * cos(a), 2.352 + 0.186 * sin(a)))
		var punti := PackedVector3Array()
		var norm := PackedVector3Array()
		for k in range(PIANI + 1):
			var r := profilo[k]
			var su := 0.0 if r.y <= 2.352 else (r.y - 2.352) / 0.186
			for j in range(GIRI):
				var a := TAU * j / GIRI
				punti.append(Vector3(sin(a) * r.x, r.y, cos(a) * r.x - 0.012))
				norm.append(Vector3(sin(a) * maxf(0.001, sqrt(1.0 - su * su)), su, cos(a) * maxf(0.001, sqrt(1.0 - su * su))).normalized())
		var tri := PackedInt32Array()
		for k in range(PIANI):
			for j in range(GIRI):
				var a := k * GIRI + j
				var b := k * GIRI + (j + 1) % GIRI
				tri.append_array([a, a + GIRI, b, b, a + GIRI, b + GIRI])
		var intera := _da_liste(punti, norm, tri)
		# le schegge: a ogni triangolo il seme più vicino (sporcato, sennò i tagli sono dritti); hanno anche il rovescio, perché cadendo si girano
		var dado := RandomNumberGenerator.new()
		dado.seed = 48
		var semi: Array[Vector3] = []
		for k in range(16):
			semi.append(punti[dado.randi_range(0, punti.size() - GIRI - 1)])
		var mucchi := {}
		for t in range(0, tri.size(), 3):
			var c := (punti[tri[t]] + punti[tri[t + 1]] + punti[tri[t + 2]]) / 3.0
			c += Vector3(sin(c.y * 71.0 + c.z * 40.0), sin(c.x * 67.0 + c.z * 31.0), sin(c.x * 47.0 + c.y * 59.0)) * 0.014
			var quale := 0
			for k in range(semi.size()):
				if c.distance_squared_to(semi[k]) < c.distance_squared_to(semi[quale]):
					quale = k
			if not mucchi.has(quale):
				mucchi[quale] = []
			(mucchi[quale] as Array).append(t)
		var schegge: Array = []
		for quale: int in mucchi:
			var P := PackedVector3Array()
			var N := PackedVector3Array()
			var I := PackedInt32Array()
			var centro := Vector3.ZERO
			for t: int in mucchi[quale]:
				centro += punti[tri[t]] / (mucchi[quale] as Array).size()
			for faccia in [1.0, -1.0]:
				for t: int in mucchi[quale]:
					for v: int in ([0, 1, 2] if faccia > 0.0 else [0, 2, 1]):
						I.append(P.size())
						P.append(punti[tri[t + v]] - centro)
						N.append(norm[tri[t + v]] * faccia)
			schegge.append([_da_liste(P, N, I), centro])
		Mostri._mesh["campana_serra"] = [intera, schegge]
	return Mostri._mesh["campana_serra"]


static func _da_liste(punti: PackedVector3Array, norm: PackedVector3Array, tri: PackedInt32Array) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = punti
	a[Mesh.ARRAY_NORMAL] = norm
	a[Mesh.ARRAY_INDEX] = tri
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m
