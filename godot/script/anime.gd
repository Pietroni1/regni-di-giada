class_name Anime
extends RefCounted
## Come si vedono le anime delle armi leggendarie (regole e nomi: shared/anime.js, server/anime.js; progetto: note/anime.md). Il server manda un `fx` `anima` appena il potere parte, con `ms` =
## fra quanto arriva il colpo: qui la cosa si vede partire, volare e arrivare in quell'istante, quando arrivano anche i numeri. Ogni anima porta nel mondo una cosa sua, scolpita
## (modelli/anime.glb, tools/effetti/anime.py; le ossa sono quelle del Negromante, i corvi quelli del mondo).
## Quello che resta acceso (la spada piantata, lo stormo, le fauci…) è un nodo `Resta` tenuto in `_accese`, uno per arma: i messaggi dopo lo ritrovano lì.

# [colore, chiaro, terzo]: i primi due vanno anche agli effetti comuni
const TINTE := {
	"passatuono": [Color(0.25, 0.44, 0.66), Color(0.68, 0.76, 0.80), Color(0.44, 0.31, 0.66)],
	"chiodo": [Color(0.23, 0.42, 0.66), Color(0.68, 0.76, 0.80), Color(0.44, 0.31, 0.66)],
	"frana": [Color(0.85, 0.62, 0.25), Color(0.55, 0.50, 0.45), Color(1.0, 0.45, 0.15)],
	"monte": [Color(0.85, 0.62, 0.25), Color(0.55, 0.50, 0.45), Color(1.0, 0.45, 0.15)],
	"mezzanotte": [Color(0.29, 0.16, 0.62), Color(0.46, 0.31, 0.66), Color(0.66, 0.15, 0.25)],
	"serpi": [Color(0.32, 0.66, 0.18), Color(0.57, 0.66, 0.31), Color(0.12, 0.22, 0.08)],
	"airone": [Color(0.38, 0.51, 0.66), Color(0.95, 0.98, 1.0), Color(1.0, 0.76, 0.25)],
	"autunno": [Color(1.0, 0.30, 0.06), Color(1.0, 0.66, 0.16), Color(0.70, 0.07, 0.03)],
	"testa": [Color(0.95, 0.10, 0.05), Color(1.0, 0.72, 0.26), Color(0.34, 0.01, 0.015)],
	"covone": [Color(1.0, 0.18, 0.06), Color(1.0, 0.72, 0.42), Color(0.62, 0.55, 0.52)],
	"corvi": [Color(0.44, 0.23, 0.62), Color(0.54, 0.44, 0.66), Color(0.05, 0.045, 0.055)],
	"luna": [Color(1.0, 0.09, 0.07), Color(1.0, 0.60, 0.40), Color(0.34, 0.01, 0.015)],
	"gelo": [Color(0.80, 0.01, 0.04), Color(1.0, 0.50, 0.52), Color(0.16, 0.0, 0.015)],
	"fame": [Color(0.37, 0.66, 0.22), Color(0.60, 0.66, 0.49), Color(0.80, 0.72, 0.55)],
	"dado": [Color(0.37, 0.66, 0.22), Color(0.60, 0.66, 0.49), Color(0.80, 0.72, 0.55)],
	"ciliegio": [Color(0.66, 0.40, 0.51), Color(0.80, 0.73, 0.76), Color(0.29, 0.66, 0.42)],
	"osso": [Color(0.29, 0.66, 0.42), Color(0.71, 0.80, 0.75), Color(0.80, 0.72, 0.55)],
}
const SU := Vector3.UP

static var _forme := {}
static var _accese := {}          # "id/anima" (o id di chi ce l'ha addosso) → Resta
static var _rotolano := {}        # chi porta la falce → quando le teste che ha tagliato si sono messe a rotolare (ViaSangue non le fa volare anche lui)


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
	var k := "%d/%s" % [s.id, a]
	match a:
		"passatuono": _passatuono(fx, m, P, ms)
		"chiodo":
			if f == "pianta":
				_dopo_il_gesto(fx, s, 0.62, func() -> void: _accendi(fx, k, Chiodo.new(), P, ms, _punto(m)))
			else:
				_saetta(fx, s, m, P, ms)
		"frana": _frana(fx, m, P, ms)
		"monte":
			if f == "cammina":
				var g := Monte.new()
				g.chi = s
				_accendi(fx, k, g, P, ms, s.global_position)
			else:
				_passo(fx, s, m, P)
		"mezzanotte":
			if f == "resta":
				var o := OmbraViva.new()
				o.chi = s
				o.contro = d
				o.da = _punto(m)
				_accendi(fx, k, o, P, ms, _punto(m))
			elif d != null:
				_colpo_ombra(fx, s, d, String(m.get("sk", "")), P, ms)
		"serpi": _serpi(fx, m, P, _gesto(s) + 0.14)
		"airone": _airone(fx, s, m, P, ms)
		"autunno":
			if f == "restano":
				_foglie_a_terra(fx, s, m, P, ms)
			elif d != null:
				_foglia_salta(fx, s, d, m, P, ms)
		"testa": _teste(fx, s, m, P)
		"covone":
			if f == "lega":
				var c := Catene.new()
				c.chi = (m.get("su", []) as Array).map(func(q: Variant) -> Entita: return _ent(fx, q)).filter(func(q: Variant) -> bool: return q != null)
				_dopo_il_gesto(fx, s, 0.35, func() -> void: _accendi(fx, k, c, P, ms, s.global_position))
			elif d != null and _accesa(k) != null:
				(_accesa(k) as Catene).tira(d)
		"corvi":
			var o := _accesa(k) as Stormo
			if f == "stormo":
				var n := Stormo.new()
				n.chi = s
				n.su = d
				_accendi(fx, k, n, P, ms, s.global_position)
			elif o != null and d != null:
				if f == "becca":
					o.becca(d, ms)
				else:
					o.porta(d)
		"luna":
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
						l.cade(s, float(m.get("r", 4.5)))
		"gelo", "osso":
			var kd := "%d/%s" % [int(m.get("d", 0)), a]
			if f == "chiude":
				if d != null:
					var c: Guscio = Gelo.new() if a == "gelo" else Gabbia.new()
					c.chi = d
					c.ritardo = _gesto(s) + (0.45 if a == "gelo" else 0.7)
					_accendi(fx, kd, c, P, 16.0, d.global_position)
			elif _accesa(kd) != null:
				(_accesa(kd) as Guscio).scoppia(float(m.get("r", 6)), ms)
		"fame":
			var b := _accesa(k) as Fauci
			match f:
				"apre":
					_dopo_il_gesto(fx, s, 0.55, func() -> void:
						var n := Fauci.new()
						n.raggio = float(m.get("r", 4.5))
						_accendi(fx, k, n, P, ms - 0.5, _punto(m)))
				"morde":
					if b != null:
						b.morde(int(m.get("n", 0)))
				"sputa":
					if b != null:
						b.sputa()
		"dado": _tira_il_dado(fx, s, d, m, P)
		"ciliegio":
			if f == "fiorisce":
				if d != null:
					var c := Ciliegio.new()
					c.chi = d
					_accendi(fx, "%d/ciliegio" % d.id, c, P, ms, d.global_position)
			else:
				_petalo(fx, _ent(fx, m.get("da")), d, P)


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


static func _io(fx: Effetti) -> Entita:
	var g := fx.get_parent()
	return g.get("me") as Entita if g != null and "me" in g else null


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


## Quanto manca perché il gesto di chi colpisce arrivi a segno, e cominci la regia della tecnica.
static func _gesto(s: Entita) -> float:
	return clampf(s.colpo_fra - (Gesti.ora() - s.colpo_quando) / 1000.0, 0.0, 0.6) if Gesti.ora() - s.colpo_quando < 600 else 0.0


static func _dopo_il_gesto(fx: Effetti, s: Entita, poi: float, f: Callable) -> void:
	fx._dopo(_gesto(s) + poi, f)


## Le teste che `s` ha appena tagliato se ne vanno rotolando (Una Tira l'Altra)?
static func rotolano(s: Entita) -> bool:
	return s != null and Gesti.ora() - int(_rotolano.get(s.id, -9999)) < 1500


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
	# (`chi` senza tipo apposta: se è già sparito, con il tipo la chiamata stessa sarebbe un errore a ogni fotogramma)
	func _segui(chi, dt: float, svelto := 16.0) -> bool:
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


## Monte che Cammina: un giro di macigni mezzi sepolti viene dietro a chi cammina, arando la terra. A ogni passo saltano tutti, e la terra con loro.
class Monte:
	extends Resta
	const QUANTI := 10
	var chi: Entita
	var _sassi: Array = []          # [nodo, angolo, distanza, misura, quanto tarda a saltare]
	var _salto := 9.0               # secondi dall'ultimo passo
	var _prima := Vector3.ZERO
	var _sale := 0.0

	func _ready() -> void:
		for i in range(QUANTI):
			var k := randf_range(0.70, 1.0) * (1.45 if i % 3 == 0 else 0.95)          # uno grande e due piccoli: un giro di sassi uguali sembra un recinto
			var mi := Anime._pezzo(RocceRotte.sasso(i), RocceRotte.materiale(P[2]), self)
			mi.scale = Vector3(k * randf_range(0.85, 1.15), k * randf_range(0.95, 1.35), k)
			mi.rotation = Vector3(randf(), randf(), randf()) * TAU
			_sassi.append([mi, TAU * i / QUANTI + randf_range(-0.2, 0.2), randf_range(1.7, 2.5), k, randf_range(0.0, 0.08)])
		_prima = global_position
		fx.polvere(global_position, 2.6, 22)
		fx.schegge(global_position + Vector3(0, 0.3, 0), 14, 5.0)
		Suoni.qui("terra", global_position, -1.0, 0.7, 2)

	func passo() -> void:
		_salto = 0.0

	func _vivi(dt: float) -> void:
		if not _segui(chi, dt, 11.0):
			return
		_sale = minf(1.0, _sale + dt * 2.2) if not finisce else maxf(0.0, _sale - dt * 2.4)
		_salto += dt
		var corsa := global_position - _prima
		corsa.y = 0.0
		_prima = global_position
		for q: Array in _sassi:
			var mi: MeshInstance3D = q[0]
			var k: float = q[3]
			var p := Vector3(cos(q[1]), 0.0, sin(q[1])) * float(q[2])
			var terra := Dati.altezza(global_position.x + p.x, global_position.z + p.z) - global_position.y
			var su := sin(PI * clampf((_salto - float(q[4])) / 0.44, 0.0, 1.0)) * (0.55 + 0.45 * k)
			mi.position = p + Vector3(0, terra + lerpf(-1.3 * k, 0.02, smoothstep(0.0, 1.0, _sale)) + su, 0)
			if corsa.length() > 0.001:          # rotolano come rotola la terra sotto un aratro
				mi.rotate(Vector3(corsa.z, 0, -corsa.x).normalized(), corsa.length() / (0.62 * k))
			if su > 0.02:
				mi.rotate(Vector3(sin(q[1]), 0.4, cos(q[1])).normalized(), dt * 3.0)

	func _chiudi() -> void:
		var fine := create_tween()
		fine.tween_interval(0.6)
		fine.tween_callback(queue_free)


static func _passo(fx: Effetti, s: Entita, m: Dictionary, P: Array) -> void:
	var c := _punto(m)
	var r := float(m.get("r", 4.6))
	var n := _accesa("%d/monte" % s.id) as Monte
	if n != null:
		n.passo()
	fx.lastre(c, r * 0.78, 8, 1.35, 0.6, P[2])
	fx.schegge(c + Vector3(0, 0.3, 0), 10, 6.5)
	fx.polvere(c, r * 0.8, 14)
	fx.scuoti(0.26 if s == _io(fx) else 0.1)
	Suoni.qui("terra", c, -4.0, randf_range(0.70, 0.82), 1)
	Suoni.qui("roccia", c, -8.0, randf_range(0.8, 1.0), 1)


# ====================================================================== pugnali e archi
## Doppia Mezzanotte: la propria ombra, viva, dall'altra parte del nemico (un poco di lato: dritta dietro di lui, da chi gioca, non si vedrebbe). Fa quello che si fa, un attimo dopo: le pose sono quelle vere, tenute da parte.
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
				posto = c + d.normalized().rotated(SU, 0.75) * clampf(d.length(), contro.raggio + 1.0, 7.0)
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
static func _serpi(fx: Effetti, m: Dictionary, P: Array, escono: float) -> void:
	var da := _punto(m)
	fx._dopo(escono, func() -> void:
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
		n.parte = minf(escono + 0.07 * i, n.arriva - 0.32)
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


## Airone di Ritorno: una delle frecce che tornano apre le ali, passa basso sopra ognuno e ci pianta una freccia, poi va in mano a chi l'ha tirata.
static func _airone(fx: Effetti, s: Entita, m: Dictionary, P: Array, ms: float) -> void:
	var parte := float(m.get("fra", 380)) / 1000.0
	var tappe: Array = [[parte, null, _punto(m) + Vector3(0, 0.4, 0)]]          # [quando, chi, dove]
	for q: Array in m.get("su", []):
		var e := _ent(fx, q[0])
		if e != null:
			tappe.append([float(q[1]) / 1000.0, e, e.petto()])
	if tappe.size() < 2:
		return
	tappe.append([ms, s, s.petto()])
	var posto := func(i: int) -> Vector3:
		var v: Array = tappe[clampi(i, 0, tappe.size() - 1)]
		if v[1] != null and Tecniche._vivo(v[1]):
			v[2] = (v[1] as Entita).petto() + Vector3(0, 0.45, 0)
		return v[2]
	var n := Volo.new()
	n.durata = maxf(0.2, ms - parte)
	n.inclina = 1.4
	n.strada = func(u: float) -> Vector3:
		var t := parte + u * (ms - parte)
		var i := 0
		while i < tappe.size() - 2 and t > float(tappe[i + 1][0]):
			i += 1
		var k := clampf((t - float(tappe[i][0])) / maxf(0.05, float(tappe[i + 1][0]) - float(tappe[i][0])), 0.0, 1.0)
		var a: Vector3 = posto.call(i)
		var b: Vector3 = posto.call(i + 1)
		var v0: Vector3 = (b - (posto.call(i - 1) as Vector3)) * 0.5
		var v1: Vector3 = ((posto.call(i + 2) as Vector3) - a) * 0.5
		return a.cubic_interpolate(b, a - v0, b + v1, k) + Vector3(0, minf(1.3, 0.16 * a.distance_to(b)) * sin(PI * k), 0)
	var mat := _mat("fx_uccello", {"acceso": P[0], "battito": 13.0, "ampiezza": 0.62, "inizio": randf() * 6.0})
	var corpo := _pezzo(forma("airone"), mat, n, 0.2)
	var piume := _cadono(n, forma("piuma"), _pieno(0.55, true), 16, 1.2, 0.34, 0.5, 0.9)
	piume.emitting = false
	n.visible = false
	fx._dopo(parte, func() -> void:
		var a: Vector3 = tappe[0][2]
		fx.add_child(n)
		n.visible = true
		piume.emitting = true
		_sbuffo(fx, a, forma("piuma"), _pieno(0.55, true), 14, 0.34, 3.4, 1.2)
		fx.bagliore(a, P[1], 2.6, 0.18)
		var cresce := corpo.create_tween()          # lontano è grande, sennò non si vede; quando torna in mano no, sennò copre la schiena
		cresce.tween_property(corpo, "scale", Vector3.ONE * 2.6, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		cresce.tween_interval(maxf(0.01, float(tappe[-2][0]) - parte - 0.20))
		cresce.tween_property(corpo, "scale", Vector3.ONE * 1.1, maxf(0.05, ms - float(tappe[-2][0]))).set_trans(Tween.TRANS_SINE)
		for x: float in [-1.4, 1.4]:                    # l'aria che si apre alle punte delle ali
			var punta := Node3D.new()
			punta.position = Vector3(x, 0.12, -0.1)
			n.add_child(punta)
			TecnicheDestriero._nastro(fx, punta, P[1], P[0], 0.34, 0.05, ms - parte)
		Suoni.qui("ventaglio", a, -1.0, 0.72, 1))
	for i in range(1, tappe.size() - 1):          # e a ogni nemico: l'ala che taglia, le penne
		fx._dopo(float(tappe[i][0]), func() -> void:
			var p: Vector3 = posto.call(i)
			var via: Vector3 = (posto.call(i + 1) as Vector3) - (posto.call(i - 1) as Vector3)
			fx.taglio(p, atan2(via.x, via.z), P[1], 2.6, 2.4, 0.24, 0.35 if i % 2 == 0 else -0.35, 0.3)
			fx.scintille(p, P[2], 9, 6.0, 0.35, -9.0, 0.13)
			_sbuffo(fx, p, forma("piuma"), _pieno(0.55, true), 7, 0.30, 3.0, 1.0)
			Suoni.qui("taglio", p, -4.0, 1.15 + 0.06 * i, 1))
	n.fine = func() -> void:
		_sbuffo(fx, n.global_position, forma("piuma"), _pieno(0.55, true), 14, 0.34, 2.6, 0.9)
		fx.bagliore(n.global_position, P[1], 2.0, 0.2)
		piume.emitting = false
		var tw := n.create_tween()
		tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("fase", v), 0.0, 1.0, 0.22)
		tw.tween_interval(1.2)
		tw.tween_callback(n.queue_free)


## Autunno Fermo: le frecce della Pioggia rimaste a terra (ViaArco.ATerra) hanno le foglie d'acero al posto delle penne, e finché ce n'è ne cadono altre.
static func _foglie_a_terra(fx: Effetti, s: Entita, m: Dictionary, P: Array, ms: float) -> void:
	var t := ViaArco.terra_di(fx, s.id)
	var centro := Vector3.ZERO
	var quali: Array = []
	for q: Array in m.get("q", []):
		var g: Dictionary = t.gruppi.get(int(q[0]), {})
		if g.is_empty():
			continue
		quali.append(int(q[0]))
		centro += Dati.suolo(float(q[1]), float(q[2]))
		for f in (g.nodo as Node).get_children():
			var mi := f as MeshInstance3D
			mi.mesh = forma("freccia")
			mi.material_override = _pieno(0.95)          # accese: devono restare nell'occhio, anche in una cripta
			mi.basis = mi.basis * Basis.from_scale(Vector3(1.75, 1.2, 1.75))          # grosse: a misura d'uomo l'asta è un filo, e si vedono solo le foglie
	if quali.is_empty():
		return
	var n := Foglie.new()
	n.terra = t
	n.quali = quali
	_accendi(fx, "%d/autunno" % s.id, n, P, ms, centro / quali.size())


class Foglie:
	extends Resta
	var terra: ViaArco.ATerra
	var quali: Array = []
	var _loro: CPUParticles3D

	func _ready() -> void:
		_loro = Anime._cadono(self, Anime.forma("foglia"), Anime._pieno(0.7, true), 24, 3.2, 0.32, 3.2, 0.55)
		_loro.position.y = 2.6

	func _vivi(_dt: float) -> void:
		if not finisce and (not is_instance_valid(terra) or not quali.any(func(q: int) -> bool: return terra.gruppi.has(q))):
			smetti()

	func _chiudi() -> void:
		_loro.emitting = false
		var fine := create_tween()
		fine.tween_interval(3.4)
		fine.tween_callback(queue_free)


## Una si strappa da terra, si gira a mezz'aria verso il più vicino e ci si pianta.
static func _foglia_salta(fx: Effetti, s: Entita, d: Entita, m: Dictionary, P: Array, ms: float) -> void:
	ViaArco.terra_di(fx, s.id).togli(int(m.get("id", 0)))
	var giu := _punto(m)
	var n := Node3D.new()
	fx.add_child(n)
	n.global_position = giu
	n.rotation = Vector3(randf_range(-0.3, 0.3), randf() * TAU, randf_range(-0.3, 0.3))
	_pezzo(forma("freccia"), _pieno(1.0), n).scale = Vector3(2.4, 1.6, 2.4)
	var alto := giu + Vector3(0, 1.7, 0)
	var base := n.global_basis.orthonormalized()
	_sbuffo(fx, giu + Vector3(0, 0.6, 0), forma("foglia"), _pieno(0.6, true), 6, 0.26, 2.4, 1.2, 1.1)
	Suoni.qui("ventaglio", giu, -8.0, randf_range(1.1, 1.3), 0)
	var tw := n.create_tween()
	var suo: WeakRef = weakref(d)            # (può sparire durante il volo: una funzione che tiene il nodo si lamenterebbe a ogni fotogramma)
	tw.tween_property(n, "global_position", alto, ms * 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_method(func(u: float) -> void:          # la punta è giù (−y): verso di lui
		var lui := suo.get_ref() as Entita
		var v := (alto - lui.petto()).normalized() if Tecniche._vivo(lui) else base.y
		n.global_basis = base.slerp(Tecniche.base(v, SU), u), 0.0, 1.0, ms * 0.55)
	tw.tween_method(func(u: float) -> void:
		var lui := suo.get_ref() as Entita
		if Tecniche._vivo(lui):
			n.global_position = alto.lerp(lui.petto(), u), 0.0, 1.0, ms * 0.45)
	tw.tween_callback(func() -> void:
		var p := n.global_position
		fx.scintille(p, P[1], 7, 5.0, 0.3, -9.0, 0.12)
		fx.bagliore(p, P[0], 1.7, 0.14)
		_sbuffo(fx, p, forma("foglia"), _pieno(0.5, true), 7, 0.26, 3.6, 1.6, 1.2)
		Suoni.qui("freccia", p, -3.0, randf_range(0.9, 1.1), 1)
		n.queue_free())


# ====================================================================== falci
## Una Tira l'Altra: le teste tagliate cadono, rotolano ridendo fino al prossimo e gli scoppiano fra i piedi.
static func _teste(fx: Effetti, s: Entita, m: Dictionary, P: Array) -> void:
	var i := 0
	_rotolano[s.id] = Gesti.ora()
	for q: Array in m.get("su", []):
		var e := _ent(fx, q[2])
		if e == null:
			continue
		var n := Testa.new()
		n.fx = fx
		n.su = e
		n.P = P
		n.da = Dati.suolo(float(q[0]), float(q[1]))
		n.parte = _gesto(s) + 0.13 + 0.05 * i
		n.arriva = maxf(float(q[3]) / 1000.0, n.parte + 0.3)
		n.quale = i
		fx.add_child(n)
		i += 1


class Testa:
	extends Node3D
	const CADE := 0.24
	var fx: Effetti
	var su: Entita
	var P: Array
	var da := Vector3.ZERO
	var parte := 0.0                          # quando la falce la stacca
	var arriva := 1.0
	var quale := 0
	var t := 0.0
	var _m: ShaderMaterial
	var _cranio: MeshInstance3D
	var _meta := Vector3.ZERO
	var _fatti := 0.0
	var _scoppiata := false

	func _ready() -> void:
		_m = TecnicheMorte.osso_vivo(P[1], 5.5)
		_cranio = TecnicheMorte.pezzo(self, "teschio", _m, Transform3D.IDENTITY, Vector3.ONE * 3.0)
		global_position = da + Vector3(0, 1.8, 0)
		_meta = su.global_position
		visible = false

	func _process(dt: float) -> void:
		t += dt
		if _scoppiata or t < parte:
			return
		if not visible:
			visible = true
			TecnicheDestriero._coda(fx, self, "", P[0], 22, 0.45, 0.42, 0.1, P[2])
			Suoni.qui("urlo_teschio", global_position, -5.0, 1.55 + 0.12 * quale, 1)
		if Tecniche._vivo(su):
			_meta = su.global_position
		var prima := global_position
		var via := _meta - da
		via.y = 0.0
		var q := t - parte
		var u := clampf((q - CADE * 0.5) / maxf(0.05, arriva - parte - CADE * 0.5), 0.0, 1.0)
		var p := da + via * u
		var r := 0.38
		var alto := 1.8 * (1.0 - pow(clampf(q / CADE, 0.0, 1.0), 2.0))                       # cade dal collo, poi rimbalza, sempre più basso
		if q > CADE:
			alto = absf(sin((q - CADE) * 11.0)) * 0.75 * (1.0 - 0.6 * u)
		p.y = Dati.altezza(p.x, p.z) + r + alto
		if u > 0.86:                                                                         # l'ultimo salto: gli arriva fra i piedi
			p.y += 0.5 * sin(PI * (u - 0.86) / 0.14)
		global_position = p
		var passo := Vector2(p.x - prima.x, p.z - prima.z).length()
		_fatti += passo
		if via.length() > 0.1:
			var av := via.normalized()
			basis = Basis(SU.cross(av).normalized(), SU, av) * Basis(Vector3.RIGHT, _fatti / r * 0.8 + t * 5.0)
		if t >= arriva:
			_scoppia()

	func _scoppia() -> void:
		_scoppiata = true
		var p := global_position + Vector3(0, 0.3, 0)
		TecnicheMorte.schizzo(fx, p, SU, 26, 9.0, P[0])
		TecnicheMorte.briciole(fx, p, 5, 5.5)
		fx.fiamme(p - Vector3(0, 0.3, 0), P[1], 16, 0.7, 2.2, 0.5)
		fx.bagliore(p, P[1], 2.6, 0.18)
		fx.scuoti(0.3)
		Suoni.qui("ossa", p, -1.0, 1.1, 2)
		Suoni.qui("urlo_teschio", p, -5.0, 1.9, 1)
		_cranio.visible = false
		var fine := create_tween()
		fine.tween_interval(0.6)
		fine.tween_callback(queue_free)


## Nessuno Cade Solo: catene di ferro vero da un nemico all'altro, a giro. Quando si colpisce uno, si tendono arroventate.
class Catene:
	extends Resta
	const MAGLIE := 24
	var chi: Array = []
	var _fili: Array = []          # [insieme, da, a]
	var _m: ShaderMaterial
	var _tesa := 0.0
	var _nate := 0.0
	var _ultimo := 0.0

	func _ready() -> void:
		_m = Anime._mat("fx_pieno", {"luce": 0.34, "metallo": 0.7, "tinta": Color(0.92, 0.86, 0.84)})
		_annoda()
		Suoni.qui("catena", global_position, 0.0, 0.75, 2)

	## Ognuno col vicino, e l'ultimo col primo.
	func _annoda() -> void:
		for q: Array in _fili:
			(q[0] as Node).queue_free()
		_fili.clear()
		var n := chi.size()
		for i in range(n if n > 2 else n - 1):
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = Anime.forma("maglia")
			mm.instance_count = MAGLIE
			var g := MultiMeshInstance3D.new()
			g.multimesh = mm
			g.material_override = _m
			g.top_level = true
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			g.custom_aabb = AABB(Vector3(-16, -6, -16), Vector3(32, 14, 32))
			add_child(g)
			_fili.append([g, chi[i], chi[(i + 1) % n]])

	func tira(d: Entita) -> void:
		_tesa = 1.0
		if t - _ultimo < 0.14:
			return
		_ultimo = t
		Suoni.qui("catena", d.petto(), -9.0, randf_range(1.2, 1.4), 0)
		for e: Entita in chi:
			if e != d and Anime._vivo(e):
				fx.scintille(e.petto(), P[1], 5, 5.0, 0.3, -12.0, 0.12)

	func _vivi(dt: float) -> void:
		_nate = minf(1.0, _nate + dt * 4.0)
		_tesa = maxf(0.0, _tesa - dt * 3.2)
		_m.set_shader_parameter("tinta", Color(0.92, 0.86, 0.84).lerp(Color(1.0, 0.34, 0.12), _tesa))
		_m.set_shader_parameter("luce", 0.34 + 2.4 * _tesa)
		if not finisce:
			var vivi := chi.filter(func(e: Variant) -> bool: return Anime._vivo(e))
			if vivi.size() != chi.size():
				chi = vivi
				if chi.size() < 2:
					smetti()
					return
				_annoda()
		for q: Array in _fili:
			if not Tecniche._vivo(q[1]) or not Tecniche._vivo(q[2]):
				(q[0] as Node3D).visible = false
				continue
			var a := (q[1] as Entita).petto()
			var b := a.lerp((q[2] as Entita).petto(), _nate)
			var mm: MultiMesh = (q[0] as MultiMeshInstance3D).multimesh
			(q[0] as Node3D).global_position = a
			var asse := b - a
			var lunga := maxf(0.4, asse.length())
			var cala := minf(0.9, 0.11 * lunga) * (1.0 - 0.85 * _tesa)
			var lato := asse.cross(SU).normalized() if lunga > 0.5 else Vector3.RIGHT
			var prima := Vector3.ZERO
			for i in range(MAGLIE):
				var u := (i + 1.0) / MAGLIE
				var p := asse * u - SU * sin(PI * u) * cala + lato * sin(u * 19.0 - t * 52.0) * 0.07 * _tesa * sin(PI * u)
				var v := p - prima
				var k := v.length()
				mm.set_instance_transform(i, Transform3D(Tecniche.base(v if k > 0.001 else SU) * Basis(SU, PI * 0.5 * (i % 2)) * Basis.from_scale(Vector3.ONE * maxf(k * 0.96, 0.16)), (p + prima) * 0.5))
				prima = p

	func _chiudi() -> void:
		for e: Variant in chi:
			if Tecniche._vivo(e):
				fx.scintille((e as Entita).petto(), Color(1.0, 0.8, 0.5), 6, 4.0, 0.35, -12.0, 0.11)
		queue_free()


## Parlamento dei Corvi: lo stormo gira sopra chi si sta colpendo, e uno alla volta gli cala addosso.
class Stormo:
	extends Resta
	const QUANTI := 11
	const PICCHIA := 0.42                      # quanto dura una beccata, andata e ritorno
	var chi: Entita
	var su: Entita
	var _loro: Array = []                      # [nodo, angolo, raggio, altezza, velocità, da quanto picchia (−1: gira), su chi]
	var _centro := Vector3.ZERO

	func _ready() -> void:
		_centro = _dove()
		for i in range(QUANTI):
			var u := MeshInstance3D.new()
			u.mesh = Corvi.forma("volo")
			var m := Corvi._materiale(Corvi.PENNE, randf_range(11.0, 16.0), 0.85, false)
			m.set_shader_parameter("orbita", false)
			m.set_shader_parameter("fase_libera", randf())
			m.set_shader_parameter("acceso", Color(0.95, 0.12, 0.20))
			u.material_override = m
			u.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			u.top_level = true
			add_child(u)
			u.scale = Vector3.ONE * randf_range(0.95, 1.35)
			u.global_position = chi.global_position + Vector3(randf_range(-6, 6), randf_range(4, 8), randf_range(-6, 6))
			_loro.append([u, TAU * i / QUANTI, randf_range(1.3, 2.7), randf_range(-0.3, 1.5), randf_range(1.6, 2.6) * (1.0 if i % 4 != 0 else -1.0), -1.0, null])
		fx._pezzi(chi.petto(), "", P[2], 16, 1.1, Vector2(0.10, 0.26), false)
		Suoni.qui("corvo", chi.petto(), 0.0, 0.9, 1)

	func _dove() -> Vector3:
		if Anime._vivo(su):
			return su.global_position + Vector3(0, su.alta() + 0.5, 0)
		return chi.global_position + Vector3(0, chi.alta() + 1.0, 0)

	func becca(d: Entita, _ms: float) -> void:
		su = d
		var meglio: Array = []
		for q: Array in _loro:
			if float(q[5]) < 0.0 and (meglio.is_empty() or (q[0] as Node3D).global_position.distance_to(d.petto()) < (meglio[0] as Node3D).global_position.distance_to(d.petto())):
				meglio = q
		if not meglio.is_empty():
			meglio[5] = 0.0
			meglio[6] = d
		fx._dopo(0.20, func() -> void:
			if Tecniche._vivo(d):
				TecnicheMorte.schizzo(fx, d.petto(), SU, 8, 5.0)
				fx._pezzi(d.petto(), "", P[2], 5, 0.9, Vector2(0.08, 0.2), false)
				Suoni.qui("punta", d.petto(), -6.0, randf_range(1.0, 1.3), 0))
		if randf() < 0.35:
			Suoni.qui("corvo", d.petto(), -12.0, randf_range(1.1, 1.35), 0)

	## Uno torna da chi porta la falce, col boccone: un teschio, o una goccia.
	func porta(d: Entita) -> void:
		var g := fx.get_parent()
		if not Tecniche._vivo(chi):
			return
		if g != null and "mano" in g and g.mano != null and g.mano.via_di(chi) == "salasso":
			TecnicheMorte.goccia_torna(fx, d.petto(), chi, TecnicheMorte.SANGUE)
		else:
			TecnicheMorte.raccoglie(fx, d.petto(), chi)

	func _vivi(dt: float) -> void:
		if not Anime._vivo(chi):
			if not finisce:
				smetti()
			return
		_centro = _centro.lerp(_dove(), 1.0 - exp(-dt * 7.0))
		for q: Array in _loro:
			var u: Node3D = q[0]
			var qui := u.global_position
			q[1] += dt * float(q[4])
			var p := _centro + Vector3(cos(q[1]) * float(q[2]), float(q[3]) + 0.25 * sin(t * 2.0 + float(q[1])), sin(q[1]) * float(q[2]))
			if finisce:
				p = qui + (qui - _centro).normalized() * 3.0 + Vector3(0, 3.5, 0)
			elif float(q[5]) >= 0.0:
				q[5] += dt / PICCHIA
				if float(q[5]) >= 1.0 or not Tecniche._vivo(q[6]):
					q[5] = -1.0
				else:
					p = p.lerp((q[6] as Entita).petto(), pow(sin(PI * float(q[5])), 0.7))
			var nuovo := qui.lerp(p, 1.0 - exp(-dt * (24.0 if float(q[5]) >= 0.0 else 5.0 if t > 0.5 else 3.2)))
			var v := nuovo - qui
			var k := u.scale
			u.global_position = nuovo
			if v.length() > 0.002:
				u.global_basis = u.global_basis.orthonormalized().slerp(Basis.looking_at(-v.normalized(), SU if absf(v.normalized().y) < 0.95 else Vector3.FORWARD), 1.0 - exp(-dt * 14.0))
			u.scale = k

	func _chiudi() -> void:
		Suoni.qui("corvo", _centro, -8.0, 0.8, 0)
		var fine := create_tween()
		fine.tween_interval(0.5)
		fine.tween_method(func(v: float) -> void:
			for q: Array in _loro:
				(q[0] as Node3D).scale = Vector3.ONE * v, 1.1, 0.05, 0.5)
		fine.tween_callback(queue_free)


## Luna Prigioniera: la luna di sangue, vera, coi crateri, tenuta da tre catene piantate attorno al nemico. Rilanciata cresce: falce, mezza, piena.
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
		m = Anime._mat("fx_luna", {"colore": Color(0.92, 0.055, 0.05), "caldo": Color(1.0, 0.27, 0.17), "buio": Color(0.20, 0.008, 0.016), "forza": 1.25})          # più verde di così e nel gioco diventa arancione
		_palla = Anime._pezzo(Anime.forma("luna"), m, self, 0.05)
		_palla.rotation = Vector3(0.3, randf() * TAU, 0.15)
		TecnicheDestriero._lume(self, 3.6, Color(P[0].r, P[0].g, P[0].b, 0.30))
		var ferro := Anime._pieno(0.30, false, 0.7, Color(1.0, 0.80, 0.76))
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
		Suoni.qui("onda", _dove, -4.0, 0.6, 1)
		Suoni.qui("catena", _dove, -4.0, 0.8, 1)

	func _posto() -> Vector3:
		return (sotto.cima() if Anime._vivo(sotto) else _dove - Vector3(0, 1.95, 0)) + Vector3(0, 1.95, 0)

	func cresce(quale: int, ancora: float, d: Entita) -> void:
		fasi = quale
		durata = t + ancora
		if d != null:
			sotto = d
		_batte = 1.0
		TecnicheMorte.schizzo(fx, global_position, Vector3.DOWN, 22, 6.0)
		fx.bagliore(global_position, P[0], 3.0, 0.3)
		Suoni.qui("onda", global_position, -3.0, 0.55 + 0.10 * quale, 1)

	## La sua luce cade: un fascio rosso, il sangue che ci scende dentro, e spine dove tocca. Quello che ridà torna a chi porta la falce.
	func cade(a_chi: Entita, raggio: float) -> void:
		_batte = 1.0
		var giu := Dati.suolo(global_position.x, global_position.z)
		Tecniche.fascio(fx, global_position - Vector3(0, _misura * 0.5, 0), giu, P[0], Color(1.0, 0.20, 0.14), 0.70 + 0.32 * fasi, 0.65, 0.34 + 0.06 * fasi)          # velata: chi ci sta sotto si deve vedere
		for i in range(4 + 3 * fasi):
			var g := TAU * i / (4.0 + 3.0 * fasi) + randf() * 0.5
			var fuori := Vector3(sin(g), 0, cos(g)) * raggio * randf_range(0.35, 0.85)
			var q := Dati.suolo(giu.x + fuori.x, giu.z + fuori.z)
			fx._dopo(0.10 + randf() * 0.16, ViaSangue.spina.bind(fx, q, SU + fuori.normalized() * 0.3, randf_range(0.6, 1.1) + 0.2 * fasi, 0.10))
		fx.scintille(global_position, P[0], 8 + 5 * fasi, 2.0, 0.8, -14.0, 0.20)
		if Anime._vivo(a_chi) and Anime._vivo(sotto):
			fx._dopo(0.2, TecnicheMorte.goccia_torna.bind(fx, sotto.petto(), a_chi, TecnicheMorte.SANGUE))
		Suoni.qui("onda", giu, -9.0 + 2.0 * fasi, 0.72 + 0.06 * fasi, 0)

	func _vivi(dt: float) -> void:
		_dove = _posto()
		global_position = global_position.lerp(_dove + Vector3(0, 0.12 * sin(t * 1.7), 0), 1.0 - exp(-dt * 5.0))
		_batte = maxf(0.0, _batte - dt * 1.9)
		if not finisce:
			_piena = lerpf(_piena, [0.30, 0.58, 1.0][clampi(fasi, 1, 3) - 1], 1.0 - exp(-dt * 3.5))
			_misura = lerpf(_misura, [0.72, 0.92, 1.18][clampi(fasi, 1, 3) - 1], 1.0 - exp(-dt * 5.0))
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
		TecnicheMorte.schizzo(fx, global_position, Vector3.DOWN, 34, 7.0)
		Suoni.qui("catena", global_position, -5.0, 1.2, 0)
		_svanisci(m, 0.6)


## Quello che sta addosso a chi è protetto (i cristalli, le costole), e quando si rompe va in schegge.
class Guscio:
	extends Resta
	var chi: Entita
	var ritardo := 0.0                        # aspetta la regia della sua tecnica
	var _pezzi: Array = []                    # i nodi, ognuno rivolto in fuori
	var _chiuso := 0.0

	func _vivi(dt: float) -> void:
		if finisce or not _segui(chi, dt, 18.0):
			return
		visible = t >= ritardo
		if not visible:
			return
		_chiuso = minf(1.0, _chiuso + dt * 2.4)
		_gira(dt, 1.0 - pow(1.0 - _chiuso, 3.0))

	func _gira(_dt: float, _e: float) -> void:
		pass

	func scoppia(raggio: float, ms: float) -> void:
		if finisce:
			return
		finisce = true
		visible = true
		var qui := global_position + Vector3(0, 1.0, 0)
		fx._dopo(ms * 0.4, func() -> void: _in_schegge(qui, raggio))
		var fine := create_tween()
		fine.tween_interval(ms * 0.4 + 0.62)
		fine.tween_callback(queue_free)

	func _in_schegge(_qui: Vector3, _raggio: float) -> void:
		pass

	func _vola_via(mi: Node3D, quanto: float, alto := 0.0) -> void:
		var via := Vector3(mi.position.x, 0, mi.position.z).normalized()
		var giu := mi.position + via * quanto
		var terra := Dati.altezza(global_position.x + giu.x, global_position.z + giu.z) - global_position.y + 0.1
		var da := mi.position
		var gira := Vector3(randf_range(-7, 7), randf_range(-5, 5), randf_range(-7, 7))
		var era := mi.rotation
		mi.create_tween().tween_method(func(u: float) -> void:
			mi.position = Vector3(lerpf(da.x, giu.x, u), lerpf(da.y, terra, u * u) + sin(PI * u) * alto, lerpf(da.z, giu.z, u))
			mi.rotation = era + gira * u, 0.0, 1.0, 0.46).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## Sangue Freddo: ciuffi di sangue gelato attorno alla vita di chi ha bevuto, con le punte in fuori.
class Gelo:
	extends Guscio
	const TANTI := 8
	var m: ShaderMaterial

	func _ready() -> void:
		m = Anime._mat("fx_vetro", {"colore": P[0], "cuore": P[1], "buio": P[2], "copre": 0.94, "forza": 1.0})
		for i in range(TANTI):
			var n := Node3D.new()
			add_child(n)
			var mi := Anime._pezzo(Anime.forma("cristallo_%d" % (i % 3 + 1)), m, n, randf_range(0.72, 1.0) * (1.25 if i % 2 == 0 else 0.85))
			mi.rotation = Vector3(0, randf() * TAU, 0)
			n.set_meta("giro", TAU * i / TANTI)
			n.set_meta("alto", 0.62 + 0.42 * float(i % 3) / 2.0)
			_pezzi.append(n)
		fx.scintille(chi.petto(), P[1], 18, 3.5, 0.6, -2.0, 0.14)
		Suoni.qui("scudo", chi.global_position, -3.0, 1.35, 1)
		Suoni.qui("coccio_rompe", chi.global_position, -10.0, 1.9, 0)

	func _gira(dt: float, e: float) -> void:
		for n: Node3D in _pezzi:
			var a := float(n.get_meta("giro")) + dt * lerpf(3.0, 0.42, e)
			n.set_meta("giro", a)
			var fuori := Vector3(sin(a), 0, cos(a))
			var largo := lerpf(2.4, 0.86, e) * (1.35 if chi.sella > 0 else 1.0)
			n.position = fuori * largo + Vector3(0, float(n.get_meta("alto")) + 0.04 * sin(t * 1.8 + a * 2.0), 0)
			n.basis = Tecniche.base((fuori + SU * 0.55).normalized(), SU) * Basis.from_scale(Vector3.ONE * maxf(0.05, e))          # escono dal nulla crescendo, le punte in fuori e in su

	func _in_schegge(qui: Vector3, raggio: float) -> void:
		fx.bagliore(qui, P[1], 3.4, 0.2)
		fx.bagliore(qui, P[0], 5.0, 0.3)
		fx.scintille(qui, P[0], 36, 10.0, 0.6, -11.0, 0.16)
		fx.scintille(qui, P[1], 20, 8.0, 0.5, -9.0, 0.11)
		fx.scuoti(0.4)
		Suoni.qui("scudo_rompe", qui, 2.0, 1.15, 2)
		Suoni.qui("coccio_rompe", qui, -2.0, 1.6, 1)
		for n: Node3D in _pezzi:
			for j in range(2):                       # ognuno si spezza in tre
				var altra := Node3D.new()
				add_child(altra)
				altra.position = n.position + Vector3(randf_range(-0.2, 0.2), 0.3 - 0.4 * j, randf_range(-0.2, 0.2))
				altra.rotation = n.rotation + Vector3(randf(), randf(), randf()) * 0.8
				Anime._pezzo(Anime.forma("cristallo_%d" % (j + 1)), m, altra, 0.55)
				_vola_via(altra, raggio * randf_range(0.55, 1.0), 0.5)
			n.scale *= 0.8
			_vola_via(n, raggio * randf_range(0.8, 1.0), 0.7)
		create_tween().tween_method(func(v: float) -> void: m.set_shader_parameter("fase", v), 0.0, 1.0, 0.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)

	func _chiudi() -> void:
		_svanisci(m, 0.4)


# ====================================================================== bastoni d'ossa
## Fame Antica: le Fauci non si richiudono. Due file di zanne attorno a una buca che arde, aperte, e a ogni morso si serrano.
class Fauci:
	extends Resta
	var raggio := 4.5
	var _denti: Array = []                    # [perno, base, quanto tarda]
	var _m: ShaderMaterial
	var _morso := 9.0
	var _sale := 0.0
	var _fuoco := 0.0

	func _ready() -> void:
		_m = TecnicheMorte.osso_vivo(P[0], 0.0)
		var cam := get_viewport().get_camera_3d()
		rotation.y = atan2(cam.global_position.x - global_position.x, cam.global_position.z - global_position.z) + PI * 0.5 if cam != null else 0.0          # le due file ai lati di chi guarda: la bocca si vede aprirsi
		var r := raggio * 0.66
		for sgn: float in [-1.0, 1.0]:
			for i in range(8):
				var u := (i + 0.5) / 8.0 * 2.0 - 1.0
				var via := Vector3(sgn * sqrt(1.0 - u * u * 0.80), 0, u * 1.02)
				var dentro := -Vector3(sgn, 0, u * 0.35).normalized()
				var perno := Node3D.new()
				add_child(perno)
				var q := global_transform * (via * r)
				perno.position = via * r + Vector3(0, Dati.altezza(q.x, q.z) - global_position.y - 0.30, 0)
				var base := Basis(SU.cross(dentro).normalized(), SU, dentro)
				var alta := (2.5 - absf(u) * 0.75) * (1.0 if i % 2 == 0 else 0.66)          # zanne, non costole: grosse alla radice, una lunga e una corta
				TecnicheMorte.pezzo(perno, "costola", _m, Transform3D(Basis(Vector3.RIGHT, -0.30), Vector3.ZERO), Vector3(alta * 2.0, alta, alta * 1.5))
				_denti.append([perno, base, 0.018 * i, perno.position.y])
		fx.crepe(global_position, P[0], raggio * 0.8, 2.0)
		fx.lastre(global_position, r, 9, 0.9, 1.0, P[0])
		var luce := OmniLight3D.new()          # quello che arde là sotto rischiara le zanne da dentro (un alone, da lontano, era un disco)
		luce.light_color = P[0].lerp(Color.WHITE, 0.25)
		luce.light_energy = 1.6
		luce.omni_range = raggio * 1.5
		luce.position.y = 0.7
		add_child(luce)
		Suoni.qui("terra_ossa", global_position, -1.0, 0.7, 2)

	func morde(quanti: int) -> void:
		_morso = 0.0
		var c := global_position
		fx._dopo(0.06, func() -> void:
			TecnicheMorte.briciole(fx, c + Vector3(0, 0.9, 0), 2 + mini(quanti, 3), 4.5)
			fx.fiamme(c, P[0], 12 + 3 * mini(quanti, 5), raggio * 0.45, 2.2, 0.45)
			fx.scuoti(0.12 + 0.05 * mini(quanti, 5))
			Suoni.qui("ossa", c, -5.0 if quanti > 0 else -11.0, randf_range(0.62, 0.74), 1))

	func sputa() -> void:
		var c := global_position
		fx.fiamme(c, P[0], 30, 1.0, 4.4, 0.7)
		fx.bagliore(c + Vector3(0, 1.2, 0), P[1], 3.0, 0.24)
		TecnicheMorte.briciole(fx, c + Vector3(0, 1.4, 0), 6, 7.0)
		Suoni.qui("urlo_teschio", c, -5.0, 0.8, 1)
		Suoni.qui("terra_ossa", c, -3.0, 1.0, 1)

	func _vivi(dt: float) -> void:
		_morso += dt
		_sale = minf(1.0, _sale + dt * 5.0)
		_fuoco -= dt
		if _fuoco <= 0.0 and not finisce:
			_fuoco = 0.35
			fx.fiamme(global_position, P[0], 6, raggio * 0.42, 1.3, 0.6)
		# aperta, serrata in sei centesimi, ferma un attimo, e di nuovo aperta
		for q: Array in _denti:
			var x := _morso - float(q[2]) * 0.4
			var chiusa := smoothstep(0.0, 0.06, x) * (1.0 - smoothstep(0.16, 0.62, x))
			var k := lerpf(-0.16 + 0.07 * sin(t * 2.6 + float(q[2]) * 60.0), 0.92, chiusa)
			(q[0] as Node3D).basis = (q[1] as Basis) * Basis(Vector3.RIGHT, k)
			(q[0] as Node3D).position.y = float(q[3]) - 2.6 * (1.0 - smoothstep(0.0, 1.0, _sale))

	func _chiudi() -> void:
		morde(0)
		var tw := create_tween()
		tw.tween_interval(0.2)
		tw.tween_method(func(v: float) -> void: _m.set_shader_parameter("vita", v), 1.0, 0.0, 0.45)
		tw.tween_callback(queue_free)


## Dado Truccato: un dado d'osso grosso come una testa salta da un nemico all'altro, e su ognuno mostra il numero che ha fatto.
static func _tira_il_dado(fx: Effetti, s: Entita, d: Entita, m: Dictionary, P: Array) -> void:
	if d == null:
		return
	var n := Dado.new()
	n.fx = fx
	n.chi = s
	n.P = P
	n.tappe.append([0.43, d, 0])
	for q: Array in m.get("su", []):
		var e := _ent(fx, q[0])
		if e != null:
			n.tappe.append([float(q[1]) / 1000.0, e, int(q[2])])
	if n.tappe.size() > 1:
		fx.add_child(n)


class Dado:
	extends Node3D
	const LARGO := 0.95
	const FACCE := {6: Vector3(0, 1, 0), 5: Vector3(1, 0, 0), 2: Vector3(-1, 0, 0), 3: Vector3(0, 0, 1), 4: Vector3(0, 0, -1)}          # tools/effetti/anime.py
	var fx: Effetti
	var chi: Entita
	var P: Array
	var tappe: Array = []                     # [quando arriva, su chi, che numero fa]
	var t := 0.0
	var _i := 0
	var _dove := Vector3.ZERO                 # l'ultima fermata
	var _gira := Basis.IDENTITY
	var _asse := Vector3.RIGHT
	var _m: ShaderMaterial
	var _corpo: MeshInstance3D

	func _ready() -> void:
		_m = TecnicheMorte.osso_vivo(P[0], 5.0)
		_corpo = Anime._pezzo(Anime.forma("dado"), _m, self, LARGO)
		TecnicheDestriero._coda(fx, self, "", P[0], 20, 0.4, 0.34, 0.1, P[0].darkened(0.6))
		_dove = _posto(tappe[0][1])
		_gira = Basis.from_euler(Vector3(randf(), randf(), randf()) * TAU)
		visible = false

	func _posto(e: Variant) -> Vector3:
		return (e as Entita).petto() + Vector3(0, 0.55, 0) if Tecniche._vivo(e) else _dove

	## Il numero uscito guarda chi guarda.
	func _mostra(numero: int) -> Basis:
		var cam := get_viewport().get_camera_3d()
		var verso := (cam.global_position - global_position).normalized() if cam != null else SU
		var da: Vector3 = FACCE.get(numero, SU)
		var asse := da.cross(verso)
		return Basis(asse.normalized(), da.angle_to(verso)) if asse.length() > 0.01 else Basis.IDENTITY

	func _process(dt: float) -> void:
		t += dt
		if t < float(tappe[0][0]):
			return
		if not visible:
			visible = true
			global_position = _dove
			fx.bagliore(_dove, P[1], 1.8, 0.16)
		if _i >= tappe.size() - 1:
			return
		var parte := float(tappe[_i][0]) + (0.07 if _i > 0 else 0.0)
		var arriva := float(tappe[_i + 1][0])
		var numero := int(tappe[_i + 1][2])
		var meta := _posto(tappe[_i + 1][1])
		var u := clampf((t - parte) / maxf(0.06, arriva - parte), 0.0, 1.0)
		var lungo := _dove.distance_to(meta)
		global_position = _dove.lerp(meta, u) + SU * sin(PI * u) * (1.0 + 0.10 * lungo if lungo > 0.7 else 2.4)
		var giri := Basis(_asse, u * TAU * 1.5) * _gira
		_corpo.basis = giri.slerp(_mostra(numero), smoothstep(0.62, 1.0, u)).orthonormalized().scaled(Vector3.ONE * LARGO * (1.0 + 0.35 * smoothstep(0.8, 1.0, u)))
		if u >= 1.0:
			_batte(numero, meta)
			_i += 1
			_dove = meta
			_gira = _corpo.basis.orthonormalized()
			_asse = Vector3(randf_range(-1, 1), randf_range(-0.4, 0.4), randf_range(-1, 1)).normalized()
			if _i >= tappe.size() - 1:
				var fine := create_tween()          # l'ultimo si legge con calma, poi si sbriciola
				fine.tween_interval(0.45)
				fine.tween_method(func(v: float) -> void: _m.set_shader_parameter("vita", v), 1.0, 0.0, 0.3)
				fine.tween_interval(0.5)
				fine.tween_callback(queue_free)

	func _batte(numero: int, p: Vector3) -> void:
		fx.scintille(p, P[2], 6 + 2 * numero, 5.0 + 0.5 * numero, 0.4, -11.0, 0.12)
		fx.fiamme(p - Vector3(0, 0.6, 0), P[0], 3 * numero, 0.4, 1.0 + 0.2 * numero, 0.4)
		fx.bagliore(p, P[0], 0.9 + 0.35 * numero, 0.17)
		Suoni.qui("ossa", p, -7.0 + numero, 1.45 - 0.09 * numero, 1)
		if numero == 6:
			fx.scuoti(0.25)
			TecnicheMorte.briciole(fx, p, 4, 5.0)
			if Tecniche._vivo(chi):
				TecnicheMorte.raccoglie(fx, p, chi, P[0], 1.4)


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


## Osso Duro: la Gabbia resta attorno a chi è protetto, bassa, finché regge; quando si rompe le costole partono come frecce.
class Gabbia:
	extends Guscio
	const TANTE := 9
	var m: ShaderMaterial

	func _ready() -> void:
		m = TecnicheMorte.osso_vivo(P[0], 2.4)
		for i in range(TANTE):
			var n := Node3D.new()
			add_child(n)
			var alta := 1.55 if i % 2 == 0 else 1.2
			TecnicheMorte.pezzo(n, "costola", m, Transform3D.IDENTITY, Vector3(alta * 1.35, alta * 1.08, alta * 1.15))
			n.set_meta("giro", TAU * i / TANTE)
			_pezzi.append(n)
		Suoni.qui("gabbia", chi.global_position, -6.0, 1.15, 1)

	func _gira(dt: float, e: float) -> void:
		for n: Node3D in _pezzi:
			var a := float(n.get_meta("giro")) + dt * lerpf(2.4, 0.30, e)
			n.set_meta("giro", a)
			var fuori := Vector3(sin(a), 0, cos(a))
			n.position = fuori * lerpf(2.2, 0.98, e) * (1.35 if chi.sella > 0 else 1.0) + Vector3(0, lerpf(-1.4, -0.14, e), 0)
			n.basis = Basis(SU.cross(-fuori).normalized(), SU, -fuori) * Basis(Vector3.RIGHT, lerpf(-0.6, 0.10, e))

	func _in_schegge(qui: Vector3, raggio: float) -> void:
		fx.bagliore(qui, P[0], 4.0, 0.24)
		fx.fiamme(global_position, P[0], 26, 1.2, 2.6, 0.6)
		fx.scintille(qui, P[2], 30, 10.0, 0.6, -12.0, 0.15)
		fx.scuoti(0.4)
		TecnicheMorte.briciole(fx, qui, 9, 8.0)
		Suoni.qui("scudo_rompe", qui, 0.0, 0.85, 2)
		Suoni.qui("ossa", qui, 0.0, 0.9, 2)
		for n: Node3D in _pezzi:
			_vola_via(n, raggio * randf_range(0.8, 1.0), 0.9)
		var tw := create_tween()
		tw.tween_interval(0.22)
		tw.tween_method(func(v: float) -> void: m.set_shader_parameter("vita", v), 1.0, 0.0, 0.32)

	func _chiudi() -> void:
		var tw := create_tween()
		tw.tween_method(func(v: float) -> void: m.set_shader_parameter("vita", v), 1.0, 0.0, 0.35)
		tw.tween_callback(queue_free)
