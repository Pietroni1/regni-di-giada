class_name Anime
extends RefCounted
## Come si vedono le anime delle armi leggendarie (regole e nomi: shared/anime.js, server/anime.js; progetto: note/anime.md). Il server manda un `fx` `anima` appena il potere parte, con `ms` =
## fra quanto arriva il colpo: qui la cosa si vede partire, volare e arrivare in quell'istante, quando arrivano anche i numeri. Ogni anima porta nel mondo una cosa sua, scolpita
## (modelli/anime.glb, tools/effetti/anime.py): la vipera, l'airone, le gru di carta, la luna in catene, il ciliegio, il braciere di bronzo, le schegge di specchio, la stella appesa.
## Quello che resta acceso (la spada piantata, i macigni, la luna…) è un nodo `Resta` tenuto in `_accese`, uno per arma: i messaggi dopo lo ritrovano lì.

# [colore, chiaro, terzo]: i primi due vanno anche agli effetti comuni
const TINTE := {
	"passatuono": [Color(0.30, 0.62, 1.0), Color(0.86, 0.95, 1.0), Color(0.62, 0.40, 1.0)],
	"chiodo": [Color(0.26, 0.58, 1.0), Color(0.86, 0.95, 1.0), Color(0.62, 0.40, 1.0)],
	"frana": [Color(0.85, 0.62, 0.25), Color(0.55, 0.50, 0.45), Color(1.0, 0.45, 0.15)],
	"monte": [Color(0.85, 0.62, 0.25), Color(0.55, 0.50, 0.45), Color(1.0, 0.45, 0.15)],
	"mezzanotte": [Color(0.24, 0.10, 0.62), Color(0.66, 0.40, 1.0), Color(1.0, 0.12, 0.30)],
	"serpi": [Color(0.35, 0.85, 0.15), Color(0.85, 1.0, 0.40), Color(0.12, 0.22, 0.08)],
	"airone": [Color(0.52, 0.74, 1.0), Color(0.95, 0.98, 1.0), Color(1.0, 0.76, 0.25)],
	"autunno": [Color(1.0, 0.30, 0.06), Color(1.0, 0.66, 0.16), Color(0.70, 0.07, 0.03)],
	"gru": [Color(1.0, 0.97, 0.92), Color(1.0, 0.86, 0.45), Color(0.86, 0.07, 0.09)],
	"centounesimo": [Color(1.0, 0.36, 0.04), Color(1.0, 0.72, 0.22), Color(1.0, 0.20, 0.03)],
	"fornace": [Color(1.0, 0.40, 0.06), Color(1.0, 0.80, 0.32), Color(0.80, 0.50, 0.20)],
	"fiore": [Color(1.0, 0.45, 0.72), Color(1.0, 0.93, 0.96), Color(0.25, 0.90, 0.70)],
	"sasso": [Color(0.30, 0.68, 1.0), Color(1.0, 0.95, 0.76), Color(0.55, 0.90, 1.0)],
	"luna": [Color(0.62, 0.74, 1.0), Color(1.0, 0.97, 0.86), Color(0.36, 0.36, 0.92)],
	"ultima": [Color(1.0, 0.74, 0.26), Color(1.0, 0.98, 0.84), Color(0.46, 0.34, 1.0)],
	"ciliegio": [Color(1.0, 0.56, 0.74), Color(1.0, 0.92, 0.95), Color(0.30, 0.95, 0.60)],
	"specchio": [Color(0.30, 0.92, 0.66), Color(0.92, 1.0, 0.96), Color(1.0, 0.88, 0.40)],
}
const SU := Vector3.UP

static var _forme := {}
static var _accese := {}          # "id/anima" (o id di chi ce l'ha addosso) → Resta


# ====================================================================== quello che chiama il gioco
## Un messaggio `anima`: m.s chi porta l'arma, m.a quale, m.f che cosa succede (vuoto se è una cosa sola).
static func succede(fx: Effetti, m: Dictionary) -> void:
	var s := _ent(fx, m.get("s"))
	var a := String(m.get("a", ""))
	if s == null:
		return
	if a == "":
		spegni(s.id)
		return
	var P: Array = TINTE.get(a, TINTE.chiodo)
	var d := _ent(fx, m.get("d"))
	var ms := float(m.get("ms", 0)) / 1000.0
	var f := String(m.get("f", ""))
	match a:
		"passatuono": _passatuono(fx, m, P, ms)
		"chiodo":
			if f == "pianta":
				_dopo_il_gesto(fx, s, 0.62, func() -> void: _accendi(fx, "%d/chiodo" % s.id, Chiodo.new(), P, ms, _punto(m)))
			else:
				_saetta(fx, s, m, P, ms)
		"frana": _frana(fx, m, P, ms)
		"monte":
			if f == "sorge":
				var g := Sassi.new()
				g.chi = s
				g.quanti = int(m.get("n", 6))
				_accendi(fx, "%d/monte" % s.id, g, P, ms, s.global_position)
			elif d != null and _accesa("%d/monte" % s.id) != null:
				(_accesa("%d/monte" % s.id) as Sassi).parte(d, float(m.get("dopo", 0)) / 1000.0, ms)
		"mezzanotte":
			if f == "resta":
				var o := OmbraViva.new()
				o.chi = s
				o.contro = d
				o.da = _punto(m)
				_accendi(fx, "%d/mezzanotte" % s.id, o, P, ms, _punto(m))
			elif d != null:
				_colpo_ombra(fx, s, d, String(m.get("sk", "")), P, ms)
		"serpi": _serpi(fx, m, P)
		"airone": _airone(fx, s, d, m, P, ms)
		"autunno":
			if f == "restano":
				var q := Frecce.new()
				q.raggio = float(m.get("r", 3))
				q.quante = int(m.get("n", 12))
				_accendi(fx, "%d/autunno" % s.id, q, P, ms, _punto(m))
			else:
				var q := _accesa("%d/autunno" % s.id) as Frecce
				if q == null:          # arrivati adesso: le frecce che si alzano si vedono lo stesso
					q = Frecce.new()
					q.raggio = float(m.get("r", 3))
					q.quante = int(m.get("n", 12))
					q.subito = true
					_accendi(fx, "%d/autunno" % s.id, q, P, 3.0, _punto(m))
				if d != null:
					q.chiama(d, ms)
		"gru": _gru(fx, s, m, P)
		"centounesimo": _centounesimo(fx, s, m, P, ms)
		"fornace":
			if f == "accende":
				var b := Braciere.new()
				b.chi = s
				_accendi(fx, "%d/fornace" % s.id, b, P, ms + 0.4, s.global_position)
			elif _accesa("%d/fornace" % s.id) != null:
				var b := _accesa("%d/fornace" % s.id) as Braciere
				if f == "caldo":
					b.scalda(int(m.get("n", 0)))
				else:
					b.scoppia(int(m.get("n", 0)), float(m.get("r", 7)), ms)
		"fiore":
			_dopo_il_gesto(fx, s, 0.35, func() -> void:
				var l := Fiore.new()
				l.raggio = float(m.get("r", 4.5))
				_accendi(fx, "%d/fiore%d" % [s.id, randi()], l, P, ms, _punto(m)))
		"sasso": _sasso(fx, d, m, P)
		"luna":
			var k := "%d/luna" % s.id
			var l := _accesa(k) as Luna
			match f:
				"sorge":
					if l != null:
						l.cresce(int(m.get("fase", 1)), ms, d)
					elif d != null:
						_dopo_il_gesto(fx, s, 0.30, func() -> void:
							var nuova := Luna.new()
							nuova.sotto = d
							nuova.fasi = int(m.get("fase", 1))
							_accendi(fx, k, nuova, P, ms, d.global_position))
				"va":
					if l != null and d != null:
						l.sotto = d
				"luce":
					if l != null:
						l.cade(float(m.get("r", 4.5)))
		"ultima": _ultima(fx, s, d, m, P, ms)
		"ciliegio":
			if f == "fiorisce":
				if d != null:
					var c := Ciliegio.new()
					c.chi = d
					_accendi(fx, "%d/ciliegio" % d.id, c, P, ms, d.global_position)
			else:
				_petalo(fx, _ent(fx, m.get("da")), d, P)
		"specchio":
			if f == "chiude":
				if d != null:
					var c := Specchi.new()
					c.chi = d
					_accendi(fx, "%d/specchio" % d.id, c, P, 16.0, d.global_position)
			else:
				var c := _accesa("%d/specchio" % int(m.get("d", 0))) as Specchi
				if c != null:
					c.scoppia(float(m.get("r", 6)), ms)


## L'anima dell'arma impugnata, se parla a chi la porta ({} se non ce n'è una, o se tace). `g`: Gioco.
static func impugnata(g) -> Dictionary:
	if g == null or not is_instance_valid(g):
		return {}
	var s = (g.inv.get("eq", {}) as Dictionary).get("weapon")
	var a := di(s)
	return a if ascolta(a, g.classe, g.io.get("via")) else {}


## L'anima di un oggetto ({} se non ne ha).
static func di(s) -> Dictionary:
	if not (s is Dictionary) or String(s.get("an", "")) == "" or s.get("an") == null:
		return {}
	return (Dati.gioco.get("ANIME", {}) as Dictionary).get(String(s.an), {})


static func ascolta(a: Dictionary, classe: String, via) -> bool:
	return not a.is_empty() and String(a.cls) == classe and (not a.has("via") or String(a.via) == str(via))


## A chi parla, se non parla a chi la guarda («Parla solo a chi segue la Via del Fulmine»), sennò "".
static func a_chi(a: Dictionary, g) -> String:
	if a.is_empty() or g == null or not is_instance_valid(g) or ascolta(a, g.classe, g.io.get("via")):
		return ""
	return "Tace: parla solo a chi segue la %s" % Dati.VIE[a.via].name if a.has("via") else "Tace: parla solo a chi è %s" % Dati.CLASSES[a.cls].name


## Quanto è calda la Fornace Chiusa di chi gioca, 0-10 (-1: spenta). Il suo tasto lo mostra, e finché arde si può ripremere.
static func calore(id: int) -> int:
	var b := _accesa("%d/fornace" % id) as Braciere
	return b.gradi if b != null else -1


## Che cosa c'è di acceso adesso (per il registro delle prove).
static func accese() -> Array:
	return _accese.keys().filter(func(k: String) -> bool: return _accesa(k) != null)


## Tutto quello che l'arma di `id` ha acceso si spegne (è caduto, ha cambiato arma, è andato lontano).
static func spegni(id: int) -> void:
	for k: String in _accese.keys():
		if k.get_slice("/", 0) == str(id):
			var r: Variant = _accese[k]
			_accese.erase(k)
			if is_instance_valid(r):
				(r as Resta).smetti()


# ====================================================================== attrezzi
static func forma(nome: String) -> Mesh:
	if _forme.is_empty():
		var tutte := (load("res://modelli/anime.glb") as PackedScene).instantiate()
		for q in tutte.find_children("*", "MeshInstance3D", true, false):
			_forme[String(q.name)] = (q as MeshInstance3D).mesh
		tutte.free()
	return _forme[nome]


static func _ent(fx: Effetti, id) -> Entita:
	var g := fx.get_parent()
	if id == null or g == null or not ("ents" in g):
		return null
	var io := g.get("me") as Entita          # chi gioca non sta fra le altre figure (Gioco.ents)
	var e := io if io != null and io.id == int(id) else (g.get("ents") as Dictionary).get(int(id)) as Entita
	return e if Tecniche._vivo(e) else null


static func _vivo(e) -> bool:
	return Tecniche._vivo(e) and not (e as Entita).morto


static func _punto(m: Dictionary) -> Vector3:
	return Dati.suolo(float(m.get("x", 0)), float(m.get("z", 0)))


static func _accesa(chiave: String) -> Resta:
	var r: Variant = _accese.get(chiave)
	return r as Resta if is_instance_valid(r) and not (r as Resta).finisce else null


static func _accendi(fx: Effetti, chiave: String, r: Resta, P: Array, durata: float, dove: Vector3) -> void:
	var era := _accesa(chiave)
	if era != null:
		era.smetti()
	r.fx = fx
	r.P = P
	r.durata = durata
	r.position = dove
	fx.add_child(r)
	_accese[chiave] = r


## Quando il gesto di chi colpisce è arrivato a segno, e `poi` dopo.
static func _dopo_il_gesto(fx: Effetti, s: Entita, poi: float, f: Callable) -> void:
	var gesto := clampf(s.colpo_fra - (Gesti.ora() - s.colpo_quando) / 1000.0, 0.0, 0.6) if Gesti.ora() - s.colpo_quando < 600 else 0.0
	fx._dopo(gesto + poi, f)


static func _pezzo(mesh: Mesh, mat: Material, genitore: Node, misura := 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.scale = Vector3.ONE * misura
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 4.0
	genitore.add_child(mi)
	return mi


static func _mat(shader: String, valori := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shader/%s.gdshader" % shader)
	for k: String in valori:
		m.set_shader_parameter(k, valori[k])
	return m


static var _tinta := {}
## Il materiale delle cose piccole e vere, col loro colore nei vertici: `rotola` per quelle che cadono a particelle.
static func _pieno(luce := 0.5, rotola := false, metallo := 0.0, tinta := Color.WHITE) -> ShaderMaterial:
	var k := "%.2f/%s/%.1f/%s" % [luce, rotola, metallo, tinta.to_html()]
	if not _tinta.has(k):
		_tinta[k] = _mat("fx_pieno", {"luce": luce, "rotola": 1.0 if rotola else 0.0, "metallo": metallo, "tinta": tinta})
	return _tinta[k]


## Cose vere che cadono o salgono piano (foglie, piume, petali): particelle fatte con una forma scolpita.
static func _cadono(genitore: Node, mesh: Mesh, mat: Material, quante: int, vita: float, misura: float, raggio: float, giu: float, colpo := 0.0) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.mesh = mesh
	p.material_override = mat
	p.amount = quante
	p.lifetime = vita
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = raggio
	p.direction = SU
	p.spread = 120.0
	p.initial_velocity_min = 0.3 + colpo * 0.5
	p.initial_velocity_max = 0.9 + colpo
	p.gravity = Vector3(0, -giu, 0)
	p.damping_min = 0.4 + colpo * 0.8
	p.damping_max = 0.9 + colpo * 1.4
	p.angle_min = 0.0
	p.angle_max = 360.0
	p.angular_velocity_min = -160.0
	p.angular_velocity_max = 160.0
	p.scale_amount_min = misura * 0.7
	p.scale_amount_max = misura * 1.2
	var c := Curve.new()
	c.add_point(Vector2(0, 0.2))
	c.add_point(Vector2(0.12, 1.0))
	c.add_point(Vector2(0.75, 1.0))
	c.add_point(Vector2(1, 0.0))
	p.scale_amount_curve = c
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	genitore.add_child(p)
	return p


static func _sbuffo(fx: Effetti, dove: Vector3, mesh: Mesh, mat: Material, quante: int, misura: float, colpo := 3.0, giu := 2.0, vita := 1.1) -> void:
	var p := _cadono(fx, mesh, mat, quante, vita, misura, 0.25, giu, colpo)
	p.global_position = dove
	p.one_shot = true
	p.explosiveness = 0.95
	fx._dopo(vita + 0.3, p.queue_free)


## Una curva dolce da `a` a `b` che passa di lato e in alto: `u` da 0 a 1.
static func _arco(a: Vector3, b: Vector3, via: Vector3, u: float) -> Vector3:
	return a.lerp(b, u) + via * 4.0 * u * (1.0 - u)


## Una cosa che vola lungo `strada` (u 0-1 → punto del mondo) guardando dove va (il davanti è +z), e inclinandosi nelle curve. Alla fine chiama `fine`.
class Volo:
	extends Node3D
	var strada: Callable
	var durata := 1.0
	var fine := Callable()
	var t := 0.0
	var inclina := 1.0
	var _verso := Vector3.ZERO
	var _rollio := 0.0

	func _ready() -> void:
		_process(0.0)

	func _process(dt: float) -> void:
		t += dt
		var u := clampf(t / durata, 0.0, 1.0)
		global_position = strada.call(u)
		var av: Vector3 = (strada.call(minf(1.0, u + 0.012)) as Vector3) - (strada.call(maxf(0.0, u - 0.012)) as Vector3)
		if av.length() > 0.0005:
			av = av.normalized()
			if _verso != Vector3.ZERO and dt > 0.0:
				var gira := Vector2(_verso.x, _verso.z).angle_to(Vector2(av.x, av.z)) / dt
				_rollio = lerpf(_rollio, clampf(gira * 0.22 * inclina, -1.1, 1.1), 1.0 - exp(-dt * 9.0))
			_verso = av
			var x := SU.cross(av)
			x = x.normalized() if x.length() > 0.02 else Vector3.RIGHT
			global_basis = Basis(x, av.cross(x), av) * Basis(Vector3.BACK, _rollio)
		if u >= 1.0:
			set_process(false)
			if fine.is_valid():
				fine.call()
			else:
				queue_free()


## Quello che un'anima lascia acceso per qualche secondo.
class Resta:
	extends Node3D
	var fx: Effetti
	var P: Array
	var durata := 5.0
	var t := 0.0
	var finisce := false

	func _process(dt: float) -> void:
		t += dt
		if not finisce and t >= durata:
			smetti()
		_vivi(dt)

	func _vivi(_dt: float) -> void:
		pass

	func smetti() -> void:
		if not finisce:
			finisce = true
			_chiudi()

	func _chiudi() -> void:
		queue_free()

	## Segue chi ce l'ha addosso; false se non c'è più.
	func _segui(chi: Entita, dt: float, svelto := 16.0) -> bool:
		if not Anime._vivo(chi):
			if not finisce:
				smetti()
			return false
		global_position = chi.global_position if global_position.distance_to(chi.global_position) > 8.0 else global_position.lerp(chi.global_position, 1.0 - exp(-dt * svelto))
		return true

	func _svanisci(m: ShaderMaterial, in_quanto: float) -> void:
		var tw := create_tween()
		tw.tween_method(func(v: float) -> void: m.set_shader_parameter("fase", v), 0.0, 1.0, in_quanto)
		tw.tween_callback(queue_free)


# ====================================================================== spade
## Passatuono: l'aria resta strappata lungo la corsa, il tuono la rifà a grandi passi e arriva addosso a ognuno.
static func _passatuono(fx: Effetti, m: Dictionary, P: Array, ms: float) -> void:
	var a := _punto(m)
	var b := Dati.suolo(float(m.x2), float(m.z2))
	var lunga := a.distance_to(b)
	for h: float in [0.5, 1.25, 2.0]:
		Scoppi.arco(fx, a + Vector3(0, h, 0), b + Vector3(0, h * 0.9, 0), P[0] if h != 1.25 else P[1], 1.5 if h == 1.25 else 0.8, ms + 0.05, 2)
	var passi := maxi(3, int(lunga / 2.2))
	for i in range(passi):
		var u := float(i) / (passi - 1)
		var q := a.lerp(b, u)
		q.y = Dati.altezza(q.x, q.z)
		fx._dopo(ms * (0.25 + 0.75 * u), func() -> void:
			fx.scintille(q + Vector3(0, 0.15, 0), P[1], 7, 5.5, 0.3, -9.0, 0.13)
			Scoppi.arco(fx, q, q + Vector3(randf_range(-0.5, 0.5), 2.2, randf_range(-0.5, 0.5)), P[1], 0.9, 0.2, 1))
	var quanti := 0
	for id in m.get("su", []):
		var i := quanti
		quanti += 1
		fx._dopo(ms + 0.055 * i, func() -> void:
			var e := _ent(fx, id)
			if e == null:
				return
			var p := e.global_position
			TecnicheDestriero._saetta_cielo(fx, p, P[0].lerp(P[1], 0.3), 19.0, 3.0, 0.34, 14)
			Scoppi.arco(fx, p + Vector3(randf_range(-1.5, 1.5), 11.0, randf_range(-1.5, 1.5)), p + Vector3(0, 0.3, 0), P[1], 2.2, 0.3, 2)
			fx.schegge(p + Vector3(0, 0.3, 0), 6, 6.0)
			fx.bagliore(e.petto(), P[0], 1.9, 0.18)
			if i == 0:
				fx.lampo(p + Vector3(0, 2.5, 0), P[0], 7.0, 14.0, 0.35)
			fx.scuoti(0.42)
			Suoni.qui("tuono_colpo", p, 1.0 - i, 0.82 + 0.07 * i, 2))


## Chiodo del Cielo: la spada resta dov'è caduta, e canta.
class Chiodo:
	extends Resta
	const LUNGA := 4.8
	var m: ShaderMaterial
	var spada: Node3D
	var carica := 1.0
	var _ogni := 0.3
	var _pende := Vector3(0.10, 0.0, -0.07)

	func _ready() -> void:
		m = Tecniche.mat(P[0], P[1], 0.66, 1.6, 1.8, 0.96)
		spada = Tecniche.spadone(m, 4, LUNGA, true)
		spada.position.y = -LUNGA * 0.09
		spada.rotation = _pende
		add_child(spada)
		var tw := create_tween()
		tw.tween_method(func(v: float) -> void: m.set_shader_parameter("fase", v), 0.0, 0.5, 0.35)
		var l := TecnicheDestriero._lume(self, 5.2, Color(P[0].r, P[0].g, P[0].b, 0.16))
		l.position.y = LUNGA * 0.5
		fx.schegge(global_position + Vector3(0, 0.2, 0), 8, 5.0)

	func elsa() -> Vector3:
		return spada.global_transform * Vector3(0, LUNGA * 0.98, 0)

	func scarica() -> void:
		carica = 1.0

	func _vivi(dt: float) -> void:
		carica = maxf(0.0, carica - dt * 3.0)
		m.set_shader_parameter("forza", 1.15 + 0.5 * clampf(1.0 - t / durata, 0.0, 1.0) + 1.9 * carica)
		spada.rotation = _pende + Vector3(randf_range(-1, 1), 0.0, randf_range(-1, 1)) * 0.035 * carica
		_ogni -= dt
		if _ogni <= 0.0 and not finisce:
			_ogni = randf_range(0.16, 0.42)
			var h := randf_range(0.2, LUNGA * 0.62)
			var a := spada.global_transform * Vector3(randf_range(-0.12, 0.12), h, 0.05)
			if randf() < 0.65:
				Scoppi.arco(fx, a, spada.global_transform * Vector3(randf_range(-0.35, 0.35), h + randf_range(0.7, 1.5), randf_range(-0.2, 0.2)), P[1], 0.6, 0.2, 1)
			else:
				var g := randf() * TAU
				Scoppi.arco(fx, a, Dati.suolo(global_position.x + cos(g) * 1.7, global_position.z + sin(g) * 1.7), P[0], 0.6, 0.22, 1)

	func _chiudi() -> void:
		fx.scintille(global_position + Vector3(0, LUNGA * 0.5, 0), P[1], 22, 6.0, 0.5, -8.0, 0.14)
		_svanisci(m, 0.5)


static func _saetta(fx: Effetti, s: Entita, m: Dictionary, P: Array, ms: float) -> void:
	var c := _accesa("%d/chiodo" % s.id) as Chiodo
	var su: Array = m.get("su", [])
	var da := _punto(m) + Vector3(0, 4.3, 0)
	fx._dopo(ms - 0.05, func() -> void:
		if is_instance_valid(c):
			c.scarica()
			da = c.elsa()
		fx.bagliore(da, P[1], 2.6, 0.18)
		Suoni.qui("tuono_colpo", da, -5.0, randf_range(1.35, 1.6), 1))
	for i in range(su.size()):
		var id: Variant = su[i]
		fx._dopo(ms + 0.045 * i, func() -> void:
			var e := _ent(fx, id)
			if e == null:
				return
			Scoppi.arco(fx, da, e.petto(), P[1], 1.25, 0.26, 3)
			fx.scintille(e.petto(), P[1], 9, 6.0, 0.32, -9.0, 0.13)
			fx.bagliore(e.petto(), P[0], 1.7, 0.16))


## Frana Paziente: i sassi si alzano da soli e tremano; poi la corona di roccia.
static func _frana(fx: Effetti, m: Dictionary, P: Array, ms: float) -> void:
	var c := _punto(m)
	var r := float(m.get("r", 5.5))
	for i in range(12):
		var a := TAU * i / 12.0 + randf_range(-0.2, 0.2)
		var d := r * randf_range(0.35, 0.95)
		var q := Dati.suolo(c.x + cos(a) * d, c.z + sin(a) * d)
		var mi := _pezzo(RocceRotte.sasso(i), RocceRotte.materiale(P[2]), fx, randf_range(0.16, 0.34))
		mi.position = q - Vector3(0, 0.3, 0)
		mi.rotation = Vector3(randf(), randf(), randf()) * TAU
		var tw := mi.create_tween()
		tw.tween_interval(randf() * ms * 0.35)
		tw.tween_property(mi, "position", q + Vector3(0, randf_range(0.35, 0.95), 0), ms * 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(mi, "rotation", mi.rotation + Vector3(0.7, 1.1, 0.4), ms * 0.6)
		fx._dopo(ms, func() -> void:
			if not is_instance_valid(mi):
				return
			tw.kill()
			var via := (mi.position - c) * 0.55 + Vector3(0, randf_range(1.8, 3.4), 0)
			var t2 := mi.create_tween()
			t2.tween_property(mi, "position", mi.position + via, 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			t2.tween_property(mi, "position", mi.position + via * Vector3(1.7, -0.2, 1.7), 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			t2.tween_property(mi, "scale", Vector3.ONE * 0.02, 0.12)
			t2.tween_callback(mi.queue_free))
	fx._dopo(ms * 0.3, Suoni.qui.bind("terra", c, -5.0, 0.7, 1))
	fx._dopo(ms * 0.35, fx.scuoti.bind(0.25))
	fx._dopo(ms, func() -> void:
		fx.lastre(c, r * 0.42, 7, 2.2, 1.0, P[2])
		fx.lastre(c, r * 0.86, 13, 3.1, 1.25, P[2])
		fx.polvere(c, r, 40)
		fx.schegge(c + Vector3(0, 0.6, 0), 20, 9.0)
		fx.bagliore(c + Vector3(0, 0.8, 0), P[2], 5.0, 0.24)
		fx.lampo(c + Vector3(0, 1.4, 0), P[2], 5.0, 11.0, 0.4)
		fx.scuoti(0.95)
		Suoni.qui("roccia", c, 3.0, 0.72, 2)
		Suoni.qui("terra", c, 2.0, 0.85, 2))


## Monte che Cammina: i macigni che girano attorno, grandi e bassi (davanti all'obiettivo passano sotto la schiena di chi gioca), e uno alla volta partono.
class Sassi:
	extends Resta
	var chi: Entita
	var quanti := 6
	var _giri: Array = []          # [nodo, angolo, altezza, asse, velocità]
	var _sale := 0.0

	func _ready() -> void:
		for i in range(quanti):
			var mi := Anime._pezzo(RocceRotte.sasso(i), RocceRotte.materiale(P[2]), self)
			var k := randf_range(0.92, 1.22) * (1.12 if i % 2 == 0 else 0.86)          # uno grande, uno piccolo: un anello di sassi uguali sembra una giostra
			mi.scale = Vector3(k * randf_range(0.9, 1.2), k * 0.88, k)
			mi.rotation = Vector3(randf(), randf(), randf()) * TAU
			_giri.append([mi, TAU * i / quanti, randf_range(0.50, 1.05), Vector3(randf_range(-1, 1), 1.0, randf_range(-1, 1)).normalized(), randf_range(0.35, 0.85)])
		fx.polvere(chi.global_position, 2.0, 18)
		fx.schegge(chi.global_position + Vector3(0, 0.3, 0), 10, 4.0)

	func _vivi(dt: float) -> void:
		if not _segui(chi, dt, 13.0):
			return
		_sale = minf(1.0, _sale + dt * 2.0)
		var e := smoothstep(0.0, 1.0, _sale)
		var largo := 2.35 * (1.35 if chi.sella > 0 else 1.0)
		for q: Array in _giri:
			q[1] += dt * 1.25
			var mi: MeshInstance3D = q[0]
			var p := Vector3(cos(q[1]) * largo, 0.0, sin(q[1]) * largo)
			var terra := Dati.altezza(global_position.x + p.x, global_position.z + p.z) - global_position.y
			mi.position = p + Vector3(0, terra * 0.7 + lerpf(-0.6, float(q[2]) + 0.10 * sin(t * 2.1 + float(q[1]) * 3.0), e), 0)
			mi.rotate(q[3], dt * float(q[4]))

	func parte(d: Entita, dopo: float, ms: float) -> void:
		if _giri.is_empty() or not is_instance_valid(d):
			return
		var verso := atan2(d.global_position.z - global_position.z, d.global_position.x - global_position.x)
		var quale := 0
		var meno := 9.0
		for i in range(_giri.size()):
			var scarto := absf(angle_difference(float(_giri[i][1]), verso))
			if scarto < meno:
				meno = scarto
				quale = i
		var mi: MeshInstance3D = _giri[quale][0]
		_giri.remove_at(quale)
		var era := mi.global_transform
		remove_child(mi)
		fx.add_child(mi)
		mi.global_transform = era
		var da := era.origin
		var meta := d.petto()
		var base := era.basis
		var c1: Color = P[2]
		var tw := mi.create_tween()
		tw.tween_interval(maxf(0.01, dopo))
		tw.tween_method(func(u: float) -> void:
			if is_instance_valid(d) and d.is_inside_tree():
				meta = d.petto()
			mi.global_position = da.lerp(meta, u * u) + Vector3(0, 1.1 * sin(PI * u), 0)
			mi.global_basis = base.rotated(Vector3(0.6, 0.3, 0.7).normalized(), u * 7.0).scaled(Vector3.ONE * (1.0 + 0.18 * u)), 0.0, 1.0, maxf(0.1, ms - dopo))
		tw.tween_callback(func() -> void:
			fx.schegge(mi.global_position, 16, 8.0)
			fx.polvere(mi.global_position - Vector3(0, 0.6, 0), 1.2, 14)
			fx.scintille(mi.global_position, c1, 8, 5.0, 0.35, -10.0, 0.13)
			fx.bagliore(mi.global_position, c1, 1.6, 0.16)
			fx.scuoti(0.3)
			Suoni.qui("roccia", mi.global_position, -2.0, randf_range(0.95, 1.2), 1)
			mi.queue_free())
		if _giri.is_empty():
			smetti()

	func _chiudi() -> void:
		for q: Array in _giri:
			var mi: MeshInstance3D = q[0]
			var tw := mi.create_tween()
			tw.tween_property(mi, "position:y", -0.7, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_giri.clear()
		var fine := create_tween()
		fine.tween_interval(0.5)
		fine.tween_callback(queue_free)


# ====================================================================== pugnali e archi
## Doppia Mezzanotte: la propria ombra, viva, dall'altra parte del nemico. Fa quello che si fa, un attimo dopo: le pose sono quelle vere, tenute da parte.
class OmbraViva:
	extends Resta
	const RITARDO := 0.17
	var chi: Entita
	var contro: Entita
	var da := Vector3.ZERO
	var _m := ShaderMaterial.new()
	var _fondo := ShaderMaterial.new()
	var _ossa: Skeleton3D
	var _vero: Skeleton3D
	var _armi: Array = []          # [arma vera, copia]
	var _film: Array = []          # [quando, pose, posti delle armi]
	var _arrivata := 0.0

	func _ready() -> void:
		_fondo.shader = Copia.SH_FONDO
		_fondo.render_priority = -1
		_fondo.next_pass = _m
		_m.shader = Copia.SH
		_m.set_shader_parameter("colore", P[0])
		_m.set_shader_parameter("orlo", P[1])
		_m.set_shader_parameter("scura", 0.75)
		_m.set_shader_parameter("forza", 1.25)
		if chi.corpo == null or chi.corpo.scheletro == null:
			queue_free()
			return
		_vero = chi.corpo.scheletro
		_ossa = Skeleton3D.new()
		for i in range(_vero.get_bone_count()):
			_ossa.add_bone(_vero.get_bone_name(i))
		for i in range(_vero.get_bone_count()):
			_ossa.set_bone_parent(i, _vero.get_bone_parent(i))
			_ossa.set_bone_rest(i, _vero.get_bone_rest(i))
		add_child(_ossa)
		for x in _vero.get_children():
			var mi := x as MeshInstance3D
			if mi == null or mi.mesh == null or mi.skin == null or mi.top_level or not mi.is_visible_in_tree() or String(mi.name) in Copia.SALTA:
				continue
			var g := _parte(mi.mesh, _ossa)
			g.skin = mi.skin
			g.transform = mi.transform
			g.skeleton = NodePath("..")
		for arma in chi.corpo.armi:
			if arma is Node3D and is_instance_valid(arma) and (arma as Node3D).is_visible_in_tree():
				var fusa := Copia._fondi(arma)
				if fusa != null:
					_armi.append([arma, _parte(fusa, self)])
		_vero.skeleton_updated.connect(_ricorda)
		_fase(1.0)
		var tw := create_tween()
		tw.tween_method(_fase, 0.85, 0.0, 0.35)
		fx.fumo(da + Vector3(0, 0.8, 0), P[0].darkened(0.35), 10, 0.7, 0.8, 1.2, 0.4)

	func _parte(mesh: Mesh, genitore: Node3D) -> MeshInstance3D:
		var g := MeshInstance3D.new()
		g.mesh = mesh
		g.material_override = _fondo
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.lod_bias = 0.7
		genitore.add_child(g)
		return g

	func _fase(v: float) -> void:
		_m.set_shader_parameter("fase", v)
		_fondo.set_shader_parameter("fase", v)

	func _ricorda() -> void:
		if not is_instance_valid(chi) or not chi.is_inside_tree() or not is_instance_valid(_vero):
			return
		var pose: Array[Transform3D] = []
		for i in range(_vero.get_bone_count()):
			pose.append(_vero.get_bone_pose(i))
		var sua := Transform3D(Basis(SU, chi.rotation.y), chi.global_position).affine_inverse()
		var posti: Array[Transform3D] = [sua * _vero.global_transform]
		for a: Array in _armi:
			posti.append(sua * (a[0] as Node3D).global_transform if is_instance_valid(a[0]) else Transform3D())
		_film.append([t, pose, posti])

	func _vivi(dt: float) -> void:
		if not Anime._vivo(chi):
			if not finisce:
				smetti()
			return
		# dall'altra parte del nemico; se è caduto, di fianco a chi ha l'arma
		var qui := chi.global_position
		var posto := qui + Basis(SU, chi.rotation.y) * Vector3(1.7, 0, -0.5)
		var guarda := chi.rotation.y
		if Anime._vivo(contro):
			var c := contro.global_position
			var d := c - qui
			d.y = 0.0
			if d.length() > 0.2 and d.length() < 26.0:
				posto = c + d.normalized() * clampf(d.length(), contro.raggio + 0.9, 7.0)
				guarda = atan2(c.x - posto.x, c.z - posto.z)
		posto = Dati.suolo(posto.x, posto.z)
		_arrivata = minf(1.0, _arrivata + dt * 1.6)
		global_position = da.lerp(posto, smoothstep(0.0, 1.0, _arrivata)) if _arrivata < 1.0 else global_position.lerp(posto, 1.0 - exp(-dt * 12.0))
		rotation.y = lerp_angle(rotation.y, guarda, 1.0 - exp(-dt * 14.0))
		while _film.size() > 1 and float(_film[1][0]) <= t - RITARDO:
			_film.pop_front()
		if _film.is_empty() or _ossa == null:
			return
		var pose: Array = _film[0][1]
		var posti: Array = _film[0][2]
		_ossa.transform = posti[0]
		for i in range(pose.size()):
			_ossa.set_bone_pose(i, pose[i])
		for i in range(_armi.size()):
			(_armi[i][1] as Node3D).transform = posti[i + 1]

	func mano() -> Vector3:
		return (_armi[0][1] as Node3D).global_position if not _armi.is_empty() else global_position + Vector3(0, 1.3, 0)

	func _chiudi() -> void:
		var tw := create_tween()
		tw.tween_method(_fase, 0.0, 1.0, 0.5)
		tw.tween_callback(queue_free)


static func _colpo_ombra(fx: Effetti, s: Entita, d: Entita, sk: String, P: Array, ms: float) -> void:
	var o := _accesa("%d/mezzanotte" % s.id) as OmbraViva
	if o == null:
		return
	if SuoniLotta.arma_di(s) == "bow":
		var volo := clampf(o.global_position.distance_to(d.global_position) / 46.0, 0.05, 0.3)
		fx._dopo(maxf(0.01, ms - volo), func() -> void:
			if is_instance_valid(o) and Tecniche._vivo(d):
				fx.dardo(o.mano(), d, P[1], 46.0, "freccia", fx.taglio_ombra.bind(d.petto(), randf() * TAU, P[1], P[0], 0.9, 1.6, 0.25, 0.6)))
		return
	fx._dopo(maxf(0.01, ms - 0.03), func() -> void:
		if not is_instance_valid(o) or not Tecniche._vivo(d):
			return
		var verso := o.rotation.y
		var piano := sk == "ventaglio"
		fx.taglio_ombra(o.global_position + Vector3(0, 1.15, 0), verso, P[1], P[0], 2.7 if piano else 2.2, 3.4 if piano else 2.0, 0.34, 0.0 if piano else randf_range(-0.7, 0.7))
		fx.scintille(d.petto(), P[1], 9, 6.0, 0.3, -9.0, 0.12)
		fx.bagliore(d.petto(), P[1], 1.3, 0.14)
		Suoni.qui("ombra_lama", d.petto(), -5.0, randf_range(0.78, 0.9), 1))


## Madre delle Serpi: escono dal nemico, strisciano, si tendono e mordono.
static func _serpi(fx: Effetti, m: Dictionary, P: Array) -> void:
	var da := _punto(m)
	fx._dopo(0.22, func() -> void:
		fx.gocce(da + Vector3(0, 1.1, 0), P[0], 16)
		fx.nube(da, 1.1, 0.9, Color(0.10, 0.20, 0.06), P[0]))
	var i := 0
	for q: Array in m.get("su", []):
		var e := _ent(fx, q[0])
		if e == null:
			continue
		var n := Serpe.new()
		n.fx = fx
		n.su = e
		n.da = da + Vector3(randf_range(-0.2, 0.2), 0, randf_range(-0.2, 0.2))
		n.arriva = float(q[1]) / 1000.0
		n.parte = minf(0.20 + 0.09 * i, n.arriva * 0.5)
		n.quale = i
		n.P = P
		fx.add_child(n)
		i += 1


class Serpe:
	extends Node3D
	const BALZO := 0.20
	const LUNGA := 3.3
	var fx: Effetti
	var su: Entita
	var da := Vector3.ZERO
	var arriva := 1.0
	var parte := 0.2
	var quale := 0
	var P: Array
	var t := 0.0
	var m: ShaderMaterial
	var _meta := Vector3.ZERO
	var _alto := 1.0
	var _largo := 0.5
	var _verso := 0.0
	var _morso := false
	var _torna := false

	func _ready() -> void:
		m = Anime._mat("fx_serpe", {"lunga": LUNGA, "alza": 0.34, "percorso": 0.0, "grossa": 2.2})          # grosse come un braccio: da dove si gioca una vipera vera è un filo
		var mi := Anime._pezzo(Anime.forma("serpe"), m, self)
		mi.custom_aabb = AABB(Vector3(-3.6, -1, -3.6), Vector3(7.2, 3.4, 7.2))
		_guarda()
		_torna = da.distance_to(_meta) < 1.6
		_verso = randf() * TAU
		visible = false

	func _guarda() -> void:
		if Tecniche._vivo(su):
			_meta = su.global_position
			_alto = su.alta()
			_largo = su.raggio

	func _process(dt: float) -> void:
		t += dt
		if t < parte:
			return
		if not visible:
			visible = true
			Suoni.qui("serpe_avvisa", da, -6.0, randf_range(1.0, 1.2), 1)
		_guarda()
		var u := clampf((t - parte) / maxf(0.05, arriva - BALZO - parte), 0.0, 1.0)
		var p: Vector3
		var fatti: float
		if _torna:                                    # non c'è nessun altro: un giro largo e di nuovo addosso a lui
			var r := 1.05 + _largo
			var a := _verso + u * 4.4 * (1.0 if quale % 2 == 0 else -1.0)
			p = _meta + Vector3(cos(a), 0, sin(a)) * r * minf(1.0, u * 3.0 + 0.25)
			rotation.y = atan2(-sin(a) * signf(4.4 if quale % 2 == 0 else -4.4), cos(a) * (1.0 if quale % 2 == 0 else -1.0)) + (0.35 if quale % 2 == 0 else -0.35)
			m.set_shader_parameter("curva", (-1.0 if quale % 2 == 0 else 1.0) / r)
			fatti = u * 4.4 * r + 0.2
		else:
			var via := _meta - da
			via.y = 0.0
			var lunga := maxf(0.4, via.length() - _largo - 0.55)
			p = da + via.normalized() * lunga * u
			rotation.y = atan2(via.x, via.z)
			fatti = lunga * u + 0.15
		p.y = Dati.altezza(p.x, p.z)
		m.set_shader_parameter("percorso", fatti + maxf(0.0, t - parte) * 0.4)
		if t > arriva - BALZO:                        # si tende, e morde
			var k := clampf((t - arriva + BALZO) / BALZO, 0.0, 1.0)
			var bocca := _meta + Vector3(0, _alto * 0.56, 0) - Vector3(sin(rotation.y), 0, cos(rotation.y)) * _largo * 0.6
			if _torna:
				rotation.y = lerp_angle(rotation.y, atan2(_meta.x - p.x, _meta.z - p.z), k)
				m.set_shader_parameter("curva", 0.0)
			p = p.lerp(bocca, k * k)
			rotation.x = -0.75 * sin(PI * minf(1.0, k * 0.9))
			m.set_shader_parameter("tesa", smoothstep(0.0, 0.6, k))
			m.set_shader_parameter("percorso", 9.0)
			if k >= 1.0 and not _morso:
				_morso = true
				fx.gocce(p, P[0], 8)
				fx.scintille(p, P[1], 8, 5.0, 0.3, -9.0, 0.12)
				fx.bagliore(p, P[0], 1.5, 0.15)
				Suoni.qui("serpe_attacca", p, -2.0, randf_range(0.95, 1.15), 1)
				var tw := create_tween()
				tw.tween_interval(0.10)
				tw.tween_method(func(v: float) -> void: m.set_shader_parameter("fase", v), 0.0, 1.0, 0.45)
				tw.tween_callback(queue_free)
		global_position = p


## Airone di Ritorno: dalla freccia esce l'uccello; va in fondo, si volta in alto e torna basso in mezzo a loro.
static func _airone(fx: Effetti, s: Entita, d: Entita, m: Dictionary, P: Array, ms: float) -> void:
	var fin := Dati.suolo(float(m.x2), float(m.z2))
	var a := d.petto() if d != null else _punto(m) + Vector3(0, 1.3, 0)
	var via := fin - _punto(m)
	via.y = 0.0
	via = via.normalized()
	var lato := SU.cross(via)
	var esce := 0.30 + _punto(m).distance_to(a) * 0.014
	var vola := float(m.get("vola", 700)) / 1000.0
	var torna := ms - vola                   # il giro, e poi il ritorno: i colpi del server contano su questi due tempi
	var giro := vola + torna * 0.35
	var tutto := maxf(0.3, ms - esce)
	var cima := fin + Vector3(0, 2.7, 0)
	var n := Volo.new()
	n.durata = tutto
	n.strada = func(u: float) -> Vector3:
		var q := esce + u * tutto
		if q < vola:
			var k := clampf((q - esce) / maxf(0.05, vola - esce), 0.0, 1.0)
			return a.lerp(cima, k) - Vector3(0, 0.5 * sin(PI * k), 0)
		if q < giro:
			var k := (q - vola) / (giro - vola)
			return cima + via * 1.9 * sin(PI * k) + lato * (1.0 - cos(PI * k)) * 1.05 + Vector3(0, 0.55 * sin(PI * k) - 0.9 * k * k, 0)
		var k := clampf((q - giro) / maxf(0.05, ms - giro), 0.0, 1.0)
		var da := cima + lato * 2.1 - Vector3(0, 0.9, 0)
		var a_casa := s.petto() + Vector3(0, 0.3, 0) if Tecniche._vivo(s) else _punto(m) + Vector3(0, 1.4, 0)
		return da.lerp(a_casa, k) - Vector3(0, 0.55 * sin(PI * k), 0) - lato * 0.8 * sin(PI * minf(1.0, k * 1.3)) * (1.0 - k)
	var mat := _mat("fx_uccello", {"acceso": P[0], "battito": 13.0, "ampiezza": 0.62, "inizio": randf() * 6.0})
	var corpo := _pezzo(forma("airone"), mat, n, 0.2)
	var piume := _cadono(n, forma("piuma"), _pieno(0.55, true), 16, 1.2, 0.34, 0.5, 0.9)
	piume.emitting = false
	n.visible = false
	fx._dopo(esce, func() -> void:
		fx.add_child(n)
		n.visible = true
		piume.emitting = true
		_sbuffo(fx, a, forma("piuma"), _pieno(0.55, true), 12, 0.32, 3.4, 1.2)
		fx.bagliore(a, P[1], 2.4, 0.18)
		var cresce := corpo.create_tween()          # lontano è grande, sennò non si vede; quando torna in mano no, sennò copre la schiena
		cresce.tween_property(corpo, "scale", Vector3.ONE * 2.1, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		cresce.tween_interval(maxf(0.01, giro - esce - 0.26))
		cresce.tween_property(corpo, "scale", Vector3.ONE * 1.15, maxf(0.05, ms - giro)).set_trans(Tween.TRANS_SINE)
		for x: float in [-1.4, 1.4]:                    # l'aria che si apre alle punte delle ali
			var punta := Node3D.new()
			punta.position = Vector3(x, 0.12, -0.1)
			n.add_child(punta)
			TecnicheDestriero._nastro(fx, punta, P[1], P[0], 0.34, 0.05, tutto)
		Suoni.qui("ventaglio", a, -1.0, 0.72, 1))
	n.fine = func() -> void:
		_sbuffo(fx, n.global_position, forma("piuma"), _pieno(0.55, true), 14, 0.34, 2.6, 0.9)
		fx.bagliore(n.global_position, P[1], 2.0, 0.2)
		piume.emitting = false
		var tw := n.create_tween()
		tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("fase", v), 0.0, 1.0, 0.22)
		tw.tween_interval(1.2)
		tw.tween_callback(n.queue_free)


## Autunno Fermo: le frecce con le foglie d'acero, piantate; e quando sono chiamate si strappano da terra.
class Frecce:
	extends Resta
	var raggio := 3.0
	var quante := 12
	var subito := false
	var _aste: Array = []
	var _foglie: CPUParticles3D

	func _ready() -> void:
		var legno := Anime._pieno(0.95)          # accese: devono restare nell'occhio per dieci secondi, anche in una cripta
		for i in range(quante):
			var a := i * 2.39996 + 0.7
			var d := raggio * 0.86 * sqrt((i + 0.5) / quante)
			var q := Dati.suolo(global_position.x + cos(a) * d, global_position.z + sin(a) * d)
			var n := Node3D.new()
			add_child(n)
			var mi := Anime._pezzo(Anime.forma("freccia"), legno, n)
			mi.scale = Vector3(2.4, 1.6, 2.4) * (1.0 + 0.10 * (i % 3))          # grosse: a misura d'uomo l'asta è un filo, e si vedono solo le foglie
			mi.position.y = -0.24
			n.rotation = Vector3(sin(i * 7.1) * 0.30, i * 1.7, cos(i * 5.3) * 0.30)
			_aste.append(n)
			var fra := 0.0 if subito else 0.15 + 0.085 * i
			var giu := q
			n.global_position = giu + n.global_basis.y * 13.0
			n.visible = subito
			var tw := n.create_tween()
			tw.tween_interval(maxf(0.01, fra))
			tw.tween_callback(func() -> void: n.visible = true)
			tw.tween_property(n, "global_position", giu, 0.01 if subito else 0.15)
			tw.tween_callback(func() -> void:
				if not subito:
					fx.scintille(giu + Vector3(0, 0.15, 0), P[1], 4, 3.0, 0.3, -8.0, 0.1)
					if i % 3 == 0:
						Suoni.qui("punta", giu, -9.0, randf_range(0.9, 1.2), 0))
		_foglie = Anime._cadono(self, Anime.forma("foglia"), Anime._pieno(0.7, true), 22, 3.2, 0.32, raggio * 0.75, 0.55)
		_foglie.position.y = 2.6

	func chiama(d: Entita, ms: float) -> void:
		if finisce:
			return
		finisce = true
		_foglie.emitting = false
		Suoni.qui("ventaglio", global_position + Vector3(0, 1, 0), -1.0, 0.85, 1)
		var ultimo := ms
		for i in range(_aste.size()):
			var n: Node3D = _aste[i]
			var a := n.global_position + Vector3(0, 1.5 + 0.10 * (i % 4), 0)
			var volo := maxf(0.10, a.distance_to(d.petto()) / 42.0)
			var quando := ms + 0.065 * (i / 2)
			ultimo = quando
			var tw := n.create_tween()
			tw.tween_property(n, "global_position", a, maxf(0.05, minf(0.26, quando - volo - 0.02))).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			var base := n.global_basis.orthonormalized()
			tw.parallel().tween_method(func(u: float) -> void:          # a mezz'aria si girano tutte verso di lui (la punta è giù: -y)
				var v := (a - d.petto()).normalized() if Tecniche._vivo(d) else base.y
				n.global_basis = base.slerp(Tecniche.base(v, Vector3.UP), u), 0.0, 1.0, maxf(0.05, minf(0.26, quando - volo - 0.02)))
			tw.tween_interval(maxf(0.01, quando - volo - minf(0.26, maxf(0.05, quando - volo - 0.02))))
			tw.tween_method(func(u: float) -> void:
				var meta := d.petto() + Vector3(sin(i * 2.1), cos(i * 3.3), sin(i * 4.7)) * 0.22 if Tecniche._vivo(d) else a
				n.global_position = a.lerp(meta, u), 0.0, 1.0, volo)
			tw.tween_callback(func() -> void:
				fx.scintille(n.global_position, P[1], 5, 5.0, 0.3, -9.0, 0.12)
				Anime._sbuffo(fx, n.global_position, Anime.forma("foglia"), Anime._pieno(0.5, true), 5, 0.24, 3.6, 1.6, 1.2)
				if i % 2 == 0:
					fx.bagliore(n.global_position, P[0], 1.6, 0.13)
					fx.scuoti(0.16)
					Suoni.qui("freccia", n.global_position, -3.0, 0.9 + 0.05 * (i / 2), 1)
				n.queue_free())
		var fine := create_tween()
		fine.tween_interval(ultimo + 3.4)
		fine.tween_callback(queue_free)

	func _chiudi() -> void:
		_foglie.emitting = false
		for n: Node3D in _aste:
			if is_instance_valid(n):
				var tw := n.create_tween()
				tw.tween_interval(randf() * 0.4)
				tw.tween_property(n, "scale", Vector3.ONE * 0.01, 0.25)
		var fine := create_tween()
		fine.tween_interval(3.4)
		fine.tween_callback(queue_free)


# ====================================================================== pugni
## Due Gru Bianche: si alzano dal calcio, girano larghe e beccano.
static func _gru(fx: Effetti, s: Entita, m: Dictionary, P: Array) -> void:
	var qui := s.global_position
	var i := 0
	for q: Array in m.get("su", []):
		var e := _ent(fx, q[0])
		if e == null:
			continue
		var arriva := float(q[1]) / 1000.0
		var parte := minf(0.24 + 0.08 * i, arriva * 0.5)
		var lato := 1.0 if i % 2 == 0 else -1.0
		i += 1
		var da := qui + Vector3(0, 0.9, 0)
		var via := e.global_position - qui
		via.y = 0.0
		var fianco := SU.cross(via.normalized()) * lato if via.length() > 0.5 else Vector3(lato, 0, 0)
		var meta := e.petto()
		var n := Volo.new()
		n.durata = maxf(0.15, arriva - parte)
		n.inclina = 1.6
		n.strada = func(u: float) -> Vector3:
			if Tecniche._vivo(e):
				meta = e.petto() + Vector3(0, 0.15, 0)
			return _arco(da, meta, fianco * (1.3 + via.length() * 0.10) + Vector3(0, 1.5 + via.length() * 0.05, 0), u * (0.55 + 0.45 * u))
		var mat := _mat("fx_uccello", {"carta": 1.0, "colore": Color(1.0, 0.98, 0.94), "scuro": P[2], "acceso": P[1], "battito": 21.0, "ampiezza": 0.60, "spalla": 0.05, "inizio": randf() * 6.0})
		var corpo := _pezzo(forma("gru"), mat, n, 0.1)
		fx._dopo(parte, func() -> void:
			fx.add_child(n)
			corpo.create_tween().tween_property(corpo, "scale", Vector3.ONE * 0.95, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			TecnicheDestriero._nastro(fx, n, P[1], P[2], 0.26, 0.07, arriva - parte)
			Suoni.qui("ventaglio", da, -6.0, randf_range(1.35, 1.6), 0))
		n.fine = func() -> void:
			fx.petali(n.global_position, Color(1.0, 0.98, 0.94), 9, 0.25, 0.9, -1.0, Vector2(0.15, 0.15), false, P[2])
			fx.scintille(n.global_position, P[1], 6, 5.0, 0.28, -8.0, 0.11)
			fx.bagliore(n.global_position, P[1], 1.3, 0.14)
			Suoni.qui("su_legno", n.global_position, -4.0, 1.5, 0)
			var tw := n.create_tween()
			tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("fase", v), 0.0, 1.0, 0.16)
			tw.tween_callback(n.queue_free)


## Centounesimo: si forma alle spalle di chi ha appena finito di picchiare, grande come una porta. Quando arriva, spostati.
static func _centounesimo(fx: Effetti, s: Entita, m: Dictionary, P: Array, ms: float) -> void:
	var a := _punto(m)
	var b := Dati.suolo(float(m.x2), float(m.z2))
	var dir := b - a
	dir.y = 0.0
	dir = dir.normalized()
	var su := Vector3(0, 1.55, 0)
	var mat := Tecniche.mat(P[0], P[1], 0.80, 1.5, 2.2, 0.94)
	var n := Tecniche.pugno(mat, 2.5)
	var lato := SU.cross(dir).normalized() * -1.7
	var alzato := s.global_position + lato + dir * 0.4 + Vector3(0, 2.0, 0)
	fx._dopo(maxf(0.01, ms - 0.46), func() -> void:
		fx.add_child(n)
		# alzato accanto a chi picchia, col dorso verso chi gioca: si legge che è un pugno; poi si abbatte in avanti
		var su_dritto := Tecniche.base(SU - dir * 0.12, -dir)
		var in_avanti := Tecniche.base(dir, SU)
		n.global_transform = Transform3D(su_dritto, alzato - Vector3(0, 0.9, 0))
		n.scale = Vector3.ONE * 0.2
		var nasce := n.create_tween().set_parallel()
		nasce.tween_property(n, "scale", Vector3.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		nasce.tween_property(n, "global_position", alzato, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		var tw := n.create_tween()
		tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("fase", v), 0.0, 0.5, 0.32)
		tw.tween_method(func(u: float) -> void:
			var k := u * u
			n.global_transform = Transform3D(su_dritto.slerp(in_avanti, smoothstep(0.0, 0.85, u)), alzato.lerp(a + su, k) + Vector3(0, 0.7 * sin(PI * k), 0)), 0.0, 1.0, 0.14)
		tw.tween_property(n, "global_position", b + su, 0.20)
		tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("fase", v), 0.6, 1.0, 0.25)
		tw.tween_callback(n.queue_free)
		var fiamma := TecnicheDestriero._coda(fx, n, "", P[0], 46, 0.42, 0.75, 0.55, P[2])
		fiamma.position.y = -0.6
		var coda := MeshInstance3D.new()          # la vampa che gli esce dal polso: chi gioca lo guarda da dietro, e lì il pugno è cavo
		var cono := CylinderMesh.new()
		cono.top_radius = 0.92
		cono.bottom_radius = 0.05
		cono.height = 3.4
		cono.radial_segments = 28
		cono.rings = 6
		coda.mesh = cono
		coda.position.y = -2.0
		var mc := Tecniche.mat(P[2], P[1], 0.72, 1.5, 1.5, 0.94)
		Tecniche.vesti(coda, mc)
		n.add_child(coda)
		var tc := coda.create_tween()
		tc.tween_method(func(v: float) -> void: mc.set_shader_parameter("fase", v), 0.0, 0.5, 0.25)
		tc.tween_interval(0.36)
		tc.tween_method(func(v: float) -> void: mc.set_shader_parameter("fase", v), 0.6, 1.0, 0.25)
		Tecniche.coda_luce(n, P[0], P[1], 5.0, 2.0, -0.6, 0.8)
		fx.fiamme(alzato - Vector3(0, 1.6, 0), P[0], 16, 0.7, 1.6, 0.45)
		Suoni.qui("raccoglie", alzato, 0.0, 0.7, 2))
	fx._dopo(ms, func() -> void:
		var lunga := a.distance_to(b)
		fx.scuoti(1.0)
		fx.lastre_linea(a, b, 7, 0.85, P[2])
		Tecniche.onda(fx, a + su, dir, P[0], P[1], 0.8, 4.0, 0.36, 0.06)
		fx.lampo(a + su, P[0], 7.0, 13.0, 0.4)
		Suoni.qui("pugno_fuoco", a + su, 4.0, 0.66, 2)
		Suoni.qui("roccia", a, -2.0, 0.8, 1)
		for i in range(5):
			var q := a.lerp(b, (i + 0.5) / 5.0)
			fx._dopo(0.04 * i, func() -> void:
				fx.fiamme(Dati.suolo(q.x, q.z), P[0], 14, 1.1, 2.3, 0.65)
				if i % 2 == 1:
					Tecniche.onda(fx, q + su, dir, P[1], Color.WHITE, 0.9, 2.6 + lunga * 0.05, 0.3, 0.05)))


## Fornace Chiusa: un braciere di bronzo attorno alle gambe; più ne prendi, più si arroventa; poi si apre.
class Braciere:
	extends Resta
	const PIASTRE := 8
	var chi: Entita
	var m: ShaderMaterial
	var _perni: Array = []
	var gradi := 0
	var _calore := 0.0
	var _vero := 0.0
	var _fiamme: CPUParticles3D

	func _ready() -> void:
		m = Anime._mat("fx_bronzo", {"colore": P[2]})
		for i in range(PIASTRE):
			var giro := Node3D.new()
			giro.rotation.y = TAU * i / PIASTRE
			add_child(giro)
			var perno := Node3D.new()               # si apre come un petalo, dal piede
			perno.position = Vector3(0, -0.02, 1.0)
			perno.rotation.x = 1.5
			giro.add_child(perno)
			for nome in ["piastra", "piastra_brace"]:
				Anime._pezzo(Anime.forma(nome), m, perno).position = Vector3(0, 0, -1.0)
			_perni.append(perno)
			var tw := perno.create_tween()
			tw.tween_interval(0.05 + 0.03 * i)
			tw.tween_property(perno, "rotation:x", 0.0, 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		scale = Vector3.ONE * 0.94
		_fiamme = Equip.particelle(self, 26, 0.20, 0.55, P[0], P[1], 0.9)
		_fiamme.mesh = QuadMesh.new()
		(_fiamme.mesh as QuadMesh).size = Vector2(0.20, 0.42)
		_fiamme.material_override = Effetti.mat_lingua()
		_fiamme.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		_fiamme.emission_ring_axis = Vector3.UP
		_fiamme.emission_ring_radius = 1.05
		_fiamme.emission_ring_inner_radius = 0.9
		_fiamme.emission_ring_height = 0.1
		_fiamme.position.y = 0.34
		_fiamme.gravity = Vector3(0, 2.4, 0)
		_fiamme.emitting = false
		Suoni.qui("bronzo", chi.global_position, -3.0, 0.8, 1)

	func scalda(n: int) -> void:
		gradi = n
		_calore = clampf(n / float(Dati.gioco.ANIME.fornace.max), 0.0, 1.0)
		_fiamme.emitting = n >= 4
		fx.scintille(global_position + Vector3(0, 0.6, 0), P[1], 5 + n, 3.0 + 0.3 * n, 0.4, -4.0, 0.12)
		Suoni.qui("bronzo", global_position, -9.0 + 0.5 * n, 0.8 + 0.06 * n, 0)

	func _vivi(dt: float) -> void:
		if not _segui(chi, dt, 22.0):
			return
		_vero = lerpf(_vero, _calore, 1.0 - exp(-dt * 7.0))
		m.set_shader_parameter("calore", _vero + 0.05 * sin(t * 11.0) * _vero)
		rotation.y += dt * (0.12 + 0.5 * _vero)

	func scoppia(n: int, raggio: float, ms: float) -> void:
		if finisce:
			return
		finisce = true
		var k := 0.45 + 0.055 * n
		var qui := global_position
		_fiamme.emitting = false
		fx._dopo(maxf(0.01, ms - 0.10), func() -> void:
			m.set_shader_parameter("calore", 1.0)
			for perno: Node3D in _perni:
				var tw := perno.create_tween().set_parallel()
				tw.tween_property(perno, "rotation:x", 1.25, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				tw.tween_property(perno, "position", perno.position + Vector3(0, 0.55, 1.3 + 1.5 * k), 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				tw.tween_property(perno, "rotation:y", randf_range(-1.6, 1.6), 0.42))
		fx._dopo(ms, func() -> void:
			var giri := 7 + n
			for i in range(giri):
				var a := TAU * i / giri + randf() * 0.2
				var via := Vector3(cos(a), 0, sin(a))
				fx._dopo(randf() * 0.05, fx.fiamme.bind(Dati.suolo(qui.x + via.x * 1.6, qui.z + via.z * 1.6), P[0], 9, 0.6, 1.6 + 1.8 * k, 0.5))
				fx._dopo(0.09 + randf() * 0.05, fx.fiamme.bind(Dati.suolo(qui.x + via.x * raggio * 0.62, qui.z + via.z * raggio * 0.62), P[0] if i % 2 == 0 else P[1], 8, 0.8, 1.2 + 1.4 * k, 0.55))
			Tecniche.onda(fx, qui + Vector3(0, 0.4, 0), SU, P[0], P[1], 0.8, raggio, 0.42, 0.06)
			fx.scintille(qui + Vector3(0, 1.0, 0), P[1], 18 + 3 * n, 8.0 + 0.5 * n, 0.6, -10.0, 0.15)
			fx.bagliore(qui + Vector3(0, 1.0, 0), P[0], 3.0 + 3.0 * k, 0.24)
			fx.lampo(qui + Vector3(0, 1.4, 0), P[0], 5.0 + 5.0 * k, 12.0, 0.45)
			fx.scuoti(0.4 + 0.6 * k)
			Suoni.qui("bronzo_rompe", qui, 1.0, 0.8, 2)
			Suoni.qui("pugno_fuoco", qui, 0.0 + 3.0 * k, 0.8, 2))
		var fine := create_tween()
		fine.tween_interval(ms + 0.25)
		fine.tween_method(func(v: float) -> void: m.set_shader_parameter("fase", v), 0.0, 1.0, 0.4)
		fine.tween_callback(queue_free)

	func _chiudi() -> void:
		_fiamme.emitting = false
		_svanisci(m, 0.5)


## Fiore che Resta: il loto grande come una stanza, coi petali veri, che batte come un cuore.
class Fiore:
	extends Resta
	var raggio := 4.5
	var m: ShaderMaterial
	var _perni: Array = []
	var _batte := 0.0
	var _prossimo := 0.6
	var _polline: CPUParticles3D

	func _ready() -> void:
		m = Tecniche.mat(P[0], P[1], 0.44, 1.15, 2.6, 0.96)
		var file := [[11, raggio * 0.86, 0.10, 0.02], [9, raggio * 0.60, 0.42, 0.08], [7, raggio * 0.34, 0.86, 0.14]]
		for i in range(file.size()):
			var f: Array = file[i]
			var l: Array = Tecniche.loto(m, int(f[0]), float(f[1]), 1.45)
			var n: Node3D = l[0]
			n.position.y = float(f[3])
			n.rotation.y = 0.4 * i + randf()
			add_child(n)
			for perno: Node3D in l[1]:
				var tw := perno.create_tween()
				tw.tween_interval(0.07 * (2 - i))
				tw.tween_property(perno, "rotation:z", float(f[2]) + randf_range(-0.03, 0.03), 0.62).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				_perni.append(perno)
		create_tween().tween_method(func(v: float) -> void: m.set_shader_parameter("fase", v), 0.0, 0.5, 0.4)
		_polline = fx._pezzi(Vector3.ZERO, "stella", P[1], 22, 1.9, Vector2(0.17, 0.17), true)
		fx.remove_child(_polline)
		add_child(_polline)
		_polline.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		_polline.emission_sphere_radius = raggio * 0.6
		_polline.gravity = Vector3(0, 0.7, 0)
		_polline.initial_velocity_max = 0.4
		_polline.emitting = true
		var lume := TecnicheDestriero._lume(self, raggio * 1.3, Color(P[2].r, P[2].g, P[2].b, 0.16))
		lume.position.y = 0.7
		Suoni.qui("vortice", global_position, -3.0, 0.85, 1)

	func _vivi(dt: float) -> void:
		_batte = maxf(0.0, _batte - dt * 2.2)
		_prossimo -= dt
		if _prossimo <= 0.0 and not finisce:
			_prossimo += 1.0
			_batte = 1.0
			fx.petali(global_position + Vector3(0, 0.5, 0), P[0], 9, raggio * 0.55, 1.3, 0.9, Vector2(0.17, 0.28), false, P[1])
			fx.bagliore(global_position + Vector3(0, 0.6, 0), P[0], 2.6, 0.3)
			Suoni.qui("cura", global_position, -13.0, 1.2, 0)
		m.set_shader_parameter("forza", 1.05 + 0.95 * _batte)
		scale = Vector3.ONE * (1.0 + 0.035 * _batte)

	func _chiudi() -> void:
		_polline.emitting = false
		for perno: Node3D in _perni:
			perno.create_tween().tween_property(perno, "rotation:z", 1.35, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		var tw := create_tween()
		tw.tween_interval(0.25)
		tw.tween_method(func(v: float) -> void: m.set_shader_parameter("fase", v), 0.5, 1.0, 0.5)
		tw.tween_interval(1.2)
		tw.tween_callback(queue_free)


# ====================================================================== bastoni
## Sasso sull'Acqua: la scheggia di luce salta da uno all'altro, e dove tocca l'aria fa i cerchi, come l'acqua. Ogni salto suona più alto.
static func _sasso(fx: Effetti, d: Entita, m: Dictionary, P: Array) -> void:
	var da: Vector3 = d.petto() if d != null else Vector3.INF
	var prima := 0.43
	var i := 0
	for q: Array in m.get("su", []):
		var e := _ent(fx, q[0])
		if e == null:
			continue
		if da == Vector3.INF:
			da = e.petto()
		var arriva := float(q[1]) / 1000.0
		var k := i
		var parte_da := da
		var volo := maxf(0.14, arriva - prima)
		var alto := 0.70 + 0.06 * parte_da.distance_to(e.petto()) + (1.4 if parte_da.distance_to(e.petto()) < 0.6 else 0.0)          # basso: un sasso che rimbalza sfiora l'acqua, e più su ci sono i nomi
		fx._dopo(prima, func() -> void:
			if k == 0:
				_acqua(fx, parte_da, P, 1.1)
			var n := Volo.new()
			var meta := e.petto() if Tecniche._vivo(e) else parte_da
			n.durata = volo
			n.strada = func(u: float) -> Vector3:
				if Tecniche._vivo(e):
					meta = e.petto()
				return _arco(parte_da, meta, Vector3(0, alto, 0), u)
			var g := _pezzo(RocceRotte.sasso(1), _oro(), n)          # un sasso piatto di fiume, d'oro, che gira su sé stesso
			g.scale = Vector3(1.35, 0.42, 1.10) * (0.85 + 0.12 * k)
			g.create_tween().tween_property(g, "rotation:y", TAU * 2.2, volo).from(0.0)
			TecnicheDestriero._lume(n, 1.6 + 0.2 * k, Color(1.0, 0.82, 0.45, 0.40))
			TecnicheDestriero._coda(fx, n, "stella", P[1], 14, 0.45, 0.26, 0.09)
			fx.add_child(n)
			var scia := Destrieri.Scia.new(Color(1.0, 0.56, 0.08), Color(1.0, 0.88, 0.40), 0.62, 0.0, 0.26)
			(scia.material_override as StandardMaterial3D).blend_mode = BaseMaterial3D.BLEND_MODE_MIX          # sommato a un luogo chiaro l'oro diventa bianco
			scia.alfa = 1.0
			scia.sorgente = n
			scia.attiva = true
			fx.add_child(scia)
			fx._dopo(volo + 0.75, scia.queue_free)
			n.fine = func() -> void:
				_acqua(fx, n.global_position, P, 1.35 + 0.22 * k)
				fx.stelle(n.global_position, P[1], 7 + 2 * k, 4.0, 0.45, 0.0, 0.22)
				fx.bagliore(n.global_position, P[1], 2.0 + 0.3 * k, 0.18)
				Suoni.qui("luce_colpo", n.global_position, -4.0 + k, 1.0 + 0.13 * k, 1)
				n.queue_free())
		da = e.petto()
		prima = arriva
		i += 1


static var _d_oro: StandardMaterial3D
static func _oro() -> StandardMaterial3D:
	if _d_oro == null:
		_d_oro = StandardMaterial3D.new()
		_d_oro.albedo_color = Color(1.0, 0.66, 0.18)
		_d_oro.metallic = 0.25
		_d_oro.roughness = 0.35
		_d_oro.emission_enabled = true
		_d_oro.emission = Color(1.0, 0.52, 0.10)
		_d_oro.emission_energy_multiplier = 0.9
	return _d_oro


## I cerchi che si allargano nell'aria come se fosse acqua ferma, e le gocce.
static func _acqua(fx: Effetti, p: Vector3, P: Array, k: float) -> void:
	for j in range(3):
		fx._dopo(0.05 * j, Tecniche.onda.bind(fx, p, SU, P[2], P[1], 0.15, (0.9 + 0.55 * j) * k, 0.34, 0.03))
	fx.scintille(p, P[2], int(14 * k), 4.2 + 1.2 * k, 0.65, -13.0, 0.26)          # gli spruzzi


## Luna Prigioniera: la luna vera, coi crateri, tenuta da tre catene d'argento piantate attorno al nemico.
class Luna:
	extends Resta
	const ANELLI := 11
	var sotto: Entita
	var fasi := 1
	var m: ShaderMaterial
	var _palla: MeshInstance3D
	var _catene: Array = []       # [insieme, dove è piantata]
	var _dove := Vector3.ZERO
	var _batte := 0.0
	var _piena := 0.05
	var _misura := 0.05

	func _ready() -> void:
		m = Anime._mat("fx_luna")
		_palla = Anime._pezzo(Anime.forma("luna"), m, self, 0.05)
		_palla.rotation = Vector3(0.3, randf() * TAU, 0.15)
		TecnicheDestriero._lume(self, 3.6, Color(P[0].r, P[0].g, P[0].b, 0.30))
		var ferro := Anime._pieno(0.38, false, 0.7)
		for i in range(3):
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = Anime.forma("maglia")
			mm.instance_count = ANELLI
			var g := MultiMeshInstance3D.new()
			g.multimesh = mm
			g.material_override = ferro
			g.top_level = true
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			g.custom_aabb = AABB(Vector3(-6, -6, -6), Vector3(12, 14, 12))
			add_child(g)
			_catene.append([g, TAU * i / 3.0 + 0.5])
		_dove = _posto()
		global_position = _dove - Vector3(0, 1.4, 0)
		Suoni.qui("stelle", _dove, -2.0, 0.6, 1)

	func _posto() -> Vector3:
		return (sotto.cima() if Anime._vivo(sotto) else _dove - Vector3(0, 1.75, 0)) + Vector3(0, 1.75, 0)

	func cresce(quale: int, ancora: float, d: Entita) -> void:
		fasi = quale
		durata = t + ancora
		if d != null:
			sotto = d
		_batte = 1.0
		fx.stelle(global_position, P[1], 14, 4.0, 0.7, 0.0, 0.24)
		Suoni.qui("stelle", global_position, -2.0, 0.55 + 0.12 * quale, 1)

	func cade(raggio: float) -> void:
		_batte = 1.0
		var giu := Dati.suolo(global_position.x, global_position.z)
		Tecniche.fascio(fx, global_position - Vector3(0, _misura * 0.5, 0), giu, P[0], P[1], 0.75 + 0.35 * fasi, 0.65)
		fx.pioggia_stelle(giu, raggio * 0.8, 0.7, 4 + 3 * fasi, P[1])
		Tecniche.onda(fx, giu + Vector3(0, 0.3, 0), SU, P[0], P[1], 0.8, raggio * 0.9, 0.5, 0.03)
		Suoni.qui("luce_colpo", giu, -9.0 + 2.0 * fasi, 0.62 + 0.08 * fasi, 0)

	func _vivi(dt: float) -> void:
		_dove = _posto()
		global_position = global_position.lerp(_dove + Vector3(0, 0.12 * sin(t * 1.7), 0), 1.0 - exp(-dt * 5.0))
		_batte = maxf(0.0, _batte - dt * 1.9)
		if not finisce:
			_piena = lerpf(_piena, [0.30, 0.58, 1.0][clampi(fasi, 1, 3) - 1], 1.0 - exp(-dt * 3.5))
			_misura = lerpf(_misura, [0.50, 0.64, 0.80][clampi(fasi, 1, 3) - 1], 1.0 - exp(-dt * 5.0))
		m.set_shader_parameter("piena", _piena)
		m.set_shader_parameter("batte", _batte)
		_palla.scale = Vector3.ONE * _misura * (1.0 + 0.07 * _batte)
		_palla.rotate_y(dt * 0.35)
		for q: Array in _catene:
			var a: float = q[1]
			var giu := Dati.suolo(global_position.x + cos(a) * 1.75, global_position.z + sin(a) * 1.75) - Vector3(0, 0.1, 0)
			var su := global_position + (giu - global_position).normalized() * _misura * 0.97
			var mm: MultiMesh = (q[0] as MultiMeshInstance3D).multimesh
			var asse := (su - giu)
			var base := Tecniche.base(asse, Vector3.UP)
			var k := asse.length() / ANELLI * 0.98
			(q[0] as Node3D).global_position = giu
			for i in range(ANELLI):
				var u := (i + 0.5) / ANELLI
				var b := base * Basis(Vector3.UP, PI * 0.5 * (i % 2))
				mm.set_instance_transform(i, Transform3D(b * Basis.from_scale(Vector3.ONE * k * 0.98), asse * u - Vector3(0, sin(PI * u) * 0.10, 0)))

	func _chiudi() -> void:
		for q: Array in _catene:
			(q[0] as Node3D).visible = false
		fx.stelle(global_position, P[1], 20, 4.5, 0.9, 0.0, 0.26)
		_svanisci(m, 0.6)


## Ultima a Cadere: quella di prima cade, e ne resta appesa un'altra, più grande.
static func _ultima(fx: Effetti, s: Entita, d: Entita, m: Dictionary, P: Array, ms: float) -> void:
	if d == null:
		return
	var k := "%d/ultima%d" % [s.id, d.id]
	var era := _accesa(k) as Stella
	if era != null:
		era.cade(ms)
		_accese.erase(k)
	var peso := int(m.get("peso", 0))
	if peso > 0:
		fx._dopo(ms + 0.12, func() -> void:
			if _vivo(d):
				var n := Stella.new()
				n.sotto = d
				n.peso = peso
				_accendi(fx, k, n, P, float(m.get("dur", 40000)) / 1000.0, d.cima() + Vector3(0, 1.2, 0)))


class Stella:
	extends Resta
	var sotto: Entita
	var peso := 1
	var m: ShaderMaterial
	var _corpo: MeshInstance3D
	var _filo: MeshInstance3D
	var _misura := 0.5

	func _ready() -> void:
		_misura = [0.78, 1.08, 1.42][clampi(peso, 1, 3) - 1]
		m = Anime._mat("fx_vetro", {"colore": P[0], "cuore": P[1], "buio": Color(0.44, 0.20, 0.02), "copre": 1.0, "forza": 1.05 + 0.1 * peso})
		_corpo = Anime._pezzo(Anime.forma("stella"), m, self, 0.05)
		_corpo.create_tween().tween_property(_corpo, "scale", Vector3.ONE * _misura, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		TecnicheDestriero._lume(self, 1.3 + 0.8 * peso, Color(P[0].r, P[0].g, P[0].b, 0.40))
		_filo = Anime._pezzo(CylinderMesh.new(), Anime._pieno(1.4, false, 0.0, P[1]), self)          # è appesa davvero
		(_filo.mesh as CylinderMesh).top_radius = 0.004
		(_filo.mesh as CylinderMesh).bottom_radius = 0.012
		(_filo.mesh as CylinderMesh).height = 9.0
		(_filo.mesh as CylinderMesh).radial_segments = 5
		_filo.position.y = 4.5 + _misura * 0.62
		fx.stelle(global_position, P[1], 6 + 3 * peso, 3.0, 0.6, 0.0, 0.22)
		Suoni.qui("stelle", global_position, -6.0, 0.95 - 0.10 * peso, 0)

	func _vivi(dt: float) -> void:
		_corpo.rotate_y(dt * 1.1)
		if finisce:
			return
		if not Anime._vivo(sotto):
			smetti()
			return
		var p := sotto.cima() + Vector3(0, 0.75 + _misura * 1.05 + 0.06 * sin(t * 2.3), 0)
		global_position = global_position.lerp(p, 1.0 - exp(-dt * 9.0))
		rotation.z = 0.05 * sin(t * 1.4)

	func cade(ms: float) -> void:
		if finisce:
			return
		finisce = true
		_filo.visible = false
		var su := global_position + Vector3(0, 0.7, 0)
		var tw := create_tween()
		tw.tween_property(self, "global_position", su, maxf(0.05, ms - 0.16)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_callback(func() -> void: TecnicheDestriero._nastro(fx, self, P[1], P[0], 0.3, 0.16 * _misura, 0.16))
		tw.tween_method(func(u: float) -> void:
			var giu := sotto.petto() if Tecniche._vivo(sotto) else su - Vector3(0, 3, 0)
			global_position = su.lerp(giu, u * u * u), 0.0, 1.0, 0.16)
		tw.tween_callback(func() -> void:
			var p := global_position
			TecnicheDestriero._lingua(fx, p, Vector2(2.2, 2.2) * (0.7 + 0.35 * peso), P[1], P[0], 0.3, 1, 1.4)
			fx.stelle(p, P[1], 12 + 6 * peso, 6.0 + peso, 0.7, 0.0, 0.28)
			fx.scintille(p, P[0], 10 + 5 * peso, 7.0, 0.45, -9.0, 0.15)
			fx.bagliore(p, P[1], 2.0 + peso, 0.22)
			Tecniche.onda(fx, p, SU + Vector3(0.2, 0, 0.1), P[0], P[1], 0.4, 1.6 + 0.8 * peso, 0.36, 0.04)
			fx.scuoti(0.2 + 0.2 * peso)
			Suoni.qui("luce_colpo", p, -1.0 + peso, 0.9 - 0.12 * peso, 2)
			visible = false)
		tw.tween_interval(0.4)
		tw.tween_callback(queue_free)

	func _chiudi() -> void:
		_filo.visible = false
		_svanisci(m, 0.45)


## Ciliegio Ostinato: due rami in fiore che fanno arco sopra chi è stato curato.
class Ciliegio:
	extends Resta
	var chi: Entita
	var m: ShaderMaterial
	var _petali: CPUParticles3D

	func _ready() -> void:
		m = Anime._mat("fx_ramo", {"cresce": 0.0, "colore": P[0], "chiaro": P[1]})
		for lato: float in [-1.0, 1.0]:
			var mi := Anime._pezzo(Anime.forma("ramo"), m, self)
			mi.position = Vector3(lato * -1.12, 0, -0.10)
			mi.scale = Vector3(lato, 1.0 + 0.06 * lato, 1.0) * 0.92
		rotation.y = chi.rotation.y
		create_tween().tween_method(func(v: float) -> void: m.set_shader_parameter("cresce", v), 0.0, 1.0, 0.95).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_petali = fx._pezzi(Vector3.ZERO, "petalo", P[0], 16, 2.0, Vector2(0.10, 0.15), false)
		fx.remove_child(_petali)
		add_child(_petali)
		_petali.position.y = 2.1
		_petali.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		_petali.emission_sphere_radius = 0.9
		_petali.gravity = Vector3(0.2, -0.75, 0.1)
		_petali.initial_velocity_max = 0.5
		_petali.angular_velocity_min = -140.0
		_petali.angular_velocity_max = 140.0
		_petali.emitting = true

	func _vivi(dt: float) -> void:
		if _segui(chi, dt, 9.0):
			rotation.y = lerp_angle(rotation.y, chi.rotation.y, 1.0 - exp(-dt * 4.0))

	func _chiudi() -> void:
		_petali.emitting = false
		fx.petali(global_position + Vector3(0, 1.8, 0), P[0], 24, 0.9, 1.6, -0.5, Vector2(0.13, 0.20), false, P[1])
		var tw := create_tween()
		tw.tween_method(func(v: float) -> void: m.set_shader_parameter("fase", v), 0.0, 1.0, 0.7)
		tw.tween_interval(1.4)
		tw.tween_callback(queue_free)


static func _petalo(fx: Effetti, da: Entita, d: Entita, P: Array) -> void:
	if da == null or d == null:
		return
	var a := da.cima()
	var n := Volo.new()
	n.durata = 0.24
	n.strada = func(u: float) -> Vector3: return _arco(a, d.petto() if Tecniche._vivo(d) else a, Vector3(0, 0.7, 0), u)
	fx.add_child(n)
	var p := fx._pezzi(Vector3.ZERO, "petalo", P[0], 12, 0.5, Vector2(0.13, 0.20), false)
	fx.remove_child(p)
	n.add_child(p)
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.12
	p.emitting = true
	n.fine = func() -> void:
		p.emitting = false
		fx.petali(n.global_position, P[0], 5, 0.2, 0.7, -0.6, Vector2(0.13, 0.20), false, P[1])
		n.create_tween().tween_callback(n.queue_free).set_delay(0.8)
	Suoni.qui("cura", d.petto(), -14.0, 1.5, 0)


## Specchio Infranto: sette schegge di specchio attorno a chi porta lo scudo; quando si rompe volano via tutte.
class Specchi:
	extends Resta
	const TANTE := 7
	var chi: Entita
	var m: ShaderMaterial
	var _schegge: Array = []
	var _chiuse := 0.0

	func _ready() -> void:
		m = Anime._mat("fx_vetro", {"colore": P[0], "cuore": P[1], "copre": 0.46})
		for i in range(TANTE):
			var mi := Anime._pezzo(Anime.forma("specchio_%d" % (i % 3 + 1)), m, self, randf_range(1.05, 1.35))
			_schegge.append([mi, TAU * i / TANTE, 0.92 + 0.72 * float(i % 3) / 2.0 + randf_range(-0.08, 0.08), randf_range(-0.25, 0.25)])
		Suoni.qui("scudo", chi.global_position, -3.0, 1.25, 1)

	func _vivi(dt: float) -> void:
		if finisce or not _segui(chi, dt, 18.0):
			return
		_chiuse = minf(1.0, _chiuse + dt * 2.2)
		var e := 1.0 - pow(1.0 - _chiuse, 3.0)
		var largo := lerpf(3.4, 1.22, e) * (1.35 if chi.sella > 0 else 1.0)
		for q: Array in _schegge:
			q[1] += dt * lerpf(2.6, 0.55, e)
			var mi: MeshInstance3D = q[0]
			mi.position = Vector3(sin(q[1]) * largo, float(q[2]) + 0.05 * sin(t * 1.8 + float(q[1]) * 2.0), cos(q[1]) * largo)
			mi.rotation = Vector3(0.10, float(q[1]) + (1.0 - e) * 4.0, float(q[3]))

	func scoppia(raggio: float, ms: float) -> void:
		if finisce:
			return
		finisce = true
		var qui := global_position + Vector3(0, 1.1, 0)
		fx._dopo(ms * 0.4, func() -> void:
			fx.bagliore(qui, P[1], 3.4, 0.2)
			fx.scintille(qui, P[1], 34, 10.0, 0.55, -10.0, 0.13)
			fx.stelle(qui, P[0], 14, 7.0, 0.6, 0.0, 0.22)
			fx.scuoti(0.4)
			Suoni.qui("scudo_rompe", qui, 2.0, 1.1, 2)
			Suoni.qui("coccio_rompe", qui, -3.0, 1.7, 1)
			for q: Array in _schegge:
				var mi: MeshInstance3D = q[0]
				for j in range(2):                       # ognuna si spezza in tre
					var altra := Anime._pezzo(Anime.forma("specchio_%d" % (j + 1)), m, self, 0.45)
					altra.position = mi.position + Vector3(0, 0.3 - 0.6 * j, 0)
					altra.rotation = mi.rotation
					_vola_via(altra, raggio * randf_range(0.7, 1.0))
				mi.scale *= 0.6
				_vola_via(mi, raggio))
		var fine := create_tween()
		fine.tween_interval(ms * 0.4 + 0.12)
		fine.tween_method(func(v: float) -> void: m.set_shader_parameter("fase", v), 0.0, 1.0, 0.42).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		fine.tween_callback(queue_free)

	func _vola_via(mi: MeshInstance3D, quanto: float) -> void:
		var via := Vector3(mi.position.x, 0, mi.position.z).normalized()
		var tw := mi.create_tween().set_parallel()
		tw.tween_property(mi, "position", mi.position + via * quanto + Vector3(0, randf_range(-0.5, 0.9), 0), 0.46).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(mi, "rotation", mi.rotation + Vector3(randf_range(-7, 7), randf_range(-5, 5), randf_range(-7, 7)), 0.5)

	func _chiudi() -> void:
		_svanisci(m, 0.4)
