class_name Funghi
extends RefCounted
## Il Micelio della Selva e il Fiore di Luna della Dama, nello stile antico (1 gennaio): legno marcio, cuoio bagnato, pelle secca. I pezzi li scolpisce tools/effetti/creature_funghi.py, la materia
## a quadretti è quella di tutte le creature (creature_antiche.gd); qui ci sono i colori, dove si appendono i pezzi e come si muovono. Li chiamano Famiglie.crea e Cripta.fiore_luna.
##   Saltafungo (31)              un ceppo storto che salta su cinque radici ad artiglio, sotto un cappuccio di cuoio bagnato che cola; la corteccia si è spaccata a saetta e dentro brucia ancora. Il campanello appeso alla
##                                tesa e il sandalo fra le radici erano di un pellegrino.
##   Soffiaspore (34)             tre gambi attorcigliati e in cima un mantice di pelle. La bocca gliel'avevano cucita, e sopra un sigillo di carta: i punti hanno ceduto. Mentre prepara la nube si
##                                gonfia a bocca stretta, poi la spalanca.
##   Patriarca del Micelio (38)   élite. Un tronco marcio curvo sotto tre tettoie di fungo laccato, come i tetti di una pagoda in rovina; le radici gli scendono addosso come una veste, il micelio gli fa
##                                da barba. Chi si è seduto lì non si è più alzato: fra le tettoie restano il teschio e il cappello di paglia, e al bastone da pellegrino ora si appoggia lui.
## Da fermi dormono: affondano nell'erba, le spaccature si chiudono e la brace quasi si spegne; un fungo marcio come gli altri.
## Una brace sola per specie, in fondo a qualcosa: calda, verde marcio, rosso fondo, fredda (il fiore, l'unico con una luce vera: chi gioca lo deve trovare in fretta). Niente occhi, niente macchie.

## Il modello s'importa senza versioni leggere (generate_lods=false in creature_funghi.glb.import): luce e materie stanno nei colori dei vertici, che Godot semplificando non guarda, e in gioco le
## versioni leggere si vedono già da vicino (Antico.figura). Qui non facevano risparmiare niente: le forme nascono già leggere.
const FILE := "creature_funghi"

## forma: i gesti che fa (Fungo.anima). gambo: quanto sta in alto l'attacco della cappella, meno dieci centimetri; cima: quant'è alta la cappella da lì in su.
## pezzi: [forma scolpita, a che cosa è attaccata (corpo, cap), di che materia è, dove]; pende: lo stesso, per quello che dondola. Le materie sono quelle di CreatureAntiche.materia; `come`: "apre" i corpi con le spaccature, "orli" le cose sottili.
const RICETTE := {
	"fungo_saltatore": {"forma": "punta", "gambo": 0.62, "cima": 0.598, "salto": 0.34, "passo": 6.0, "gesti": {"attacco": [1.0, 0.42], "attacco_2": [1.05, 0.45]},
		"pezzi": [["saltatore_ceppo", "corpo", "legno"], ["saltatore_cappella", "cap", "pelle"], ["saltatore_lembi", "cap", "brandelli"]], "pende": ["saltatore_campana", "cap", "cosa", Vector3(0.385, -0.175, 0.300)],
		"spore": [Color(0.34, 0.25, 0.17), 22, 0.26, 0.9, "corpo", Vector3(0, 1.07, 0)],
		"legno": {"come": "apre", "prima": [Color(0.36, 0.25, 0.16), 0.0, 0.05, 0.0, 3], "seconda": [Color(0.64, 0.55, 0.34), 0.0, 0.0, 0.0, 6], "terza": [Color(1.0, 0.64, 0.22), 0.0, 0.0, 1.7, 9], "macchia": Color(0.06, 0.04, 0.025), "macchie": 0.55},
		"pelle": {"come": "apre", "prima": [Color(0.38, 0.25, 0.15), 0.0, 0.45, 0.0, 0], "seconda": [Color(0.52, 0.42, 0.28), 0.0, 0.0, 0.0, 10], "terza": [Color(0.13, 0.085, 0.055), 0.0, 0.0, 0.0, 0], "macchia": Color(0.07, 0.045, 0.03), "macchie": 0.6},
		"brandelli": {"come": "orli", "prima": [Color(0.42, 0.28, 0.17), 0.0, 0.2, 0.0, 0], "macchia": Color(0.07, 0.045, 0.03), "macchie": 0.6, "strappi": 0.32, "sventola": 0.012},
		"cosa": {"prima": [Color(0.30, 0.21, 0.10), 0.8, 0.0, 0.0, 2], "seconda": [Color(0.50, 0.42, 0.26), 0.0, 0.0, 0.0, 6], "macchia": Color(0.05, 0.04, 0.03), "macchie": 0.4}},
	"fungo_sporifero": {"forma": "alto", "gambo": 1.2, "cima": 0.646, "salto": 0.22, "passo": 5.0, "gesti": {"attacco": [1.05, 0.44], "attacco_2": [1.1, 0.46]},
		"pezzi": [["sporifero_gambo", "corpo", "legno"], ["sporifero_vescia", "cap", "pelle"], ["sporifero_lembi", "cap", "brandelli"], ["sporifero_sigillo", "cap", "carta"]],
		"spore": [Color(0.40, 0.39, 0.21), 44, 0.14, 1.2, "cap", Vector3(0, 0.15, 0.40)],
		"legno": {"come": "apre", "prima": [Color(0.27, 0.24, 0.17), 0.0, 0.05, 0.0, 3], "seconda": [Color(0.36, 0.29, 0.18), 0.0, 0.0, 0.0, 0], "terza": [Color(0.05, 0.04, 0.03), 0.0, 0.0, 0.0, 9], "macchia": Color(0.045, 0.04, 0.025), "macchie": 0.55},
		"pelle": {"come": "apre", "prima": [Color(0.41, 0.37, 0.22), 0.0, 0.3, 0.0, 0], "seconda": [Color(0.66, 0.58, 0.38), 0.0, 0.0, 0.0, 6], "terza": [Color(0.50, 0.54, 0.17), 0.0, 0.0, 0.9, 9], "macchia": Color(0.10, 0.08, 0.035), "macchie": 0.75, "orlo": Vector3(0.58, 0.60, 0.40), "carbone": 0.0, "cova": 0.45},
		"brandelli": {"come": "orli", "prima": [Color(0.36, 0.28, 0.16), 0.0, 0.0, 0.0, 0], "macchia": Color(0.07, 0.05, 0.025), "macchie": 0.6, "strappi": 0.42, "sventola": 0.012},
		"carta": {"come": "orli", "prima": [Color(0.74, 0.64, 0.44), 0.0, 0.0, 0.0, 8], "seconda": [Color(0.07, 0.05, 0.05), 0.0, 0.0, 0.0, 8], "macchia": Color(0.20, 0.12, 0.06), "macchie": 0.5, "strappi": 0.22, "sventola": 0.016}},
	"patriarca_micelio": {"forma": "patriarca", "gambo": 0.8, "cima": 0.414, "salto": 0.12, "passo": 3.4, "gesti": {"attacco": [1.2, 0.5], "attacco_2": [1.2, 0.48]},
		"pezzi": [["patriarca_tronco", "corpo", "legno"], ["patriarca_mensole", "cap", "pelle"], ["patriarca_barba", "corpo", "micelio"], ["patriarca_frange", "cap", "micelio"], ["patriarca_bronzo", "corpo", "cosa", Vector3(0.640, 1.120, 0.500)]],
		"pende": ["patriarca_anelli", "corpo", "cosa", Vector3(0.640, 1.170, 0.500)], "spore": [Color(0.40, 0.26, 0.20), 40, 0.46, 1.1, "corpo", Vector3(0, 1.25, 0)],
		"legno": {"come": "apre", "prima": [Color(0.31, 0.24, 0.17), 0.0, 0.05, 0.0, 3], "seconda": [Color(0.60, 0.53, 0.38), 0.0, 0.0, 0.0, 5], "terza": [Color(0.92, 0.20, 0.05), 0.0, 0.0, 2.2, 9], "macchia": Color(0.05, 0.04, 0.03), "macchie": 0.5, "orlo": Vector3(0.55, 0.30, 0.30)},
		"pelle": {"come": "apre", "prima": [Color(0.33, 0.175, 0.10), 0.0, 0.35, 0.0, 7], "seconda": [Color(0.56, 0.48, 0.34), 0.0, 0.0, 0.0, 10], "terza": [Color(0.58, 0.47, 0.27), 0.0, 0.0, 0.0, 1], "macchia": Color(0.05, 0.03, 0.025), "macchie": 0.6, "cerchi": 7.0},
		"micelio": {"come": "orli", "prima": [Color(0.66, 0.62, 0.50), 0.0, 0.0, 0.0, 6], "macchia": Color(0.22, 0.18, 0.12), "macchie": 0.45, "strappi": 0.45, "sventola": 0.014},
		"cosa": {"prima": [Color(0.50, 0.38, 0.19), 0.8, 0.0, 0.0, 2], "macchia": Color(0.05, 0.04, 0.03), "macchie": 0.4}},
}


static func ha(ty: String) -> bool:
	return RICETTE.has(ty)


static func crea(ty: String, sc: float) -> Personaggio:
	return Fungo.crea(ty, RICETTE[ty], sc)


const SHADER := {"apre": "creatura_antica_fungo", "petalo": "creatura_antica_petalo"}

## Un pezzo con la sua materia. Chi si apre e i petali hanno uno shader loro; `sc`: chi è più grande ha i quadretti della stessa misura. Le cose sottili non fanno ombra.
static func _pezzo(nome: String, di: String, r: Dictionary, sc: float, padre: Node3D) -> MeshInstance3D:
	var come := String(r.get("come", ""))
	var c := r.duplicate()
	c.erase("come")
	c["fitto"] = float(c.get("fitto", 36.0)) * sc
	var m := CreatureAntiche.materia(di, c, come == "orli")
	if SHADER.has(come):
		var sh: Shader = load("res://shader/%s.gdshader" % SHADER[come])
		if m.shader != sh:
			m.shader = sh
	var mi := CreatureAntiche.metti(FILE, nome, m, padre, Vector3.ZERO, Vector3.ZERO, SHADER.has(come))
	mi.set_meta("ten", true)   # col cielo «sempre notte» niente velo dei nemici (Tenebra.vela_corpo): non segue gli strappi né le labbra che si aprono, e si vedrebbe la stoffa che non c'è
	return mi


## Una manciata di spore, a comando (restart): polvere che prende la luce del posto e ricade piano. Niente luce sommata.
static func _spore(ty: String, c: Color, quante: int, raggio: float, forza: float, in_avanti: bool) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = quante
	p.lifetime = 1.7
	p.one_shot = true
	p.explosiveness = 0.88
	p.emitting = false
	p.visibility_aabb = AABB(Vector3(-5, -2, -5), Vector3(10, 8, 10))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var k := "funghi:spore:" + ty          # come si muovono e com'è fatto un granello: uno per specie, non uno per fungo
	if Mostri._mat.has(k):
		p.process_material = Mostri._mat[k]
		p.draw_pass_1 = Mostri._mesh[k]
		return p
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = raggio
	pm.direction = Vector3(0, 0.25, 1) if in_avanti else Vector3(0, 1, 0.5)          # chi soffia soffia in faccia
	pm.spread = 30.0 if in_avanti else 62.0
	pm.initial_velocity_min = 0.7 * forza
	pm.initial_velocity_max = 2.6 * forza
	pm.gravity = Vector3(0, -0.25, 0)
	pm.damping_min = 1.4
	pm.damping_max = 2.6
	pm.angle_min = 0.0
	pm.angle_max = 360.0
	pm.scale_min = 0.45
	pm.scale_max = 1.2
	var cresce := Curve.new()
	cresce.add_point(Vector2(0, 0.25))
	cresce.add_point(Vector2(0.25, 0.8))
	cresce.add_point(Vector2(1, 1.25))
	var ct := CurveTexture.new()
	ct.curve = cresce
	pm.scale_curve = ct
	var sfuma := Gradient.new()
	sfuma.offsets = PackedFloat32Array([0.0, 0.08, 0.5, 1.0])
	sfuma.colors = PackedColorArray([Color(c, 0.0), Color(c, 0.55), Color(c.lightened(0.08), 0.32), Color(c.lightened(0.12), 0.0)])
	var gt := GradientTexture1D.new()
	gt.gradient = sfuma
	pm.color_ramp = gt
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.40, 0.40)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.albedo_texture = Equip.sbuffo()
	m.roughness = 1.0
	m.metallic_specular = 0.0
	m.disable_receive_shadows = true
	q.material = m
	p.draw_pass_1 = q
	Mostri._mat[k] = pm
	Mostri._mesh[k] = q
	return p


# ------------------------------------------------------------------ chi cammina sulle radici
class Fungo:
	extends Famiglie.Desta
	var corpo: Node3D            # il gambo e tutto quello che ci sta attaccato (è qui la scala)
	var cap: Node3D              # la cappella (ondeggia in ritardo sul corpo)
	var sbuffo: GPUParticles3D
	var salto := 0.0
	var alto_salto := 0.34
	var passo := 6.0             # saltelli al secondo × PI
	var affonda := 0.1
	var forma := "punta"
	var cima := 0.6              # dov'è la cima della cappella, sopra il gambo
	var pelli: Array[MeshInstance3D] = []          # i pezzi che si accendono e si aprono
	var _aperto := -1.0
	var _sveglio := -1.0
	var pende: Node3D            # quello che gli è rimasto appeso: dondola in ritardo
	var _pende_ang := Vector2.ZERO
	var _pende_v := Vector2.ZERO
	var _prima := Vector3.ZERO   # dov'era l'attacco un attimo fa, e quanto andava
	var _andava := Vector3.ZERO

	static func crea(ty: String, r: Dictionary, sc: float) -> Personaggio:
		var p := Fungo.new()
		p.scala = sc
		p.forma = r.forma
		p.gesti = r.gesti
		p.alto_salto = r.salto
		p.passo = r.passo
		p.cima = r.cima
		p.affonda = 0.11 * sc
		p.altezza = (float(r.gambo) + p.cima + 0.5) * sc
		p.perno = Node3D.new()
		p.add_child(p.perno)
		p.corpo = Node3D.new()
		p.corpo.scale = Vector3.ONE * sc
		p.perno.add_child(p.corpo)
		p.cap = Node3D.new()
		p.cap.position = Vector3(0, 0.1 + float(r.gambo), 0)
		p.corpo.add_child(p.cap)
		for v: Array in r.pezzi:
			var mi := Funghi._pezzo(v[0], ty + ":" + String(v[2]), r[v[2]], sc, p.cap if v[1] == "cap" else p.corpo)
			mi.position = v[3] if v.size() > 3 else Vector3.ZERO
			p.pelli.append(mi)
		if r.has("pende"):
			p.pende = Node3D.new()
			p.pende.position = r.pende[3]
			(p.cap if r.pende[1] == "cap" else p.corpo).add_child(p.pende)
			p.pelli.append(Funghi._pezzo(r.pende[0], ty + ":" + String(r.pende[2]), r[r.pende[2]], sc, p.pende))
		# le spore: uno sbuffo quando lancia (e quando muore)
		var s: Array = r.spore
		p.sbuffo = Funghi._spore(ty, s[0], s[1], s[2], s[3], s[4] == "cap")
		p.sbuffo.position = s[5]
		(p.cap if s[4] == "cap" else p.corpo).add_child(p.sbuffo)
		for m in p.pelli:
			m.set_instance_shader_parameter("fase", randf())
		p.anima(0.0)
		return p

	## Le spore partono quando arriva il colpo: sempre per chi soffia, per gli altri solo nel lancio.
	func a_segno() -> void:
		if sbuffo != null and (forma == "alto" or gesto == "lancio"):
			sbuffo.restart()

	func muori() -> void:
		super.muori()
		if sbuffo != null:
			sbuffo.restart()

	func punta() -> Vector3:
		return perno.transform * (corpo.transform * (cap.transform * Vector3(0, cima, 0)))

	## Quanto è viva la brace e quanto sono aperte le spaccature. Si scrive solo quando cambia.
	func _mostra(sveglio: float, aperto: float) -> void:
		if absf(sveglio - _sveglio) > 0.01:
			_sveglio = sveglio
			for m in pelli:
				m.set_instance_shader_parameter("desta", sveglio)
		if absf(aperto - _aperto) > 0.01:
			_aperto = aperto
			for m in pelli:
				m.set_instance_shader_parameter("apre", aperto)

	## Il campanello, gli anelli del bastone: pendono sempre a piombo, e restano indietro quando lui scatta.
	func _dondola(dt: float) -> void:
		if pende == null or dt <= 0.0:
			return
		var su := perno.transform * (corpo.transform * (cap.transform if pende.get_parent() == cap else Transform3D.IDENTITY))
		var qui := su * pende.position
		var va := (qui - _prima) / dt
		var spinta := (va - _andava) * 0.16
		_prima = qui
		_andava = va
		var d := minf(dt, 0.033)
		_pende_v += (-_pende_ang * 90.0 - _pende_v * 3.2) * d + Vector2(clampf(spinta.z, -2.5, 2.5), clampf(-spinta.x, -2.5, 2.5))
		_pende_ang = (_pende_ang + _pende_v * d).clampf(-1.1, 1.1)
		pende.basis = su.basis.orthonormalized().transposed() * Basis.from_euler(Vector3(_pende_ang.x, 0.0, _pende_ang.y))

	func anima(dt: float) -> void:
		var d := Famiglie._morbido(desta)
		if morto:
			# si affloscia: il gambo cede da un lato, la cappella si rovescia e rimbalza; la brace si spegne
			var f := Mostri.caduta(fine, 0.6, 0.08)
			perno.transform = _da.interpolate_with(Transform3D(Basis.from_euler(Vector3(0.0, _da.basis.get_euler().y, 0.5)) * Basis.from_scale(Vector3(1.25, 0.4, 1.25)), Vector3(_da.origin.x, -affonda, _da.origin.z)), f)
			cap.rotation = Vector3(0.3 * f, 0.0, 0.7 * f)
			cap.scale = cap.scale.lerp(Vector3.ONE, minf(1.0, fine * 4.0))
			_mostra(d * maxf(0.0, 1.0 - fine * 1.6), d * maxf(0.0, 1.0 - fine * 2.5))
			_dondola(dt)
			return
		# saltelli: su e giù con lo schiacciamento all'atterraggio
		var mov := clampf(vel / 2.0, 0.0, 1.0)
		if mov > 0.05:
			salto += dt * passo
		else:
			salto = lerpf(salto, roundf(salto / PI) * PI, minf(1.0, dt * 8.0))
		var hop := absf(sin(salto)) * mov
		var terra := (1.0 - absf(sin(salto))) * mov
		# i gesti: quanto è stirato, chinato, voltato, piegato di lato; dove va; quanto è gonfia la cappella e quanto resta indietro
		var stira := 1.0
		var china := 0.0
		var torce := 0.0
		var lato := 0.0
		var alza := 0.0
		var avanza := 0.0
		var gonfia := 1.0
		var ritardo := 0.0
		match forma + ":" + gesto:
			"punta:attacco":
				# la testata: si schiaccia all'indietro come una molla, poi salta e picchia con la punta
				stira = _tre(1.0, 0.66, 1.16) - 0.16 * oscilla
				china = _tre(0.0, -0.42, 1.12) + 0.12 * oscilla
				avanza = -0.16 * carica + 0.8 * affondo
				alza = 0.42 * sin(PI * clampf((g - g_segno + SCATTO) / 0.34, 0.0, 1.0)) if in_gesto else 0.0
				ritardo = -0.35 * carica + 0.3 * affondo
			"punta:attacco_2":
				# la trottola: si torce, gira su sé stesso e colpisce con la tesa
				var k := clampf((g - g_segno + 0.24) / 0.24, 0.0, 1.0) if in_gesto else 0.0
				torce = lerpf(-1.2 * sale, TAU, k * k) + 0.4 * oscilla
				stira = _tre(1.0, 0.78, 1.0) - 0.1 * oscilla
				china = _tre(0.0, 0.18, 0.72)
				avanza = -0.12 * carica + 0.7 * affondo
				alza = 0.2 * sin(PI * clampf((g - g_segno + 0.2) / 0.4, 0.0, 1.0)) if in_gesto else 0.0
			"alto:attacco":
				# lo sbuffo: inspira gonfiandosi all'indietro, poi si china di colpo e soffia
				stira = _tre(1.0, 0.84, 1.08)
				china = _tre(0.0, -0.32, 0.72) + 0.12 * oscilla
				avanza = -0.12 * carica + 0.3 * affondo
				gonfia = _tre(1.0, 1.34, 0.78) - 0.12 * oscilla
				ritardo = -0.2 * carica + 0.35 * affondo
			"alto:attacco_2":
				# la frustata: si piega tutto da un lato e scatta dall'altro
				lato = _tre(0.0, 0.62, -0.42) - 0.1 * oscilla
				torce = _tre(0.0, 0.6, -0.4)
				china = _tre(0.0, -0.1, 0.62)
				avanza = -0.1 * carica + 0.35 * affondo
				gonfia = _tre(1.0, 1.25, 0.82)
				ritardo = -0.25 * carica + 0.3 * affondo
			"patriarca:attacco":
				# lo schianto: si solleva sulle radici, alto quanto può, poi si lascia cadere in avanti con tutta la cappella
				stira = _tre(1.0, 1.24, 0.7) + 0.14 * oscilla
				china = _tre(0.0, -0.24, 0.5) + 0.06 * oscilla
				alza = 0.34 * carica
				avanza = -0.14 * carica + 0.5 * affondo
				ritardo = -0.12 * carica + 0.2 * affondo + 0.1 * oscilla
			"patriarca:attacco_2":
				# la cappellata: si volta di spalla e falcia con la mensola
				torce = _tre(0.0, -0.95, 0.75) + 0.06 * oscilla
				lato = _tre(0.0, -0.22, 0.3)
				china = _tre(0.0, 0.0, 0.78) + 0.06 * oscilla
				stira = _tre(1.0, 0.86, 1.04)
				avanza = -0.12 * carica + 0.42 * affondo
			"punta:lancio", "alto:lancio", "patriarca:lancio":
				# la nube: la cappella si gonfia sempre di più tremando e schiaccia il gambo; poi scoppia verso l'alto
				var p := _attesa()
				stira = _tre(1.0, 0.92 - 0.16 * p, 1.24) - 0.2 * oscilla
				gonfia = _tre(1.0, 1.12 + 0.26 * p, 0.8) + 0.02 * p * carica * sin(t * 46.0)
				china = _tre(0.0, -0.12, 0.2)
				alza = 0.24 * affondo
		var sy := (1.0 + 0.16 * hop - 0.14 * terra + 0.02 * sin(t * 1.6 + fase)) * lerpf(1.0, stira, d)
		perno.position = Vector3(0, (hop * alto_salto + alza) * scala - affonda * (1.0 - d), (avanza - 0.1 * urto) * scala)
		perno.rotation = Vector3(china + mov * 0.12 - urto * 0.3, torce, lato + urto * 0.22 * urto_lato + 0.05 * sin(salto) * mov)
		perno.scale = Vector3(1.0 / sqrt(sy), sy, 1.0 / sqrt(sy))
		cap.rotation = Vector3(-0.22 * hop + 0.16 * terra + 0.04 * sin(t * 1.3 + fase) + ritardo - 0.2 * urto, 0.0, 0.05 * sin(t * 1.1 + fase * 2.0) + 0.1 * sin(salto * 0.5) * mov)
		cap.scale = Vector3(pow(gonfia, 0.85), pow(gonfia, 1.25), pow(gonfia, 0.85)) if forma == "alto" else Vector3.ONE * gonfia          # il mantice si allunga più che allargarsi
		_mostra(d, d * (_tre(0.55, 0.16, 1.35) if forma == "alto" else 0.72 + 0.28 * maxf(carica, affondo) + 0.25 * urto))          # chi soffia trattiene il fiato a bocca stretta, poi la spalanca
		_dondola(dt)


# ------------------------------------------------------------------ il Fiore di Luna
## Lo scudo che la Dama fa sbocciare a metà scontro: dal cranio di una bestia esce un ramo nero, e il ramo si apre come una mano attorno a un fiore di pelle secca con una luce fredda in fondo.
## Quando lo abbattono il ramo si spezza e va giù; il cranio e le radici restano dov'erano.
const FIORE := {
	"ramo": {"come": "apre", "prima": [Color(0.20, 0.16, 0.14), 0.0, 0.25, 0.0, 3], "seconda": [Color(0.62, 0.55, 0.40), 0.0, 0.0, 0.0, 5], "terza": [Color(0.35, 0.63, 0.79), 0.0, 0.0, 2.4, 9], "macchia": Color(0.03, 0.025, 0.025), "macchie": 0.45, "orlo": Vector3(0.45, 0.60, 0.85)},
	"petali": {"come": "petalo", "prima": [Color(0.60, 0.49, 0.33), 0.0, 0.0, 0.0, 0], "terza": [Color(0.32, 0.61, 0.78), 0.0, 0.0, 1.5, 9], "macchia": Color(0.075, 0.045, 0.030), "macchie": 0.5, "strappi": 0.6, "sventola": 0.014, "fitto": 54.0},
}


static func fiore(scala: float) -> Personaggio:
	return Fiore.crea(2.0 * scala)


## Il polline freddo che il fiore lascia andare: fili sottili che salgono dritti e si spengono sopra di lui. Si muovono, e dall'altra parte della sala è quello che si vede per primo.
static func _polline(k: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 15
	p.lifetime = 2.6
	p.preprocess = 2.6
	p.randomness = 0.4
	p.visibility_aabb = AABB(Vector3(-1, -1, -1) * k, Vector3(2, 5, 2) * k)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var chiave := "funghi:polline:%.2f" % k          # uno per tutti i fiori di quella misura
	if Mostri._mat.has(chiave):
		p.process_material = Mostri._mat[chiave]
		p.draw_pass_1 = Mostri._mesh[chiave]
		return p
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.13 * k
	pm.direction = Vector3.UP
	pm.spread = 7.0
	pm.initial_velocity_min = 0.55 * k
	pm.initial_velocity_max = 1.05 * k
	pm.gravity = Vector3.ZERO
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.35
	pm.turbulence_noise_scale = 2.2
	pm.turbulence_influence_min = 0.03
	pm.turbulence_influence_max = 0.07
	pm.angle_min = -14.0
	pm.angle_max = 14.0
	pm.scale_min = 0.45
	pm.scale_max = 1.2
	var sfuma := Gradient.new()
	sfuma.offsets = PackedFloat32Array([0.0, 0.15, 0.55, 1.0])
	sfuma.colors = PackedColorArray([Color(0.30, 0.68, 0.96, 0.0), Color(0.30, 0.68, 0.96, 1.0), Color(0.22, 0.56, 0.88, 0.85), Color(0.14, 0.38, 0.70, 0.0)])
	var gt := GradientTexture1D.new()
	gt.gradient = sfuma
	pm.color_ramp = gt
	p.process_material = pm
	# un filo affusolato, non una stecca: a punta sotto e sopra, più largo verso l'alto
	var punti := PackedVector3Array()
	for v: Vector2 in [Vector2(0.0, -0.10), Vector2(-0.013, 0.02), Vector2(0.0, 0.07), Vector2(0.013, 0.02)]:
		punti.append(Vector3(v.x, v.y, 0.0) * k)
	var forma := []
	forma.resize(Mesh.ARRAY_MAX)
	forma[Mesh.ARRAY_VERTEX] = punti
	forma[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK])
	forma[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var q := ArrayMesh.new()
	q.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, forma)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.disable_receive_shadows = true
	m.disable_fog = true
	q.surface_set_material(0, m)
	p.draw_pass_1 = q
	Mostri._mat[chiave] = pm
	Mostri._mesh[chiave] = q
	return p


class Fiore:
	extends Personaggio
	const ROTTURA := Vector3(0.065, 0.300, -0.075)          # dove il ramo si spezza (ROTTURA_LUNA in creature_funghi.py)
	const CALICE := Vector3(0.0, 1.5, 0.0)                  # dove sono attaccati i petali
	const CUORE := Vector3(0.0, 1.860, 0.0)                 # dove sta la luce
	const SBOCCIA := 0.7                                    # quanto ci mette, in secondi
	var tutto: Node3D
	var ramo: Node3D
	var petali: Node3D
	var luci: Array[MeshInstance3D] = []
	var lume: OmniLight3D
	var polline: GPUParticles3D
	var misura := 1.0
	var t := 0.0
	var nato := 1.0              # 0 chiuso … 1 sbocciato
	var fine := 0.0              # 0 → 1 mentre cade
	var _trema := 0.0
	var _trema_v := 0.0
	var _luce := -1.0
	var _mosso := false

	static func crea(k: float) -> Personaggio:
		var p := Fiore.new()
		p.misura = k
		p.altezza = 2.6 * k + 0.3
		p.tutto = Node3D.new()
		p.add_child(p.tutto)
		p.ramo = Node3D.new()
		p.ramo.position = ROTTURA
		p.tutto.add_child(p.ramo)
		p.petali = Node3D.new()
		p.petali.position = CALICE - ROTTURA
		p.ramo.add_child(p.petali)
		Funghi._pezzo("luna_base", "fiore_luna:ramo", FIORE.ramo, k, p.tutto)
		var r := Funghi._pezzo("luna_ramo", "fiore_luna:ramo", FIORE.ramo, k, p.ramo)
		r.position = -ROTTURA
		var f := Funghi._pezzo("luna_petali", "fiore_luna:petali", FIORE.petali, k, p.petali)
		f.position = -CALICE
		p.luci = [r, f]
		for m in p.luci:
			m.set_instance_shader_parameter("fase", 0.3)
		# la stessa luce sul cranio, sulle radici e per terra: nella sala della Dama i fiori sono a tredici metri, e si devono trovare con un'occhiata
		p.lume = OmniLight3D.new()
		p.lume.light_color = Color(0.50, 0.76, 1.0)
		p.lume.omni_range = 4.6 * k
		p.lume.omni_attenuation = 1.3
		p.lume.light_specular = 0.2
		p.lume.position = CUORE - ROTTURA
		p.ramo.add_child(p.lume)
		p.polline = Funghi._polline(k)
		p.polline.position = CUORE - ROTTURA
		p.ramo.add_child(p.polline)
		p._in_posa()
		return p

	func muovi(_v: float, dt: float) -> void:
		_da_lontano(dt)
		if not _mosso:
			_mosso = true
			nato = 0.0
		t += dt
		nato = minf(1.0, nato + dt / SBOCCIA)
		if morto:
			fine = minf(1.0, fine + dt / 0.9)
		var d := minf(dt, 0.05)
		_trema_v += (-_trema * 260.0 - _trema_v * 9.0) * d
		_trema = clampf(_trema + _trema_v * d, -0.3, 0.3)
		_in_posa()

	## Esce dalla terra, si apre, e la luce si accende per ultima; poi respira appena. Abbattuto va giù come un ramo secco, i petali si schiacciano e la luce si spegne.
	func _in_posa() -> void:
		var esce := Famiglie._morbido(clampf(nato * 1.8, 0.0, 1.0))
		var apre := Famiglie._morbido(clampf(nato * 1.7 - 0.7, 0.0, 1.0))
		var giu := Mostri.caduta(fine, 0.55, 0.07)
		tutto.scale = Vector3(1.0, lerpf(0.15, 1.0, esce), 1.0) * misura
		ramo.rotation = Vector3(-1.46 * giu + _trema * 0.35, 0.0, 0.22 * giu + 0.012 * sin(t * 0.9))
		var largo := lerpf(0.42, 1.0, apre) * (1.0 + 0.018 * sin(t * 1.5)) + _trema * 0.25
		petali.scale = Vector3(largo, lerpf(0.92, 1.0, apre), largo * (1.0 - 0.45 * giu))
		var luce := apre * maxf(0.0, 1.0 - fine * 1.5) * (0.86 + 0.14 * sin(t * 2.2))          # batte piano, come un cuore che dorme
		if absf(luce - _luce) > 0.01:
			_luce = luce
			lume.light_energy = 4.2 * luce
			lume.visible = luce > 0.02
			polline.emitting = luce > 0.5
			for m in luci:
				m.set_instance_shader_parameter("desta", luce)

	func colpito() -> void:
		_trema_v = minf(_trema_v + 2.6, 4.0)

	func muori() -> void:
		if morto:
			return
		morto = true
		fine = 0.0
		_segno_elite(false)

	func rialza() -> void:
		morto = false
		fine = 0.0
		_segno_elite(true)
