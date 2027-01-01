class_name Cielo
extends Node
## Il cielo: l'ora del giorno e il tempo che fa. Li decide il server (server/cielo.js, messaggio `cielo`), così tutti
## vedono lo stesso cielo; qui l'ora avanza da sé fra un messaggio e l'altro e i valori del meteo si inseguono piano.
##  - `notte()` 0 giorno … 1 notte, `crepuscolo()` 0-1 (alba e tramonto), `dir_sole()` / `dir_luna()`;
##  - `m`: i valori del tempo che fa adesso (nubi, nebbia, luce, pioggia, neve, sabbia, petali, vento, lampi, bagnato);
##  - le particelle di pioggia, neve, sabbia e petali attorno a chi gioca, il bagliore dei lampi.
## I colori (cielo, nebbia, luce, passata finale) li mette tenebra.gd leggendo da qui.
## Impostazioni.stile: 2 giorno e notte come nel mondo, 0 sempre giorno, 1 sempre notte.

## Che cosa fa ogni tempo: nubi = quanto è coperto, nebbia = moltiplicatore della densità, luce = quanto sole resta.
const METEO := {
	"sereno": {"nubi": 0.12, "nebbia": 1.0, "luce": 1.0},
	"nuvoloso": {"nubi": 0.72, "nebbia": 1.5, "luce": 0.72},
	"pioggia": {"nubi": 0.95, "nebbia": 3.2, "luce": 0.55, "pioggia": 0.65, "bagnato": 1.0, "vento": 0.25},
	"temporale": {"nubi": 1.0, "nebbia": 4.2, "luce": 0.42, "pioggia": 1.0, "lampi": 1.0, "bagnato": 1.0, "vento": 0.6},
	"nebbia": {"nubi": 0.6, "nebbia": 17.0, "luce": 0.7},
	"neve": {"nubi": 0.8, "nebbia": 3.0, "luce": 0.78, "neve": 0.55, "vento": 0.15},
	"bufera": {"nubi": 1.0, "nebbia": 9.0, "luce": 0.55, "neve": 1.0, "vento": 1.0},
	"vento": {"nubi": 0.3, "nebbia": 4.5, "luce": 0.88, "sabbia": 0.5, "vento": 0.7},
	"tempesta": {"nubi": 0.75, "nebbia": 13.0, "luce": 0.6, "sabbia": 1.0, "vento": 1.0},
	"petali": {"nubi": 0.18, "nebbia": 1.0, "luce": 1.0, "petali": 1.0, "vento": 0.2},
	"cenere": {"nubi": 0.85, "nebbia": 3.4, "luce": 0.66, "cenere": 1.0, "vento": 0.15},
}
const CHIAVI := ["nubi", "nebbia", "luce", "pioggia", "neve", "sabbia", "petali", "cenere", "vento", "lampi", "bagnato"]
const NEUTRO := {"nubi": 0.12, "nebbia": 1.0, "luce": 1.0, "pioggia": 0.0, "neve": 0.0, "sabbia": 0.0, "petali": 0.0, "cenere": 0.0, "vento": 0.0, "lampi": 0.0, "bagnato": 0.0}
const INCLINA := 0.5236              # il sole passa a sud (+z), inclinato di 30°
const ORA_GIORNO := 10.0             # «sempre giorno»: il sole della grafica di prima
const ORA_NOTTE := 0.0               # «sempre notte»

static var subito := false         # prove (--cielo_subito=1): ora e tempo cambiano di colpo, senza sfumare
static var giorno_prova := 0.0     # prove e filmati (--cielo_giorno=14 --cielo_ora=5): un giorno in N secondi di gioco, da quell'ora
static var ora_prova := 9.0
var _t_prova := 0.0
var gioco
var meteo: Dictionary = {}           # zona del cielo → tempo, come l'ha mandato il server
var m: Dictionary = NEUTRO.duplicate()
var lampo := 0.0                     # 0-1: il bagliore del fulmine, cala in una frazione di secondo
var _h := 9.0                        # l'ora dell'ultimo messaggio…
var _h_ms := 0                       # …e quando è arrivato
var _giorno_s := 2880.0              # secondi veri per un giorno (0 = ora ferma)
var _attesa_lampo := 5.0
var _coda_lampo := 0.0
var _pioggia: GPUParticles3D
var _neve: GPUParticles3D
var _cenere: GPUParticles3D
var _sabbia: GPUParticles3D
var _petali: GPUParticles3D
var _antico: TempoAntico              # nello stile antico il tempo lo disegna lui, e quelle qui sopra non nascono nemmeno


func _ready() -> void:
	_giorno_s = float(Dati.gioco.get("CIELO", {}).get("giornoMin", 48)) * 60.0
	_h = float(Dati.gioco.get("CIELO", {}).get("oraInizio", 9))
	_h_ms = Time.get_ticks_msec()
	Rete.su("cielo", _su_cielo)


func _su_cielo(msg: Dictionary) -> void:
	_h = float(msg.get("h", _h))
	_h_ms = Time.get_ticks_msec()
	_giorno_s = float(msg.get("g", _giorno_s))
	meteo = msg.get("m", meteo)


## In una Prova del Sigillo non c'è cielo che cambi (quelle all'aperto hanno la loro notte).
func in_prova() -> bool:
	return gioco != null and gioco._zona_amb == "cripta"


## L'ora di adesso, 0-24.
func ora() -> float:
	if Impostazioni.stile == 0:
		return ORA_GIORNO
	if Impostazioni.stile == 1 or in_prova():
		return ORA_NOTTE
	if giorno_prova > 0.0:
		return fposmod(ora_prova + _t_prova / giorno_prova * 24.0, 24.0)
	if _giorno_s <= 0.0:
		return _h
	return fposmod(_h + float(Time.get_ticks_msec() - _h_ms) / 1000.0 / _giorno_s * 24.0, 24.0)


## 0 giorno pieno … 1 notte piena (le stesse ore di shared/cielo.js).
func notte() -> float:
	var c: Dictionary = Dati.gioco.get("CIELO", {})
	var h := ora()
	var alba := float(c.get("alba", 5.0))
	var giorno := float(c.get("giorno", 7.0))
	var tramonto := float(c.get("tramonto", 18.0))
	var sera := float(c.get("notte", 20.0))
	if h < alba or h >= sera:
		return 1.0
	if h < giorno:
		return 1.0 - smoothstep(alba, giorno, h)
	if h < tramonto:
		return 0.0
	return smoothstep(tramonto, sera, h)


## 0-1: quanto si è nel mezzo dell'alba o del tramonto.
func crepuscolo() -> float:
	var n := notte()
	return 4.0 * n * (1.0 - n)


func mattina() -> bool:
	return ora() < 12.0


## Verso il sole: sorge a est (+x) alle 6, tramonta a ovest alle 19, passando a sud.
func dir_sole() -> Vector3:
	var th := PI * (ora() - 6.0) / 13.0
	return Vector3(cos(th), sin(th) * cos(INCLINA), sin(th) * sin(INCLINA)).normalized()


## Verso la luna: resta bassa sull'orizzonte (dove la si vede anche con la visuale dall'alto) e lo percorre da est a ovest.
func dir_luna() -> Vector3:
	var t := fposmod(ora() - 19.0, 24.0) / 11.0
	var az := deg_to_rad(lerpf(22.0, 158.0, clampf(t, 0.0, 1.0)))
	var el := deg_to_rad(15.0 + 21.0 * sin(PI * clampf(t, 0.0, 1.0)))
	return Vector3(cos(az) * cos(el), sin(el), sin(az) * cos(el))


## Da dove viene la luce: il sole di giorno, la luna di notte, mai radente (le ombre resterebbero lunghissime).
func dir_luce() -> Vector3:
	var d := dir_sole() if notte() < 0.5 else dir_luna()
	var minimo := sin(deg_to_rad(17.0 if notte() < 0.5 else 38.0))
	if d.y < minimo:
		var piano := Vector3(d.x, 0.0, d.z)
		if piano.length() < 0.001:
			piano = Vector3(1, 0, 0)
		d = piano.normalized() * sqrt(1.0 - minimo * minimo) + Vector3(0, minimo, 0)
	return d.normalized()


## La zona del cielo in cui si è (shared/cielo.js: piana, altopiano, borgo, selva, distesa, arena).
func zona() -> String:
	if gioco == null or gioco.me == null:
		return "piana"
	var lontana: String = Mappe.mappa_a(gioco.me.x, gioco.me.z)
	if lontana != "":
		return lontana
	var n: String = gioco.nome_zona()
	if n.contains("Aurora"):
		return "borgo"
	if n.contains("Altopiano"):
		return "altopiano"
	return "piana"


## Il tempo che fa dove si è.
func tempo() -> String:
	if in_prova():
		return "sereno"
	return String(meteo.get(zona(), "sereno"))


## «14:05 · Pioggia», per l'interfaccia.
func testo() -> String:
	if in_prova():
		return ""
	var h := ora()
	var nome := String(Dati.gioco.get("CIELO", {}).get("meteo", {}).get(tempo(), {}).get("nome", ""))
	return "%02d:%02d%s" % [int(h), int(fmod(h, 1.0) * 60.0), (" · " + nome) if nome != "" else ""]


func _process(dt: float) -> void:
	if gioco == null or gioco.me == null:
		return
	_t_prova += dt
	var meta: Dictionary = METEO.get(tempo(), METEO.sereno)
	var k := 1.0 if subito else 1.0 - exp(-dt * 0.45)      # un cambio di tempo arriva in una manciata di secondi
	for c in CHIAVI:
		m[c] = lerpf(float(m[c]), float(meta.get(c, NEUTRO[c])), k)
	RenderingServer.global_shader_parameter_set(&"bagnato", float(m.bagnato))
	_lampi(dt)
	_particelle(dt)


func _lampi(dt: float) -> void:
	lampo = maxf(0.0, lampo - dt * 5.0)
	if float(m.lampi) < 0.4:
		_attesa_lampo = 3.0
		return
	if _coda_lampo > 0.0:                            # il secondo guizzo, un attimo dopo il primo
		_coda_lampo -= dt
		if _coda_lampo <= 0.0:
			lampo = 0.8
	_attesa_lampo -= dt
	if _attesa_lampo <= 0.0:
		_attesa_lampo = randf_range(5.0, 13.0)
		lampo = 1.0
		_coda_lampo = randf_range(0.12, 0.3)
		Suoni.suona("tuono", -9.0, randf_range(0.8, 1.05))


# ------------------------------------------------------------------ particelle
static func _puntino() -> GradientTexture2D:
	var tondo := Gradient.new()
	tondo.set_color(0, Color(1, 1, 1, 1))
	tondo.set_color(1, Color(1, 1, 1, 0))
	var gt := GradientTexture2D.new()
	gt.gradient = tondo
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	gt.width = 32
	gt.height = 32
	return gt


## Un petalo: un ovale a punta, più chiaro al centro.
static func _petalo() -> ImageTexture:
	var im := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for y in range(32):
		for x in range(32):
			var u := (x - 15.5) / 15.5
			var v := (y - 15.5) / 15.5
			var largo := 0.62 * sqrt(maxf(0.0, 1.0 - v * v)) * (0.75 + 0.25 * v)
			var a := clampf((largo - absf(u)) * 8.0, 0.0, 1.0)
			var chiaro := 1.0 - 0.25 * absf(u) / maxf(largo, 0.01)
			im.set_pixel(x, y, Color(chiaro, chiaro, chiaro, a))
	return ImageTexture.create_from_image(im)


func _nuvola(quante: int, vita: float, box: Vector3, vel_min: float, vel_max: float, mesh: QuadMesh, colore: Color, tex: Texture2D, striscia: bool) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = quante
	p.lifetime = vita
	p.preprocess = vita
	p.local_coords = false
	p.emitting = false
	p.visibility_aabb = AABB(Vector3(-60, -40, -60), Vector3(120, 80, 120))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = box
	pm.direction = Vector3(0, -1, 0)
	pm.spread = 4.0
	pm.initial_velocity_min = vel_min
	pm.initial_velocity_max = vel_max
	pm.gravity = Vector3.ZERO
	pm.scale_min = 0.7
	pm.scale_max = 1.3
	p.process_material = pm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = colore
	mat.albedo_texture = tex
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.disable_fog = false
	if striscia:
		p.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY
	else:
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		mat.billboard_keep_scale = true
	mesh.material = mat
	p.draw_pass_1 = mesh
	add_child(p)
	return p


func _crea() -> void:
	var goccia := QuadMesh.new()
	goccia.size = Vector2(0.016, 0.7)
	_pioggia = _nuvola(3800, 0.75, Vector3(19, 0.5, 19), 24.0, 30.0, goccia, Color(0.78, 0.85, 1.0, 0.3), null, true)
	var fiocco := QuadMesh.new()
	fiocco.size = Vector2(0.09, 0.09)
	_neve = _nuvola(3400, 6.5, Vector3(19, 0.5, 19), 1.3, 2.4, fiocco, Color(1, 1, 1, 0.92), _puntino(), false)
	var pn := _neve.process_material as ParticleProcessMaterial
	pn.spread = 25.0                 # (niente turbolenza: con quella accesa i fiocchi non si vedevano)
	# la cenere delle Vestigia: fiocchi grigi, radi, che scendono piano e di traverso
	var falda := QuadMesh.new()
	falda.size = Vector2(0.07, 0.07)
	_cenere = _nuvola(1500, 9.0, Vector3(19, 0.5, 19), 0.5, 1.1, falda, Color(0.62, 0.6, 0.64, 0.85), _puntino(), false)
	var pc := _cenere.process_material as ParticleProcessMaterial
	pc.spread = 40.0
	pc.gravity = Vector3(0.5, -0.35, 0.2)
	var granello := QuadMesh.new()
	granello.size = Vector2(0.035, 0.6)
	_sabbia = _nuvola(1100, 1.5, Vector3(3, 3.5, 22), 13.0, 21.0, granello, Color(0.95, 0.62, 0.4, 0.3), null, true)
	var ps := _sabbia.process_material as ParticleProcessMaterial
	ps.direction = Vector3(1, -0.04, 0.25)
	ps.spread = 7.0
	var petalo := QuadMesh.new()
	petalo.size = Vector2(0.15, 0.15)
	_petali = _nuvola(520, 8.0, Vector3(17, 0.5, 17), 0.7, 1.5, petalo, Color(1.0, 0.72, 0.82, 0.95), _petalo(), false)
	var pp := _petali.process_material as ParticleProcessMaterial
	pp.spread = 35.0
	pp.angle_min = -180.0
	pp.angle_max = 180.0
	pp.angular_velocity_min = -90.0
	pp.angular_velocity_max = 90.0


func _particelle(dt: float) -> void:
	var qui: Vector3 = gioco.me.global_position
	var vento := float(m.vento)
	# lo stesso vento muove mantelli e vesti (dentro le Prove non soffia)
	Personaggio.vento = Vector2.ZERO if in_prova() else Vector2(vento * 0.75, vento * 0.25)
	if _antico != null:
		_antico.visible = Antico.acceso()
	if Antico.acceso():
		if _antico == null:
			_antico = TempoAntico.new()
			add_child(_antico)
		_antico.aggiorna(dt, m, qui, lampo, in_prova())
		if _pioggia == null:
			return
		for p in [_pioggia, _neve, _sabbia, _cenere, _petali]:          # (si è appena cambiato stile con F8)
			p.emitting = false
			p.visible = false
		return
	if _pioggia == null:
		_crea()
	_dose(_pioggia, float(m.pioggia), qui + Vector3(-vento * 3.0, 13.0, 0))
	(_pioggia.process_material as ParticleProcessMaterial).direction = Vector3(vento * 0.3, -1, vento * 0.08)
	_dose(_neve, float(m.neve), qui + Vector3(-vento * 9.0, 8.5, -vento * 3.0))
	(_neve.process_material as ParticleProcessMaterial).gravity = Vector3(vento * 7.0, -vento * 1.5, vento * 2.5)
	_dose(_sabbia, float(m.sabbia), qui + Vector3(-16.0, 3.0, -4.0))
	_dose(_cenere, float(m.cenere), qui + Vector3(-3.0, 7.5, -1.0))
	_dose(_petali, float(m.petali), qui + Vector3(-vento * 4.0, 8.0, 0))
	(_petali.process_material as ParticleProcessMaterial).gravity = Vector3(vento * 2.5, 0, vento * 1.0)


func _dose(p: GPUParticles3D, quanto: float, dove: Vector3) -> void:
	var si := quanto > 0.03 and not in_prova()
	p.emitting = si
	p.visible = si or p.visible and quanto > 0.005
	if si:
		p.amount_ratio = clampf(quanto, 0.05, 1.0)
		p.global_position = dove
