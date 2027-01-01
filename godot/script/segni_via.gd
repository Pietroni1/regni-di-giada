class_name SegniVia
extends RefCounted
## I segni che le Vie lasciano sui nemici, finché durano (messaggio `marchi` col suo `ti`): le scariche della Statica, le frecce piantate, il filo
## d'anime. E quello che chi segue la Via della Messe vede da sé: il collo che si accende a chi è maturo.

const SU := Vector3.UP


## Mette, cambia o toglie (n = 0) il segno di `chi` su `e`. ms: quanto dura.
static func metti(fx: Effetti, chi: Entita, e: Entita, tipo: String, n: int, ms: float) -> void:
	var nome := "segno_%s_%d" % [tipo, chi.id if chi != null else 0]
	var c := e.get_node_or_null(nome) as Node3D
	if n <= 0 or e.morto:
		if c != null:
			c.name = nome + "_via"
			c.queue_free()
		return
	if c == null:
		match tipo:
			"statica": c = Statica.new()
			"frecce": c = ViaArco.Addosso.new()
			"filo":
				c = Filo.new()
				(c as Filo).chi = chi
			_: return
		c.name = nome
		if "fx" in c:
			c.set("fx", fx)
		e.add_child(c)
	if c is ViaArco.Addosso:
		(c as ViaArco.Addosso).quante(n, e.alta(), e.raggio)
	c.set_meta("fine", Gesti.ora() + int(ms))
	var mio: WeakRef = weakref(c)              # (il nemico può sparire prima: una funzione che tiene il nodo si lamenterebbe)
	e.get_tree().create_timer(ms / 1000.0 + 0.05).timeout.connect(func() -> void:
		var q := mio.get_ref() as Node3D
		if q != null and Gesti.ora() >= int(q.get_meta("fine", 0)) - 30:
			q.queue_free())


## La Statica: ogni poco una scarica gli corre addosso, dal petto a terra o attorno alla testa.
class Statica:
	extends Node3D
	var fx: Effetti
	var _t := 0.0

	func _process(dt: float) -> void:
		_t -= dt
		if _t > 0.0 or fx == null:
			return
		_t = randf_range(0.16, 0.42)
		var e := get_parent() as Entita
		if e == null or e.morto:
			return
		var h := e.alta()
		var p := e.global_position
		var a := randf() * TAU
		var r := maxf(0.35, e.raggio * 0.75)
		var da := p + Vector3(cos(a) * r, h * randf_range(0.5, 0.95), sin(a) * r)
		var b := a + randf_range(0.8, 2.2)
		var fin := p + Vector3(cos(b) * r * 1.15, h * randf_range(0.05, 0.6), sin(b) * r * 1.15)
		TecnicheDestriero._arco_elettrico(fx, da, fin, ViaLama.CUORE, ViaLama.AZZURRO, 0.13, 0.026, 0.38, 1)
		if randf() < 0.35:
			fx.scintille(fin, ViaLama.BIANCO, 3, 3.0, 0.25, -8.0, 0.09)


## Il filo d'anime: una corda di luce fra il nemico e chi l'ha legato, che pende e respira; lungo il filo corrono i teschietti di quello che gli si porta via.
class Filo:
	extends Node3D
	const N := 30
	var chi: Entita
	var fx: Effetti
	var _mm := MultiMesh.new()
	var _corda := MultiMeshInstance3D.new()
	var _anime: Array[MeshInstance3D] = []
	var _t := randf() * 5.0
	var _nato := 0.0

	func _ready() -> void:
		var cm := CylinderMesh.new()
		cm.top_radius = 0.030
		cm.bottom_radius = 0.030
		cm.height = 1.0
		cm.radial_segments = 5
		cm.rings = 0
		_mm.transform_format = MultiMesh.TRANSFORM_3D
		_mm.mesh = cm
		_mm.instance_count = N
		var mi := _corda
		mi.multimesh = _mm
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(0.07, 0.30, 0.10, 0.92)           # un tendine scuro: le anime che ci corrono sopra si devono vedere
		mi.material_override = m
		mi.top_level = true
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(Vector3(-45, -12, -45), Vector3(90, 24, 90))
		add_child(mi)
		var om := TecnicheMorte.osso_vivo(TecnicheMorte.VERDE, 3.2, 0.85)
		for i in range(2):
			var a := TecnicheMorte.pezzo(self, "teschio_rado", om, Transform3D.IDENTITY, Vector3.ONE * 0.85)
			a.top_level = true
			a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_anime.append(a)

	func _punto(a: Vector3, b: Vector3, u: float, cala: float) -> Vector3:
		var lato := (b - a).cross(Vector3.UP).normalized()
		return a.lerp(b, u) - Vector3.UP * sin(u * PI) * cala + lato * sin(u * 9.0 - _t * 3.5) * 0.10 * sin(u * PI)

	func _process(dt: float) -> void:
		_t += dt
		_nato += dt
		var e := get_parent() as Entita
		if e == null or not Tecniche._vivo(chi) or chi.morto:
			visible = false
			return
		visible = true
		var a := e.petto()
		var b := chi.petto() + Vector3(0, 0.15, 0)
		var lungo := a.distance_to(b)
		var cala := clampf(lungo * 0.10, 0.1, 1.3) * (1.0 + 0.18 * sin(_t * 1.7))
		var fin := clampf(_nato / 0.25, 0.0, 1.0)
		_corda.global_position = a                       # i tratti si contano da qui, sennò il motore la crede lontana e non la disegna
		var prima := _punto(a, b, 0.0, cala)
		for i in range(N):
			var p := _punto(a, b, fin * (i + 1.0) / N, cala)
			var d := p - prima
			_mm.set_instance_transform(i, Transform3D(Tecniche.base(d if d.length() > 0.001 else Vector3.UP) * Basis.from_scale(Vector3(1.0 + 0.5 * sin(i * 0.8 - _t * 7.0), d.length() * 1.06, 1.0)), (p + prima) * 0.5 - a))
			prima = p
		for i in range(_anime.size()):
			var u := fposmod(_t * 0.45 + i / float(_anime.size()), 1.0)
			var p := _punto(a, b, u, cala)
			var avanti := (_punto(a, b, minf(1.0, u + 0.03), cala) - p)
			_anime[i].visible = fin >= 1.0 and u > 0.05 and u < 0.95
			if avanti.length() > 0.001:
				_anime[i].global_transform = Transform3D(Basis.looking_at(-avanti, Vector3.UP) * Basis.from_scale(Vector3.ONE * 0.85), p)


## Chi è maturo: una lama di falce rossa gli pende sopra la testa, dondola e cola. Dice che la Decapitazione lo uccide.
class Maturo:
	extends Node3D
	var _t := randf() * 3.0
	var _nato := 0.0
	var _lama := Node3D.new()

	func _ready() -> void:
		var e := get_parent() as Entita
		var h := e.alta()
		var k := clampf(h * 0.36, 0.62, 1.9)
		position = Vector3(0, h + k * 0.55, 0)
		add_child(_lama)
		var m := Tecniche.mat(Color(0.95, 0.03, 0.02), Color(1.0, 0.50, 0.22), 0.92, 1.8, 4.0)
		m.set_shader_parameter("fase", 0.25)
		# la punta guarda in giù, verso il collo
		var st: Array = Tecniche.Forme.falce_curva(Vector2(-0.62, 0.30), Vector2(-0.30, 0.62), Vector2(0.42, 0.55), Vector2(0.55, -0.42), 0.27, 0.05, 0, 0.05, 24)
		Tecniche.Forme.lama_curva(st, m, _lama)
		Tecniche.vesti(_lama, m)
		_lama.scale = Vector3.ONE * k
		var g := Equip.particelle(self, 5, 0.17 * k, 0.75, Color(0.95, 0.05, 0.03), Color(0.4, 0.0, 0.0), 0.95)
		g.material_override = Afflizioni.mat_goccia()
		g.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		g.emission_sphere_radius = 0.22 * k
		g.gravity = Vector3(0, -7, 0)
		g.direction = Vector3.DOWN

	func _process(dt: float) -> void:
		_t += dt
		_nato += dt
		_lama.rotation = Vector3(0.0, _t * 1.5, 0.22 * sin(_t * 2.6))
		_lama.position.y = 0.09 * sin(_t * 3.1)
		scale = Vector3.ONE * clampf(_nato * 5.0, 0.05, 1.0)


## Da chiamare ogni tanto: accende il collo ai nemici vicini sotto `soglia` (% di vita), lo spegne agli altri. soglia 0 = nessuno.
## `grossi`: la soglia per élite e boss (di suo è la stessa: shared/segreti.js, Occhio del Boia). Chi sta in un Covone Grande è maturo prima.
static func maturi(ents: Dictionary, me: Entita, soglia_di_tutti: float, grossi := 0.0) -> void:
	for q in ents.values():
		var e := q as Entita
		if e == null or not is_instance_valid(e) or e.tipo != "m":
			continue
		var soglia := soglia_di_tutti
		if soglia > 0.0:
			if e.info.has("po"):                 # ha la Postura: élite, boss, fantocci
				soglia = maxf(soglia, grossi)
			var nel: Array = e.get_meta("covone", [])
			if not nel.is_empty() and Gesti.ora() < int(nel[1]):
				soglia = maxf(soglia, float(nel[0]))
		var c := e.get_node_or_null("maturo")
		var si: bool = soglia > 0.0 and not e.morto and e.hp > 0.0 and e.hp / maxf(1.0, e.mhp) * 100.0 <= soglia and e.global_position.distance_to(me.global_position) < 34.0 \
				and not Dati.MOBS.get(String(e.info.get("ty", "")), {}).get("stone", false)
		if si and c == null:
			c = Maturo.new()
			c.name = "maturo"
			e.add_child(c)
		elif not si and c != null:
			c.name = "maturo_via"
			c.queue_free()
