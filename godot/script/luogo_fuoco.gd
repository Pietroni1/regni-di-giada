extends RefCounted
## I fuochi per riposare, scolpiti (Blocco 36; tools/effetti/luogo_fuoco.py e luogo_vecchi.py). Il falò lo mette l'entità del server (`Fuoco.falo`); qui c'è chi ci sta attorno.
## `pietre`: da lontano tre massi, da vicino tre vecchi con la coperta sulle spalle. Uno racconta (il cappello di paglia gliel'ha messo qualcuno), una ride piano con le mani aperte alla fiamma, uno dorme:
## e se ci si siede vicino, dopo un po' apre un occhio, guarda chi è, e torna a far finta di niente. Davanti a ognuno c'è una ciotola di tè, che fuma.

const LUME := Color(1.0, 0.64, 0.30)
const VECCHI := {
	"vecchi": {"colore": Color(0.455, 0.415, 0.385), "rupe": Color(0.30, 0.285, 0.285), "altro": Color(0.60, 0.42, 0.20), "muschio": 0.62, "licheni": 0.65, "colature": 0.55, "crepe": 0.40, "grana": 0.7,
		"fiamma": Vector4(0.0, 0.75, 4.55, 8.6), "fiamma_colore": Color(0.80, 0.52, 0.25), "fiamma_giorno": 0.35},
	"vecchi_occhio": {"colore": Color(0.62, 0.58, 0.52), "altro": Color(0.42, 0.22, 0.06), "altro_metallo": 0.0, "altro_ruvido": 0.12, "lucida": 0.9, "muschio": 0.0, "colature": 0.0, "crepe": 0.0,
		"fiamma": Vector4(0.0, -1.0, 4.0, 8.6), "fiamma_colore": Color(1.0, 0.55, 0.25), "fiamma_giorno": 0.35},
}


static func costruisci(n: Node3D, _s: Node3D, l: Dictionary) -> void:
	Fuoco.forme()
	if String(l.get("variante", "")) == "barca":
		_barca(n)
		return
	_vecchi(n, l)
	# le cose di chi si è fermato
	_panca(n, Vector3(-2.6, 0, 1.2))
	Scolpiti.crea("fuoco_fagotto", n, Vector3(1.35, 0, 2.75), 2.45, 1.0, {}, 90.0)
	_ramo(n, Vector3(3.35, 0, 1.05), 2.75)
	Scolpiti.crea("fuoco_cuccuma", n, Vector3(0.42, 0, -1.42), 1.9, 1.0, {}, 90.0)
	vapore(n, Vector3(0.42, 0, -1.42) + Scolpiti.punti("fuoco_cuccuma", "becco")[0].rotated(Vector3.UP, 1.9), 1.0)


## Il fuoco del barcaiolo, che non c'è: c'è la sua barca in secca con la prua d'airone, un fianco sfondato, la rete ad asciugare all'albero come una vela, e un nido d'anatra a prua (per questo
## non l'ha più mossa). Il cappello è appeso alla poppa, i pesci sono sugli stecchi, e la tazza è ancora calda.
static func _barca(n: Node3D) -> void:
	var b := Scolpiti.crea("fuoco_barca", n, Vector3(3.4, 0, 2.6), 0.6, 1.0, {}, 210.0)
	appendi(b, Scolpiti.punti("fuoco_barca", "punta")[0])
	var c := Scolpiti.crea("fuoco_cappello", b, Scolpiti.punti("fuoco_barca", "cappello")[0] + Vector3(0, -0.13, 0), 0.0, 1.0, {}, 120.0)
	c.rotation = Vector3(-0.30, 1.1, 0.24)
	Luoghi._posatoio(n, b.transform * Scolpiti.punti("fuoco_barca", "posatoi")[0])
	_panca(n, Vector3(-2.6, 0, 1.2))
	Scolpiti.crea("fuoco_spiedi", n, Vector3.ZERO, -2.75, 1.0, {}, 90.0)
	Scolpiti.crea("fuoco_fagotto", n, Vector3(-1.1, 0, -3.3), 0.35, 1.0, {}, 90.0)
	Scolpiti.crea("fuoco_cuccuma", n, Vector3(0.95, 0, -1.12), 2.5, 1.0, {}, 90.0)
	vapore(n, Vector3(0.95, 0, -1.12) + Scolpiti.punti("fuoco_cuccuma", "becco")[0].rotated(Vector3.UP, 2.5), 1.0)
	Scolpiti.crea("fuoco_tazza", n, Vector3(-1.62, 0, 1.72), 0.8, 1.0, {}, 70.0)
	vapore(n, Vector3(-1.62, 0.20, 1.72), 0.7)


## Il tronco per sedersi, di traverso al fuoco.
static func _panca(n: Node3D, dove: Vector3) -> void:
	Scolpiti.crea("fuoco_panca", n, dove, atan2(dove.x, dove.z), 1.0, {}, 110.0)


## Il ramo storto con la lanterna che dondola dal gancio, e la sua luce.
static func _ramo(n: Node3D, dove: Vector3, giro: float) -> void:
	var r := Scolpiti.crea("fuoco_ramo", n, dove, giro, 1.0, {}, 130.0)
	appendi(r, Scolpiti.punti("fuoco_ramo", "punta")[0])


static func appendi(a: Node3D, dove: Vector3, forza := 2.4) -> void:
	var d := Dondola.new()
	d.position = dove
	d.fase = dove.x * 3.0 + a.position.x
	a.add_child(d)
	Scolpiti.crea("fuoco_lanterna", d, Vector3.ZERO, 0.0, 1.0, {}, 130.0)
	Edifici.luce_notte(Vector3(0, -0.45, 0), LUME, forza, 6.0, d)


static func _vecchi(n: Node3D, l: Dictionary) -> void:
	Scolpiti.unisci("luogo_vecchi", {"vecchi_dorme": "vecchi", "vecchi_racconta": "vecchi", "vecchi_nonna": "vecchi", "vecchi_palpebra": "vecchi", "vecchi_occhio": "vecchi_occhio"}, VECCHI)
	var quali: Array[String] = ["vecchi_dorme", "vecchi_racconta", "vecchi_nonna"]
	var j := 0
	for u in l.urti:                                             # stanno dove il server ha messo le tre pietre
		if float(u.r) < 0.7 or j > 2 or (absf(float(u.x)) < 0.01 and absf(float(u.z)) < 0.01):
			continue
		var dove := Vector3(float(u.x), 0, float(u.z))
		var al_fuoco := (-dove).normalized()
		var v := Scolpiti.crea(quali[j], n, dove, atan2(al_fuoco.x, al_fuoco.z), 1.0, {}, 210.0)
		var di_lato: float = [0.34, -0.30, 0.36][j]
		var t := dove + al_fuoco * 1.42 + al_fuoco.cross(Vector3.UP) * di_lato
		Scolpiti.crea("fuoco_tazza", n, t, j * 2.1, 1.0, {}, 70.0)
		vapore(n, t + Vector3(0.0, 0.20, 0.0), 0.7)
		match quali[j]:
			"vecchi_racconta":
				var c := Scolpiti.crea("fuoco_cappello", v, Scolpiti.punti("vecchi_racconta")[0] + Vector3(0.05, -0.085, -0.02), 0.6, 1.15, {}, 120.0)
				c.rotation = Vector3(0.10, 0.6, -0.17)
			"vecchi_dorme":
				var o := Occhio.new()
				o.position = Scolpiti.punti("vecchi_dorme", "fiamme")[0]
				o.basis = Basis.from_euler(Vector3(deg_to_rad(32.0), 0, 0))          # il capo chino di TESTA_DORME
				v.add_child(o)
				o.vecchio = v
				o.occhio = Scolpiti.crea("vecchi_occhio", o, Vector3.ZERO, 0.0, 1.0, {}, 40.0)
				o.palpebra = Scolpiti.crea("vecchi_palpebra", o, Vector3.ZERO, 0.0, 1.0, {}, 40.0)
				Luoghi._posatoio(n, dove + Vector3(0, 2.28, 0) + al_fuoco * 0.45)
		j += 1


## Un filo di vapore: quattro sbuffi che salgono di due spanne e spariscono.
static func vapore(n: Node3D, dove: Vector3, taglia := 1.0) -> void:
	var p := GPUParticles3D.new()
	p.amount = 6
	p.lifetime = 2.6
	p.preprocess = 2.6
	p.position = dove
	p.visibility_aabb = AABB(Vector3(-0.6, -0.2, -0.6), Vector3(1.2, 1.6, 1.2))
	p.visibility_range_end = 26.0
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.03 * taglia
	pm.direction = Vector3(0.15, 1, 0.05)
	pm.spread = 10.0
	pm.initial_velocity_min = 0.16
	pm.initial_velocity_max = 0.26
	pm.gravity = Vector3(0.03, 0.02, 0.01)
	pm.angle_max = 360.0
	pm.angular_velocity_min = -30.0
	pm.angular_velocity_max = 30.0
	pm.scale_min = 0.7 * taglia
	pm.scale_max = 1.1 * taglia
	var cs := Curve.new()
	cs.add_point(Vector2(0, 0.35))
	cs.add_point(Vector2(1, 1.6))
	var ct := CurveTexture.new()
	ct.curve = cs
	pm.scale_curve = ct
	var gr := Gradient.new()
	gr.set_color(0, Color(0.74, 0.70, 0.66, 0.0))
	gr.add_point(0.25, Color(0.74, 0.70, 0.66, 0.26))
	gr.set_color(gr.get_point_count() - 1, Color(0.74, 0.72, 0.70, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = gr
	pm.color_ramp = gt
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.22, 0.22)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = Equip.sbuffo()
	q.material = m
	p.draw_pass_1 = q
	n.add_child(p)


## Quel che pende da un gancio e il vento lo muove appena.
class Dondola extends Node3D:
	var fase := 0.0
	var quanto := 0.075
	var _t := 0.0

	func _process(dt: float) -> void:
		_t += dt
		rotation = Vector3(sin(_t * 1.35 + fase) * quanto, 0.0, sin(_t * 1.05 + fase * 1.7) * quanto * 0.8)


## L'occhio di quello che dorme. Lo apre su chi gli si ferma vicino, lo segue, e poi lo richiude; russa (il petto sale e scende di un dito) finché crede che non lo si guardi.
class Occhio extends Node3D:
	const VICINO := 5.2
	var vecchio: Node3D
	var occhio: Node3D
	var palpebra: Node3D
	var _apre := 0.0          # 0 chiuso, 1 aperto
	var _sveglio := 0.0       # quanto resta ancora aperto
	var _pazienza := 1.4      # quanto deve stargli vicino uno perché apra
	var _t := 0.0
	var _guarda := Vector2.ZERO

	func _process(dt: float) -> void:
		var chi := Tenebra.chi
		if chi == Vector3.INF or global_position.distance_squared_to(chi) > 900.0:
			return
		_t += dt
		var vicino := global_position.distance_to(chi) < VICINO
		if _sveglio > 0.0:
			_sveglio -= dt
			if _sveglio <= 0.0 or not vicino:
				_sveglio = 0.0
				_pazienza = randf_range(7.0, 13.0)
		elif vicino:
			_pazienza -= dt
			if _pazienza <= 0.0:
				_sveglio = randf_range(3.2, 5.0)
		var meta := 1.0 if _sveglio > 0.0 else 0.0
		_apre = move_toward(_apre, meta, dt * (1.6 if meta > 0.0 else 3.4))
		palpebra.rotation.x = -1.25 * smoothstep(0.0, 1.0, _apre)
		if _apre > 0.02:                                         # l'iride segue chi gioca, fin dove può
			var v := (global_transform.basis.inverse() * (chi + Vector3(0, 1.5, 0) - global_position)).normalized()
			_guarda = _guarda.lerp(Vector2(clampf(-asin(clampf(v.y, -1.0, 1.0)), -0.45, 0.45), clampf(atan2(v.x, maxf(v.z, 0.05)), -0.6, 0.6)), 1.0 - exp(-7.0 * dt))
			occhio.rotation = Vector3(_guarda.x, _guarda.y, 0)
		var fiato := sin(_t * 1.15) * (1.0 - 0.8 * _apre)
		vecchio.scale = Vector3(1.0 + 0.003 * fiato, 1.0 + 0.0055 * fiato, 1.0 + 0.007 * fiato)
