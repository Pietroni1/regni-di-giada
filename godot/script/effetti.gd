class_name Effetti
extends Node3D
## Effetti a vista delle tecniche. Mattoni riusabili (onda, fendente, saetta, colonna, crepe, talismani, spirale, bagliore,
## scintille, proiettile, lampo) composti in base al campo `fx` della tecnica e al suo ruolo; le quattro Tecniche Supreme
## hanno una regia propria (tecniche.gd, `Tecniche.suprema`).

const SH_LINGUA := preload("res://shader/fx_lingua.gdshader")
const SH_FAVILLA := preload("res://shader/fx_favilla.gdshader")
const SH_FENDENTE := preload("res://shader/fx_fendente.gdshader")
const SH_FULMINE := preload("res://shader/fx_fulmine.gdshader")
const SH_COLONNA := preload("res://shader/fx_colonna.gdshader")
const SH_SCIA := preload("res://shader/fx_scia.gdshader")
const SH_CREPE := preload("res://shader/fx_crepe.gdshader")
const SH_FORMA := preload("res://shader/fx_forma.gdshader")
const SH_OMBRA := preload("res://shader/fx_ombra.gdshader")
const SH_CUPOLA := preload("res://shader/fx_cupola.gdshader")
const SH_SPIRALE := preload("res://shader/fx_spirale.gdshader")

## Gradi di padronanza di una tecnica in base al suo livello: l'effetto a vista cresce a ogni grado.
const GRADI := [[20, "Perfetta"], [15, "Maestra"], [10, "Esperta"], [5, "Affinata"], [1, "Appresa"]]
const ORO_PERFETTO := Color(1.0, 0.82, 0.32)

var tremore := 0.0          # letto dalla visuale (Gioco)
var _proiettili: Array = []


func _dopo(sec: float, f: Callable) -> void:
	get_tree().create_timer(maxf(0.01, sec)).timeout.connect(f)


func _anima(m: ShaderMaterial, durata: float, nodo: Node) -> void:
	var t := create_tween()
	t.tween_method(func(v: float) -> void: m.set_shader_parameter("fase", v), 0.0, 1.0, durata)
	t.tween_callback(nodo.queue_free)


func _piano(shader: Shader, colore: Color, durata: float, lato: float, extra := {}) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = Vector2(lato, lato)
	mi.mesh = p
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("colore", colore)
	for k in extra:
		m.set_shader_parameter(k, extra[k])
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_anima(m, durata, mi)
	return mi


# ------------------------------------------------------------------ mattoni
## Onda d'urto sul terreno: una cresta che si alza e si rompe (`Tecniche.onda`; era un anello piatto).
func anello(pos: Vector3, colore: Color, raggio: float, durata := 0.5, spessore := 0.16) -> void:
	Tecniche.onda(self, pos, Vector3.UP, colore, colore.lightened(0.45), minf(0.4, raggio * 0.2), raggio, durata, spessore * 0.5)


## Mezzaluna di un colpo di lama in un punto qualsiasi. yaw = direzione del colpo, inclina = piega del piano.
func taglio(pos: Vector3, yaw: float, colore: Color, raggio := 2.8, arco := 2.6, durata := 0.28, inclina := 0.0, bianco := 1.0) -> void:
	var mi := _piano(SH_FENDENTE, colore, durata, raggio * 2.0, {"arco": arco, "bianco": bianco})
	mi.position = pos
	mi.rotation = Vector3(0, yaw + PI, 0)
	mi.rotate_object_local(Vector3(0, 0, 1), inclina)
	# un secondo arco più sottile e chiaro, appena dopo: dà spessore al colpo
	var mi2 := _piano(SH_FENDENTE, colore.lightened(0.55 * bianco), durata * 0.8, raggio * 2.12, {"arco": arco * 0.9, "interno": 0.86, "bianco": bianco})
	mi2.transform = mi.transform


func fendente(da: Entita, colore: Color, raggio := 2.8, arco := 2.6, durata := 0.28, inclina := 0.0, alza := 1.2) -> void:
	taglio(da.global_position + Vector3(0, alza, 0), da.r, colore, raggio, arco, durata, inclina)


## Saetta dal cielo su un punto.
func fulmine(pos: Vector3, colore: Color, altezza := 16.0, larghezza := 5.0, durata := 0.4, luce := true) -> void:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(larghezza, altezza)
	mi.mesh = q
	var m := ShaderMaterial.new()
	m.shader = SH_FULMINE
	m.set_shader_parameter("colore", colore)
	m.set_shader_parameter("seme", randf() * 50.0)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = pos + Vector3(0, altezza * 0.5, 0)
	add_child(mi)
	_anima(m, durata, mi)
	if luce:
		lampo(pos + Vector3(0, 1.5, 0), colore, 7.0, 12.0, durata)
	bagliore(pos + Vector3(0, 0.6, 0), colore.lightened(0.2), larghezza * 0.6, durata * 0.8)
	anello(pos, colore, larghezza * 0.55, 0.4)
	crepe(pos, colore, larghezza * 0.45, 1.6)
	scintille(pos + Vector3(0, 0.4, 0), colore, 22, 8.0, 0.55)


## Colonna di luce che sale da un punto.
func colonna(pos: Vector3, colore: Color, raggio := 1.2, altezza := 7.0, durata := 0.9) -> void:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = raggio * 0.85
	c.bottom_radius = raggio
	c.height = altezza
	c.cap_top = false
	c.cap_bottom = false
	c.radial_segments = 20
	mi.mesh = c
	var m := ShaderMaterial.new()
	m.shader = SH_COLONNA
	m.set_shader_parameter("colore", colore)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = pos + Vector3(0, altezza * 0.5, 0)
	add_child(mi)
	_anima(m, durata, mi)


## Crepe incandescenti che restano a terra per un momento.
func crepe(pos: Vector3, colore: Color, raggio: float, durata := 2.2) -> void:
	var mi := _piano(SH_CREPE, colore, durata, raggio * 2.0, {"seme": randf() * 40.0})
	mi.position = pos + Vector3(0, 0.09, 0)
	mi.rotation.y = randf() * TAU


## Talismani di carta che si levano in cerchio e bruciano (era un cerchio di rune disegnato a terra).
func rune(pos: Vector3, colore: Color, raggio: float, durata := 1.0) -> void:
	Talismani.leva(self, pos, colore, raggio, durata)


## Macchia di luce che si gonfia e svanisce (impatti, cariche).
func bagliore(pos: Vector3, colore: Color, grande := 2.0, durata := 0.3) -> void:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	mi.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = Equip.alone()
	m.albedo_color = Color(colore.r, colore.g, colore.b, 0.5)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.no_depth_test = false
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = pos
	mi.scale = Vector3.ONE * grande * 0.35
	add_child(mi)
	var t := create_tween().set_parallel()
	t.tween_property(mi, "scale", Vector3.ONE * grande, durata).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.tween_property(m, "albedo_color:a", 0.0, durata).set_ease(Tween.EASE_IN)
	t.chain().tween_callback(mi.queue_free)


## Le particelle di base. NASCONO SPENTE: chi le chiede le regola e poi le accende (`emitting = true`). Accese da subito, la prima manciata partirebbe
## all'istante, prima di avere velocità e direzione, e di uno scoppio (`explosiveness` alta) se ne vedrebbero due o tre, ferme (dicembre: era così ovunque).
func _particelle(pos: Vector3, colore: Color, quante: int, durata: float, grandezza: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(grandezza, grandezza)
	p.mesh = q
	p.material_override = Equip.mat_particella(grandezza)
	p.amount = quante
	p.lifetime = durata
	p.scale_amount_min = 0.45
	p.scale_amount_max = 1.5
	var sf := Gradient.new()
	sf.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	sf.colors = PackedColorArray([Color(minf(1.0, colore.r + 0.5), minf(1.0, colore.g + 0.5), minf(1.0, colore.b + 0.5), 1.0), Color(colore.r, colore.g, colore.b, 0.95), Color(colore.r, colore.g, colore.b, 0.0)])
	p.color_ramp = sf
	p.position = pos
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emitting = false
	add_child(p)
	return p


static var _mat_lingua: ShaderMaterial = null
static var _mat_favilla: ShaderMaterial = null

static func mat_lingua() -> ShaderMaterial:
	if _mat_lingua == null:
		_mat_lingua = ShaderMaterial.new()
		_mat_lingua.shader = SH_LINGUA
	return _mat_lingua


static func mat_favilla() -> ShaderMaterial:
	if _mat_favilla == null:
		_mat_favilla = ShaderMaterial.new()
		_mat_favilla.shader = SH_FAVILLA
	return _mat_favilla


## Scintille che schizzano da un punto: strisce sottili lungo la loro corsa (quelle lente, che stanno a mezz'aria, sono puntini di luce).
func scintille(pos: Vector3, colore: Color, quante := 16, velocita := 5.0, durata := 0.5, gravita := -12.0, grandezza := 0.22) -> void:
	var p := _particelle(pos, colore, quante, durata, grandezza)
	if velocita >= 3.0:
		var q := p.mesh as QuadMesh
		q.size = Vector2(clampf(grandezza * 0.6, 0.06, 0.15), 1.0)
		p.scale_amount_min = clampf(velocita * 0.028, 0.14, 0.3)
		p.scale_amount_max = clampf(velocita * 0.075, 0.3, 0.85)
		p.particle_flag_align_y = true
		p.material_override = mat_favilla()
	p.one_shot = true
	p.explosiveness = 0.95
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = velocita * 0.35
	p.initial_velocity_max = velocita
	p.damping_min = velocita * 0.6
	p.damping_max = velocita * 1.2
	p.gravity = Vector3(0, gravita, 0)
	p.emitting = true
	_dopo(durata + 0.3, p.queue_free)


static var _striscia: ArrayMesh = null

## La striscia di fx_spirale: due nastri di 72 passi, la forma la dà il vertice.
static func _nastro_doppio() -> ArrayMesh:
	if _striscia == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in range(2):
			for i in range(73):
				for l in range(2):
					st.set_color(Color(k, 0, 0))
					st.set_uv(Vector2(i / 72.0, l))
					st.add_vertex(Vector3(cos(i * 0.2), i / 72.0, sin(i * 0.2)))
				if i > 0:
					var o := (k * 73 + i) * 2
					for q in [o - 2, o - 1, o, o - 1, o + 1, o]:
						st.add_index(q)
		_striscia = st.commit()
	return _striscia


## Doppia spirale di luce che sale attorno a un punto (cure, aure, cariche): due nastri; con `tex` sono petali o stelle portati dal vortice.
func spirale(pos: Vector3, colore: Color, raggio := 1.0, altezza := 3.0, durata := 1.0, giri := 2.5, tex := "", dim := 0.2, add := true) -> void:
	if tex == "":
		var mi := MeshInstance3D.new()
		mi.mesh = _nastro_doppio()
		var m := ShaderMaterial.new()
		m.shader = SH_SPIRALE
		for k: Array in [["colore", colore], ["raggio", raggio], ["altezza", altezza], ["giri", giri], ["largo", 0.045 + 0.03 * raggio]]:
			m.set_shader_parameter(k[0], k[1])
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(Vector3(-raggio, 0, -raggio) * 1.2, Vector3(raggio * 2.4, altezza * 1.2, raggio * 2.4))
		mi.position = pos
		mi.rotation.y = randf() * TAU
		add_child(mi)
		_anima(m, durata * 1.5, mi)
		return
	for k in range(2):
		var perno := Node3D.new()
		perno.position = pos
		perno.rotation.y = k * PI
		add_child(perno)
		var p := _pezzi(Vector3(raggio, 0, 0), tex, colore, 22, 0.55, Vector2(dim, dim), add)
		remove_child(p)
		perno.add_child(p)
		p.local_coords = false
		p.gravity = Vector3.ZERO
		p.initial_velocity_max = 0.1
		p.emitting = true
		var t := create_tween().set_parallel()
		t.tween_property(perno, "rotation:y", k * PI + TAU * giri, durata)
		t.tween_property(perno, "position:y", pos.y + altezza, durata)
		t.tween_property(p, "position:x", raggio * 0.35, durata)
		t.chain().tween_callback(p.set_emitting.bind(false))
		_dopo(durata + 0.7, perno.queue_free)


## Polvere e sassi sollevati da un colpo a terra.
func polvere(pos: Vector3, raggio: float, quante := 20) -> void:
	fumo(pos + Vector3(0, 0.7, 0), Color(0.66, 0.58, 0.46), maxi(5, quante / 2), raggio * 0.55, 0.9, 1.3, 0.3)
	scintille(pos + Vector3(0, 0.3, 0), Color(0.45, 0.38, 0.28), quante, 9.0, 0.8, -20.0, 0.16)


## Lampo di luce che si spegne.
func lampo(pos: Vector3, colore: Color, energia := 5.0, raggio := 10.0, durata := 0.3) -> void:
	var l := OmniLight3D.new()
	l.light_color = colore
	l.light_energy = energia * 0.4
	l.omni_range = raggio
	l.position = pos
	add_child(l)
	var t := create_tween()
	t.tween_property(l, "light_energy", 0.0, durata)
	t.tween_callback(l.queue_free)


## Striscia luminosa fra due punti (scatti, frecce che trapassano).
func scia(da: Vector3, a: Vector3, colore: Color, larghezza := 1.0, durata := 0.35) -> void:
	var d := a - da
	var lung := d.length()
	if lung < 0.2:
		return
	var mi := _piano(SH_SCIA, colore, durata, 1.0)
	mi.scale = Vector3(larghezza, 1.0, lung)
	mi.position = (da + a) * 0.5 + Vector3(0, 0.9, 0)
	mi.rotation.y = atan2(d.x, d.z) + PI


## Goccia di luce che vola verso un bersaglio con la sua coda; all'arrivo chiama `fine`.
func proiettile(da: Vector3, verso, colore: Color, velocita := 28.0, raggio := 0.22, fine := Callable(), luce := true) -> void:
	var nodo := Node3D.new()
	nodo.position = da
	add_child(nodo)
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = raggio
	s.height = raggio * 3.6
	s.radial_segments = 20
	s.rings = 10
	mi.mesh = s
	var m := Tecniche.mat(colore, colore.lightened(0.65), 0.8, 1.7, 1.1 / raggio)
	m.set_shader_parameter("fase", 0.3)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nodo.add_child(mi)
	var meta: Vector3 = (verso as Entita).petto() if verso is Entita else verso
	if (meta - da).length() > 0.05:
		nodo.basis = Tecniche.base(meta - da, Vector3.UP)
	Tecniche.coda_luce(nodo, colore, colore.lightened(0.6), raggio * 11.0, raggio * 2.1, raggio * 0.4)
	if luce:
		var l := OmniLight3D.new()
		l.light_color = colore
		l.light_energy = 2.0
		l.omni_range = 5.0
		nodo.add_child(l)
	_proiettili.append({"n": nodo, "verso": verso, "v": velocita, "c": colore, "fine": fine, "t": 0.0, "r": raggio})


func _process(dt: float) -> void:
	tremore = maxf(0.0, tremore - dt * 2.2)
	for i in range(_proiettili.size() - 1, -1, -1):
		var p: Dictionary = _proiettili[i]
		var n: Node3D = p.n
		var meta: Vector3
		if p.verso is Entita:
			if not is_instance_valid(p.verso):
				n.queue_free()
				_proiettili.remove_at(i)
				continue
			meta = (p.verso as Entita).petto()
		else:
			meta = p.verso
		var d := meta - n.position
		var passo: float = float(p.v) * dt
		p.t += dt
		if d.length() <= passo or p.t > 3.0:
			if not p.has("dardo"):
				scintille(meta, p.c, 16, 6.0, 0.4)
				bagliore(meta, (p.c as Color).lightened(0.4), float(p.r) * 9.0, 0.25)
			if (p.fine as Callable).is_valid():
				(p.fine as Callable).call()
			n.queue_free()
			_proiettili.remove_at(i)
		else:
			n.position += d.normalized() * passo
			if not p.has("dardo") and d.length() > 0.2:
				n.basis = Tecniche.base(d, Vector3.UP)
			if p.has("dardo") and p.verso is Entita and d.length() > 0.2:
				n.look_at(meta, Vector3.UP if absf(d.normalized().y) < 0.98 else Vector3.RIGHT)


func scuoti(forza: float) -> void:
	tremore = maxf(tremore, forza)


## Grado (0-4) per un livello di abilità: 1-4 Appresa, 5 Affinata, 10 Esperta, 15 Maestra, 20 Perfetta.
static func grado(livello: int) -> int:
	return 4 if livello >= 20 else (3 if livello >= 15 else (2 if livello >= 10 else (1 if livello >= 5 else 0)))


static func nome_grado(livello: int) -> String:
	for g in GRADI:
		if livello >= int(g[0]):
			return String(g[1])
	return "Appresa"


## Rende più saturo il colore di una tecnica: molti sono pastello e, sommati alla luce, diventerebbero bianchi.
func vivo(c: Color) -> Color:
	return Color.from_hsv(c.h, clampf(c.s * 1.7 + 0.2, 0.0, 0.95), c.v)


# ------------------------------------------------------------------ mattoni dei temi
## Texture piccole generate da codice per le particelle: stella a quattro punte, petalo/penna.
static var _tex: Dictionary = {}
static var _mat_p: Dictionary = {}
const F_MIRINO := 0
const F_LOTO := 1
const F_COSTELLAZIONE := 2
const F_SIGILLO := 3
const F_PALMO := 4
const F_VENTO := 5
const F_STELLA := 6


static func _texture(nome: String) -> Texture2D:
	if _tex.has(nome):
		return _tex[nome]
	var n := 32
	var im := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in range(n):
		for x in range(n):
			var u := (x + 0.5) / n * 2.0 - 1.0
			var v := (y + 0.5) / n * 2.0 - 1.0
			var a := 0.0
			if nome == "stella":
				a = clampf(1.0 - (pow(absf(u), 0.5) + pow(absf(v), 0.5)), 0.0, 1.0) * 2.2
				a += clampf(1.0 - Vector2(u, v).length() * 2.4, 0.0, 1.0)
			else:
				# petalo / penna: foglia appuntita lungo y
				var w := 0.78 * pow(sin(PI * (v * 0.5 + 0.5)), 0.85)
				a = clampf((w - absf(u)) * 7.0, 0.0, 1.0) * (0.75 + 0.25 * (1.0 - absf(u)))
			im.set_pixel(x, y, Color(1, 1, 1, clampf(a, 0.0, 1.0)))
	var t := ImageTexture.create_from_image(im)
	_tex[nome] = t
	return t


static func _mat_sasso() -> Material:
	return RocceRotte.materiale(Color.BLACK, true)


static func _materiale(tex: String, add: bool) -> StandardMaterial3D:
	var k := tex + ("+" if add else "-")
	if _mat_p.has(k):
		return _mat_p[k]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if add:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = _texture(tex) if tex != "" else Equip.alone()
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.billboard_keep_scale = not add          # vedi Equip.mat_fumo: le particelle non ancora nate non si devono vedere
	_mat_p[k] = m
	return m


## Particelle con una texture a scelta (stella, petalo) e una grandezza non quadrata (penne). add = luminose o opache.
func _pezzi(pos: Vector3, tex: String, colore: Color, quante: int, durata: float, dim: Vector2, add := true) -> CPUParticles3D:
	if tex == "" and add:
		return _particelle(pos, colore, quante, durata, dim.x)
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = dim
	p.mesh = q
	p.material_override = _materiale(tex, add)
	p.amount = quante
	p.lifetime = durata
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.4
	var sf := Gradient.new()
	sf.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	sf.colors = PackedColorArray([Color(colore.r, colore.g, colore.b, 0.0), Color(colore.r, colore.g, colore.b, 0.95), Color(colore.r, colore.g, colore.b, 0.0)])
	p.color_ramp = sf
	p.position = pos
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emitting = false
	add_child(p)
	return p


## Segno luminoso di un tema (vedi fx_forma.gdshader). pos è il centro; per default giace a terra.
func forma(pos: Vector3, tipo: int, colore: Color, c2: Color, raggio: float, durata := 1.0, alza := 0.1) -> MeshInstance3D:
	var mi := _piano(SH_FORMA, colore, durata, raggio * 2.0, {"colore2": c2, "forma": tipo, "seme": randf() * 20.0})
	mi.position = pos + Vector3(0, alza, 0)
	mi.rotation.y = randf() * TAU
	return mi


## Pezzi di roccia (cubetti scuri) lanciati in aria da un colpo a terra.
func schegge(pos: Vector3, quante := 14, velocita := 7.0) -> void:
	var p := CPUParticles3D.new()
	p.mesh = RocceRotte.sasso(randi())
	p.material_override = RocceRotte.materiale()
	p.amount = quante
	p.lifetime = 0.9
	p.one_shot = true
	p.explosiveness = 1.0
	p.direction = Vector3.UP
	p.spread = 70.0
	p.initial_velocity_min = velocita * 0.5
	p.initial_velocity_max = velocita
	p.gravity = Vector3(0, -20, 0)
	p.scale_amount_min = 0.09
	p.scale_amount_max = 0.34
	p.angular_velocity_min = -300.0
	p.angular_velocity_max = 300.0
	p.position = pos
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	p.emitting = true
	_dopo(1.4, p.queue_free)


## Lastre di roccia che spuntano dal suolo in cerchio attorno a un punto, restano e poi rientrano. `vene`: il colore che arde nelle
## crepe e si spegne (nero = pietra e basta).
func lastre(centro: Vector3, raggio: float, quante := 8, alt := 1.8, durata := 1.0, vene := Color.BLACK) -> void:
	for i in range(quante):
		var a := TAU * i / quante + randf() * 0.4
		var d := raggio * (0.55 + 0.4 * randf())
		var base := Dati.suolo(centro.x + cos(a) * d, centro.z + sin(a) * d)
		_lastra(base, PI * 0.5 - a, alt * (0.6 + 0.8 * randf()), randf_range(0.6, 1.05), deg_to_rad(randf_range(12.0, 28.0)), durata, 0.03 * i, vene)


func _lastra(base: Vector3, yaw: float, h: float, larg: float, inclina: float, durata: float, ritardo: float, vene := Color.BLACK) -> void:
	var perno := Node3D.new()
	perno.position = base - Vector3(0, 0.1 + h * 1.05, 0)
	perno.rotation = Vector3(inclina, yaw, randf_range(-0.10, 0.10))
	add_child(perno)
	# la grande e, quasi sempre, una scheggia più bassa appoggiata al fianco
	for q in range(2 if randf() < 0.75 else 1):
		var mi := MeshInstance3D.new()
		mi.mesh = RocceRotte.lastra(randi())
		mi.material_override = RocceRotte.materiale(vene)
		mi.scale = Vector3(larg, h, larg * randf_range(0.42, 0.62)) * (1.0 if q == 0 else randf_range(0.42, 0.62))
		if q == 1:
			var lato := -1.0 if randf() < 0.5 else 1.0
			mi.position = Vector3(lato * larg * 0.52, 0, randf_range(0.0, 0.22) * larg)
			mi.rotation = Vector3(randf_range(-0.05, 0.2), randf_range(-0.5, 0.5), -lato * randf_range(0.10, 0.30))
		mi.set_instance_shader_parameter("seme", randf())
		perno.add_child(mi)
		if vene != Color.BLACK:
			mi.set_instance_shader_parameter("acceso", 1.6)
			var f := mi.create_tween()
			f.tween_method(func(x: float) -> void: mi.set_instance_shader_parameter("acceso", x), 1.6, 0.0, ritardo + 0.2 + durata).set_ease(Tween.EASE_IN)
	var t := create_tween()
	t.tween_interval(ritardo)
	t.tween_property(perno, "position:y", base.y - 0.1, 0.15).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	t.tween_interval(durata)
	t.tween_property(perno, "position:y", base.y - 0.1 - h * 1.05, 0.45).set_ease(Tween.EASE_IN)
	t.tween_callback(perno.queue_free)


## Una fila di lastre che sale lungo il percorso da un punto a un altro (onda di roccia).
func lastre_linea(da: Vector3, a: Vector3, quante := 6, durata := 0.8, vene := Color.BLACK) -> void:
	var d := a - da
	var lung := d.length()
	if lung < 1.0:
		return
	var yaw := atan2(d.x, d.z)
	for i in range(quante):
		var f := (i + 0.7) / quante
		var lato := randf_range(-0.5, 0.5)
		var p := da + d * f + Vector3(d.z, 0, -d.x).normalized() * lato
		_lastra(Dati.suolo(p.x, p.z), yaw + randf_range(-0.4, 0.4), randf_range(0.8, 1.6), randf_range(0.5, 0.9), deg_to_rad(randf_range(10.0, 25.0)), durata, 0.05 * i, vene)


## Nube di fumo che sale da un punto: scura, non additiva. raggio = estensione a terra.
func fumo(pos: Vector3, colore: Color, quante := 10, raggio := 0.8, durata := 1.0, grandezza := 1.2, sale := 0.8) -> void:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(grandezza, grandezza)
	p.mesh = q
	p.material_override = Equip.mat_fumo()
	p.amount = quante
	p.lifetime = durata
	p.one_shot = true
	p.explosiveness = 0.85
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.5
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = maxf(raggio, 0.05)
	p.direction = Vector3.UP
	p.spread = 60.0
	p.initial_velocity_min = 0.2
	p.initial_velocity_max = 1.1
	p.gravity = Vector3(0, sale, 0)
	p.damping_min = 0.5
	p.damping_max = 1.0
	p.preprocess = 0.07      # senza, nei primi due fotogrammi le particelle non ancora partite si vedono come una macchia nera
	var sf := Gradient.new()
	sf.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
	sf.colors = PackedColorArray([Color(colore.r, colore.g, colore.b, 0.0), Color(colore.r, colore.g, colore.b, 0.75), Color(colore.r, colore.g, colore.b, 0.0)])
	p.color_ramp = sf
	p.position = pos
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	p.emitting = true
	_dopo(durata + 0.4, p.queue_free)


## Un colpo grosso che arriva a terra (boss, élite, trappole; la terra che si spacca la fa AvvisoTerra): la polvere corre in fuori dall'orlo, bassa, e qualche sasso schizza.
func schianto_polvere(pos: Vector3, raggio: float, piccolo := false) -> void:
	var p := CPUParticles3D.new()
	p.emitting = false
	var q := QuadMesh.new()
	q.size = Vector2.ONE * clampf(1.1 + raggio * 0.09, 1.2, 2.3)
	p.mesh = q
	p.material_override = Equip.mat_fumo()
	p.amount = clampi(int(7.0 + raggio * (1.0 if piccolo else 1.9)), 8, 30)
	p.lifetime = 1.0
	p.one_shot = true
	p.explosiveness = 0.95
	p.scale_amount_min = 0.55
	p.scale_amount_max = 1.35
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_radius = raggio * 0.95
	p.emission_ring_inner_radius = raggio * 0.45
	p.emission_ring_height = 0.2
	p.direction = Vector3.UP
	p.spread = 40.0
	p.initial_velocity_min = 0.5
	p.initial_velocity_max = 1.7
	p.gravity = Vector3(0, -0.4, 0)
	p.radial_accel_min = 3.0
	p.radial_accel_max = 7.0
	p.damping_min = 2.0
	p.damping_max = 4.0
	p.preprocess = 0.05
	var terra := Color(0.52, 0.46, 0.38)
	var sf := Gradient.new()
	sf.offsets = PackedFloat32Array([0.0, 0.18, 1.0])
	sf.colors = PackedColorArray([Color(terra, 0.0), Color(terra, 0.55 if piccolo else 0.7), Color(terra, 0.0)])
	p.color_ramp = sf
	p.position = pos + Vector3(0, 0.55, 0)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	p.emitting = true
	_dopo(1.4, p.queue_free)
	if not piccolo:
		scintille(pos + Vector3(0, 0.3, 0), Color(1.0, 0.45, 0.12), clampi(int(raggio * 2.0), 8, 24), 8.0, 0.7, -16.0, 0.15)


## I rinforzi di un boss: soldati, bestie e serpi si tirano su dalla terra smossa; spiriti e gente velata escono da una nuvola di fumo.
func sorge(e: Entita) -> void:
	var p := e.global_position
	var fra := randf() * 0.24
	if String(Dati.MOBS.get(String(e.info.get("ty", "")), {}).get("model", "")) in ["shade", "lantern", "bandit", "bandit_archer"]:
		e.esce(false, fra)
		fumo(p + Vector3(0, 0.9, 0), Color(0.17, 0.16, 0.23), 14, 0.7, 1.0 + fra, 1.6, 0.5)
		return
	e.esce(true, fra)
	var largo := maxf(0.7, e.raggio)
	for q: float in [0.0, 0.26]:
		_dopo(fra + q, func() -> void:
			polvere(p, largo, 7)
			schegge(p + Vector3(0, 0.1, 0), 5, 4.0 + 2.0 * q))
	Suoni.qui("terra", p, -5.0, randf_range(0.95, 1.25), 1)


## Quello che un obelisco si lascia scappare quando si crepa: balza fuori dalla pietra e atterra lì attorno.
func balza_fuori(e: Entita, da: Entita) -> void:
	var arrivo := e.global_position
	var fra := 0.52 + randf() * 0.2
	e.r = atan2(e.x - da.x, e.z - da.z)
	e.scatta(Vector2(da.x, da.z), fra, 1.5 + randf() * 0.7)
	schegge(Vector3(da.x, Dati.altezza(da.x, da.z) + 1.3, da.z), 6, 6.0)
	_dopo(fra, polvere.bind(arrivo, maxf(0.7, e.raggio), 8))


## Anello di nube a terra (veleno, velo d'ombra): fumo che si allarga sul suolo.
func nube(pos: Vector3, raggio: float, durata := 1.4, colore := Color(0.3, 0.1, 0.4), veleno := Color(0.4, 0.9, 0.2)) -> void:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.3, 1.3)
	p.mesh = q
	p.material_override = Equip.mat_fumo()
	p.amount = clampi(int(raggio * 5.0), 8, 28)
	p.lifetime = durata
	p.one_shot = true
	p.explosiveness = 0.7
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_radius = raggio * 0.75
	p.emission_ring_inner_radius = 0.0
	p.emission_ring_height = 0.2
	p.direction = Vector3.UP
	p.spread = 20.0
	p.initial_velocity_min = 0.1
	p.initial_velocity_max = 0.6
	p.gravity = Vector3(0, 0.25, 0)
	p.scale_amount_min = 0.8
	p.scale_amount_max = 1.8
	p.preprocess = 0.07
	var sf := Gradient.new()
	sf.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	sf.colors = PackedColorArray([Color(colore.r, colore.g, colore.b, 0.0), Color(colore.r, colore.g, colore.b, 0.7), Color(colore.r, colore.g, colore.b, 0.0)])
	p.color_ramp = sf
	p.position = pos + Vector3(0, 0.65, 0)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	p.emitting = true
	_dopo(durata + 0.4, p.queue_free)
	# il veleno: bollicine luminose che affiorano dalla nube
	var b := _particelle(pos + Vector3(0, 0.2, 0), veleno, clampi(int(raggio * 3.0), 6, 16), durata, 0.2)
	b.one_shot = true
	b.explosiveness = 0.4
	b.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	b.emission_sphere_radius = raggio * 0.7
	b.direction = Vector3.UP
	b.spread = 30.0
	b.initial_velocity_min = 0.3
	b.initial_velocity_max = 1.0
	b.gravity = Vector3(0, 0.4, 0)
	b.emitting = true
	_dopo(durata + 0.4, b.queue_free)


## Gocce di veleno che schizzano e ricadono.
func gocce(pos: Vector3, colore: Color, quante := 10) -> void:
	scintille(pos, colore, quante, 4.5, 0.7, -14.0, 0.16)


## Taglio sottile d'ombra: mezzaluna scura con il bordo acido (vedi fx_ombra.gdshader).
func taglio_ombra(pos: Vector3, yaw: float, acido: Color, scuro: Color, raggio := 2.6, arco := 2.2, durata := 0.4, inclina := 0.0) -> void:
	var mi := _piano(SH_OMBRA, acido, durata, raggio * 2.0, {"colore2": scuro, "arco": arco, "interno": 0.5})
	# il taglio passa per il punto dato: il centro del disco sta dietro, lungo la direzione del colpo
	mi.position = pos - Vector3(sin(yaw), 0, cos(yaw)) * raggio * 0.85
	mi.rotation = Vector3(0, yaw + PI, 0)
	mi.rotate_object_local(Vector3(0, 0, 1), inclina)
	# bordo acido che brilla (additivo) sopra al corpo scuro
	var mi2 := _piano(SH_FENDENTE, acido, durata * 0.9, raggio * 2.04, {"arco": arco, "interno": 0.84, "bianco": 0.0})
	mi2.transform = mi.transform


## Lama di luce obliqua dal cielo a un punto: due piani incrociati lungo l'asse, così si vede da ogni lato.
func raggio_luce(da: Vector3, a: Vector3, colore: Color, larghezza := 1.0, durata := 0.35) -> void:
	var d := a - da
	var lung := d.length()
	if lung < 0.3:
		return
	var base := Basis.looking_at(d.normalized(), Vector3.UP if absf(d.normalized().y) < 0.95 else Vector3.RIGHT)
	for k in range(2):
		var mi := _piano(SH_SCIA, colore, durata, 1.0)
		var b := base.rotated(base.z, k * PI * 0.5)
		mi.transform = Transform3D(b * Basis.from_scale(Vector3(larghezza, 1.0, lung)), (da + a) * 0.5)
	bagliore(a + Vector3(0, 0.4, 0), colore.lightened(0.3), larghezza * 2.2, durata * 0.8)


## Cupola di protezione attorno a un punto (scudi).
func cupola(pos: Vector3, raggio: float, colore: Color, c2: Color, durata := 1.6) -> void:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = raggio
	s.height = raggio * 2.0
	s.radial_segments = 24
	s.rings = 12
	mi.mesh = s
	var m := ShaderMaterial.new()
	m.shader = SH_CUPOLA
	m.set_shader_parameter("colore", colore)
	m.set_shader_parameter("colore2", c2)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = pos + Vector3(0, raggio * 0.55, 0)
	add_child(mi)
	_anima(m, durata, mi)


## Petali o piume che volteggiano. sale > 0: salgono (cure, luce); sale < 0: cadono (penne).
func petali(pos: Vector3, colore: Color, quante := 16, raggio := 1.0, durata := 1.4, sale := 0.6, dim := Vector2(0.16, 0.26), add := false, c2 := Color(0, 0, 0, 0)) -> void:
	var p := _pezzi(pos, "petalo", colore, quante, durata, dim, add)
	p.one_shot = true
	p.explosiveness = 0.6
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = maxf(raggio, 0.05)
	p.direction = Vector3.UP
	p.spread = 120.0
	p.initial_velocity_min = 0.4
	p.initial_velocity_max = 2.2
	p.gravity = Vector3(0, sale * 2.0, 0)
	p.damping_min = 0.6
	p.damping_max = 1.4
	p.angle_min = 0.0
	p.angle_max = 360.0
	p.angular_velocity_min = -180.0
	p.angular_velocity_max = 180.0
	p.preprocess = 0.07
	if c2.a > 0.0:
		var ini := Gradient.new()
		ini.colors = PackedColorArray([colore, c2])
		p.color_initial_ramp = ini
	p.emitting = true
	_dopo(durata + 0.5, p.queue_free)


## Stelle a quattro punte che schizzano (o, con sale > 0, salgono lente).
func stelle(pos: Vector3, colore: Color, quante := 12, velocita := 3.0, durata := 0.9, sale := 0.0, grandezza := 0.28) -> void:
	var p := _pezzi(pos, "stella", colore, quante, durata, Vector2(grandezza, grandezza), true)
	p.one_shot = true
	p.explosiveness = 0.9
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = velocita * 0.3
	p.initial_velocity_max = velocita
	p.damping_min = velocita * 0.5
	p.damping_max = velocita
	p.gravity = Vector3(0, sale, 0)
	p.angle_min = 0.0
	p.angle_max = 90.0
	p.emitting = true
	_dopo(durata + 0.4, p.queue_free)


## Da dove parte ciò che una figura lancia: la sua arma com'è adesso, o `sennò`.
func _mano(da: Entita, senno: Vector3) -> Vector3:
	var p := da.corpo.da_dove() if da.corpo != null else Vector3.INF
	return p if p != Vector3.INF and p.distance_to(senno) < 4.0 else senno


## Il tiro di un attacco normale: una freccia, o una scheggia di luce (di chi gioca o di un mostro). Parte fra `fra` secondi e segue il
## bersaglio; ritorna quanto ci mette ad arrivare.
func tiro(da: Entita, su: Entita, magico: bool, fra: float) -> float:
	var volo := clampf(da.petto().distance_to(su.petto()) / (30.0 if magico else 52.0), 0.06, 0.6)
	var colore := Color(0.96, 0.93, 0.8)
	if da.tipo == "m":
		colore = vivo(Dati.colore(Dati.MOBS.get(String(da.info.get("ty", "")), {}).get("color", 0xffffff))) if magico else Color(0.78, 0.66, 0.5)
	elif magico:
		colore = PALETTE.astrale[1]
	var chi := da.get_instance_id()
	var bersaglio := su.get_instance_id()
	_dopo(fra, func() -> void:
		var a: Entita = instance_from_id(chi) as Entita if is_instance_id_valid(chi) else null
		var b: Entita = instance_from_id(bersaglio) as Entita if is_instance_id_valid(bersaglio) else null
		if a == null or b == null or not a.is_inside_tree() or not b.is_inside_tree():
			return
		var mano := _mano(a, a.petto() + Vector3(sin(a.r), 0.25, cos(a.r)) * 0.55)
		if magico:
			Tecniche._scheggia_vola(self, mano, b.petto(), colore, Color.WHITE, 0.62, 30.0)
			bagliore(mano, colore, 0.9, 0.12)
		else:
			dardo(mano, b, colore, 52.0, "freccia"))
	return volo


## Pioggia di stelle che cade da un'area sopra un punto (buff del Mistico, Suprema).
func pioggia_stelle(centro: Vector3, raggio: float, durata := 1.4, quante := 26, colore := Color(1.0, 0.9, 0.5)) -> void:
	var p := _pezzi(centro + Vector3(0, 6.0, 0), "stella", colore, quante, 1.0, Vector2(0.5, 0.5), true)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(raggio, 0.2, raggio)
	p.direction = Vector3.DOWN
	p.spread = 6.0
	p.initial_velocity_min = 4.0
	p.initial_velocity_max = 7.0
	p.gravity = Vector3(0, -3.0, 0)
	p.angle_min = 0.0
	p.angle_max = 90.0
	p.local_coords = false
	p.emitting = true
	_dopo(durata, p.set_emitting.bind(false))
	_dopo(durata + 1.4, p.queue_free)


## Come cambia colore una lingua di fuoco (o di chi): nasce chiara, prende il suo colore, si spegne scura.
static func _brace(colore: Color) -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.12, 0.5, 1.0])
	var chiaro := colore.lerp(Color(1.0, 0.95, 0.7), 0.35)
	g.colors = PackedColorArray([Color(chiaro.r, chiaro.g, chiaro.b, 0.0), Color(chiaro.r, chiaro.g, chiaro.b, 1.0), Color(colore.r, colore.g, colore.b, 0.95),
			Color(colore.r * 0.7, colore.g * 0.45, colore.b * 0.45, 0.0)])
	return g


## Fiamme che salgono. raggio > 0 in anello attorno al punto.
func fiamme(pos: Vector3, colore: Color, quante := 18, raggio := 0.4, altezza := 2.0, durata := 0.7) -> void:
	var p := _particelle(pos, colore, quante, durata, 0.55)
	(p.mesh as QuadMesh).size = Vector2(0.62, 1.05) * clampf(0.55 + altezza * 0.22, 0.6, 1.5)
	p.material_override = mat_lingua()
	p.color_ramp = _brace(colore)
	p.angle_max = 180.0                      # non gira: è il seme della lingua
	p.scale_amount_min = 0.55
	p.scale_amount_max = 1.25
	p.one_shot = true
	p.explosiveness = 0.5
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_radius = maxf(raggio, 0.05)
	p.emission_ring_inner_radius = raggio * 0.5
	p.emission_ring_height = 0.1
	p.direction = Vector3.UP
	p.spread = 14.0
	p.initial_velocity_min = altezza * 0.5
	p.initial_velocity_max = altezza * 1.1
	p.gravity = Vector3(0, altezza * 0.5, 0)
	p.damping_min = 1.0
	p.damping_max = 2.0
	p.emitting = true
	_dopo(durata + 0.4, p.queue_free)


## Scia d'aria: striscia chiara e sottile a mezz'altezza (frecce, raffiche).
func scia_aria(da: Vector3, a: Vector3, colore: Color, larghezza := 0.5, durata := 0.4) -> void:
	scia(da + Vector3(0, 0.6, 0), a + Vector3(0, 0.6, 0), colore, larghezza, durata)


## Impronta di un punto d'arrivo o di partenza: fumo d'ombra fitto che sale da una nube bassa.
func sbuffo_ombra(pos: Vector3, c: Dictionary, grande := 1.0) -> void:
	fumo(pos + Vector3(0, 0.9, 0), c.c2, 14, 0.7 * grande, 1.0, 1.5 * grande, 0.4)
	nube(pos, 1.6 * grande, 1.0, c.c2, c.colore)
	scintille(pos + Vector3(0, 1.0, 0), c.colore, 12, 3.4, 0.6, 1.5, 0.14)


# ------------------------------------------------------------------ temi per classe e Via
## Ogni classe ha un aspetto proprio, usato da tutte le sue tecniche; le Vie lo variano:
##   Lama: base = acciaio (fendenti netti, scintille di metallo), Fulmine = saette, Montagna = roccia (lastre, crepe, polvere);
##   Ombra: base e Pugnali = ombra e veleno (fumo viola, tagli scuri col bordo acido, gocce, copie), Arco = vento e penne;
##   Monaco: base e Ferro = fiamma del chi (pugni di fuoco, impronte di palmo, onde calde), Loto = fiori di loto e petali;
##   Mistico: base e Tempesta = astrale (stelle, costellazioni, lance di luce, vento stellato), Benedizione = luce di giada.
## Palette: [colore principale, secondario, terzo].
const PALETTE := {
	"acciaio": [Color(0.72, 0.82, 0.96), Color(1.0, 0.7, 0.25), Color(0.6, 0.66, 0.78)],
	"fulmine": [Color(0.3, 0.7, 1.0), Color(0.85, 0.95, 1.0), Color(0.62, 0.4, 1.0)],
	"roccia": [Color(0.85, 0.62, 0.25), Color(0.55, 0.5, 0.45), Color(1.0, 0.45, 0.15)],
	"ombra": [Color(0.55, 1.0, 0.15), Color(0.38, 0.14, 0.55), Color(0.7, 0.3, 1.0)],
	"vento": [Color(1.0, 0.76, 0.25), Color(0.96, 0.93, 0.8), Color(0.7, 0.95, 0.9)],
	"fiamma": [Color(1.0, 0.36, 0.04), Color(1.0, 0.68, 0.18), Color(1.0, 0.2, 0.03)],
	"loto": [Color(1.0, 0.45, 0.72), Color(1.0, 0.93, 0.96), Color(0.25, 0.9, 0.7)],
	"astrale": [Color(0.36, 0.26, 1.0), Color(1.0, 0.86, 0.45), Color(0.3, 0.8, 1.0)],
	"giada": [Color(0.25, 0.95, 0.5), Color(1.0, 0.88, 0.4), Color(0.7, 1.0, 0.8)],
}


## Il tema di una tecnica: dalla Via, altrimenti dalla classe; "neutro" per le cavalcature e le tecniche senza classe.
static func tema_di(sk: Dictionary) -> String:
	match String(sk.get("via", "")):
		"fulmine": return "fulmine"
		"montagna": return "roccia"
		"pugnali": return "ombra"
		"arco": return "vento"
		"ferro": return "fiamma"
		"loto": return "loto"
		"tempesta": return "astrale"
		"benedizione": return "giada"
	match String(sk.get("cls", "")):
		"lama": return "acciaio"
		"ombra": return "ombra"
		"monaco": return "fiamma"
		"mistico": return "astrale"
	return "neutro"


## I tre colori di una tecnica: quelli della sua Via (o della classe), sennò il suo; al grado Perfetto virano verso l'oro.
func _tinte(sk: Dictionary, g: int) -> Array:
	var pal: Array = PALETTE.get(tema_di(sk), [])
	if pal.is_empty():
		var suo := vivo(Dati.colore(sk.get("color", 0xffffff)))
		return [suo.lerp(ORO_PERFETTO, 0.55) if g == 4 else suo, Color.WHITE, Color.WHITE]
	return [(pal[0] as Color).lerp(ORO_PERFETTO, 0.35) if g == 4 else pal[0], pal[1], pal[2]]


## Le tinte delle copie (copia.gd) per una tecnica: [corpo, contorno, quanto è d'ombra]. Il corpo tiene il colore puro della Via: mescolato con l'oro
## del grado Perfetta diventava grigio; l'oro sta nel contorno.
func _tinte_copia(sk: Dictionary, m: Dictionary) -> Array:
	var t := _tinte(sk, 0)
	if tema_di(sk) == "ombra":
		return [t[1], t[2], 1.0]
	var c: Color = t[0]
	return [Color.from_hsv(c.h, maxf(c.s, 0.72), minf(c.v, 0.95)), ORO_PERFETTO.lightened(0.25) if grado(int(m.get("l", 1))) == 4 else t[1], 0.0]


const SCATTO := 0.22                # quanto dura la corsa di uno scatto a piedi (tools/gesti/LEGGIMI.md: i gesti ci contano)
const SCATTO_SELLA := 0.28
const BALZI := {"calcio_volante": [0.26, 0.24, 2.4], "ala_vento": [0.26, 0.12, 1.1]}          # quanto dura, metri di altezza per metro di strada, al più

## Uno scatto si vede: chi scatta (che è già all'arrivo) ci corre dal punto di partenza, o svanisce e ricompare se è un teletrasporto, e si lascia
## dietro le proprie immagini. m: fx, fz la partenza, tx, tz l'arrivo, tp 1 se svanisce; aspetta: fra quanto comincia la regia della tecnica.
func scatto(s: Entita, sk: Dictionary, m: Dictionary, aspetta: float) -> void:
	var da := Vector2(float(m.fx), float(m.fz))
	var strada := da.distance_to(Vector2(float(m.tx), float(m.tz)))
	if strada < 0.8 or strada > 40.0:
		return
	if int(m.get("tp", 0)) == 1:
		s.scatta(da, 0.24, 0.0, aspetta + 0.04)
		resta_indietro(s, sk, m, aspetta)
		return
	var tempo := SCATTO_SELLA if s.sella > 0 else SCATTO
	if BALZI.has(String(sk.id)):
		var b: Array = BALZI[String(sk.id)]
		tempo = b[0]
		s.scatta(da, tempo, minf(strada * float(b[1]), b[2]))
	else:
		s.scatta(da, tempo)
		if s.cavallo is Destrieri.Destriero:
			(s.cavallo as Destrieri.Destriero).galoppa(SCATTO_SELLA + 0.3)
	scia_di_se(s, sk, m, tempo)


## Chi scatta si lascia dietro le proprie immagini, ognuna nella posa che aveva passando di lì.
func scia_di_se(s: Entita, sk: Dictionary, m: Dictionary, durata: float) -> void:
	if _lontano_da_chi_guarda(s.global_position, 45.0):
		return
	var t := _tinte_copia(sk, m)
	var strada := Vector3(float(m.fx) - float(m.tx), 0.0, float(m.fz) - float(m.tz))
	var lunga := strada.length()
	# una ogni due metri almeno e nessuna addosso a chi arriva: più fitte si coprono fra loro e fanno un groviglio
	var quante := clampi(int((lunga - 1.6) / 2.0) + 1, 0, 4) if lunga > 1.9 else 0
	for i in range(quante):
		var dove := 0.35 + (lunga - 2.0) * (i / maxf(1.0, quante - 1.0) if quante > 1 else 0.0)
		_dopo(durata * pow(dove / lunga, 1.0 / 1.35), Copia.lascia.bind(self, s, t[0], t[1], {"scura": t[2], "via": strada.normalized() * 0.55, "durata": 0.30 + 0.05 * i}))


## Chi svanisce per ricomparire altrove lascia al suo posto la propria immagine, che si disfa salendo (l'ombra: colando a terra).
func resta_indietro(s: Entita, sk: Dictionary, m: Dictionary, fra: float) -> void:
	var qui := Dati.suolo(float(m.fx), float(m.fz))
	if _lontano_da_chi_guarda(qui, 45.0):
		return
	var t := _tinte_copia(sk, m)
	var via := Vector3(0, -0.7, 0) if t[2] > 0.5 else Vector3(0, 1.1, 0)
	_dopo(fra, Copia.lascia.bind(self, s, t[0], t[1], {"scura": t[2], "via": via, "durata": 0.75, "dove": qui}))


func _lontano_da_chi_guarda(dove: Vector3, quanto: float) -> bool:
	var cam := get_viewport().get_camera_3d()
	return cam == null or cam.global_position.distance_to(dove) > quanto


## sk: voce di SKILLS; da: chi la usa; su: bersaglio (può mancare); m: messaggio `fx` del server
## (x, z dell'area, fx/fz di partenza dello scatto, ris, l livello, ally).
func tecnica(sk: Dictionary, da: Entita, su: Entita, m: Dictionary) -> void:
	var tema := tema_di(sk)
	# grado di padronanza: dal livello dell'abilità mandato dal server con l'effetto (`l`)
	var g := grado(int(m.get("l", 1)))
	var tinte := _tinte(sk, g)
	var colore: Color = tinte[0]
	var c2: Color = tinte[1]
	var c3: Color = tinte[2]
	var qui := da.global_position
	var la := su.global_position if su != null else qui
	if m.has("x") and m.has("z"):
		la = Dati.suolo(float(m.x), float(m.z))
	var tipo := String(sk.get("type", ""))
	var c := {"sk": sk, "da": da, "su": su, "m": m, "colore": colore, "c2": c2, "c3": c3, "qui": qui, "la": la,
			"raggio": float(sk.get("radius", 3.0)), "forte": String(sk.get("ruolo", "")) == "potente", "tipo": tipo,
			"area": tipo.begins_with("aoe"), "g": g, "k": 1.0 + 0.08 * g, "mano": _mano(da, qui + Vector3(0, 1.5, 0)),
			"fx": String(sk.get("fx", "")), "tema": tema, "cls": String(sk.get("cls", ""))}
	if sk.get("mount", false):
		TecnicheDestriero.tecnica(self, c)      # tecniche a cavallo: effetti propri per classe, niente segni a terra
		return
	if sk.get("sup", false):
		Tecniche.suprema(self, c)             # le quattro Supreme: regie in tecniche.gd
		return
	if String(c.fx) == "risveglio":
		_fiato(da, PALETTE_RISVEGLIO.get(c.cls, [Color.WHITE, Color.WHITE, Color.WHITE]))
		_dopo(SuoniLotta.RISVEGLIO_FRA, _divampa.bind(c))
		return
	# colpo base durante il Risveglio: colori del Risveglio e un effetto in più, diverso per classe
	c["pot"] = int(m.get("pot", 0)) == 1 and PALETTE_RISVEGLIO.has(c.cls)
	if c.pot:
		var pr: Array = PALETTE_RISVEGLIO[c.cls]
		c.colore = pr[0]
		c.c2 = pr[1]
		c.c3 = pr[2]
	if String(c.fx).begins_with("buff_"):
		if int(m.get("off", 0)) == 0:      # spegnendo l'aura non si rifà l'effetto d'accensione
			Tecniche.aura_accendi(self, c)
		return
	if c.cls == "ombra" and not c.fx in ["dash"]:
		# Ombra: effetti propri per ogni tecnica, lame o frecce secondo l'arma; niente segni a terra
		_ombra_kit(c)
		if c.pot:
			_potenziato(c)
		return
	if Tecniche.ha(sk):
		# Lama, Monaco, Mistico: una regia propria per tecnica (tecniche.gd), fatta di oggetti veri e non di segni a terra
		Tecniche.tecnica(self, c)
		return
	if c.pot:
		_potenziato(c)
	if c.fx == "dash":
		match String(c.cls):
			"lama": Tecniche.carica(self, c)
			"monaco": Tecniche.balzo(self, c)
			"ombra":
				if tema == "vento":
					_folata(c)
				else:
					_teletrasporto(c)
			_: _passo_luce(c)
		return
	_generico(c)


# ------------------------------------------------------------------ Ombra
func _ombra(c: Dictionary) -> void:
	var da: Entita = c.da
	var su: Entita = c.su
	var col: Color = c.colore
	var c2: Color = c.c2
	var qui: Vector3 = c.qui
	var la: Vector3 = c.la
	var forte: bool = c.forte
	var k: float = c.k
	match String(c.fx):
		"slash":
			var veleno := String(c.sk.get("via", "")) == "pugnali"
			var p := su.petto() if su != null else qui + Vector3(0, 1.2, 0)
			for i in range(3 if forte else 2):
				_dopo(0.06 * i, taglio_ombra.bind(p, da.r + randf_range(-1.0, 1.0), col, c2, (2.2 + 0.25 * i) * k, 2.2, 0.4, randf_range(-1.2, 1.2)))
			fumo(p - Vector3(0, 0.5, 0), c2, 12 if forte else 6, 0.7, 0.9, 1.1)
			if veleno:
				gocce(p, col, 18 if forte else 8)
			if forte:
				Copia.lascia(self, da, c2, c.c3, {"scura": 1.0, "scivola": (la - qui) * 0.9, "durata": 0.5})
				nube(la, 2.4, 1.2, c2, col)
				anello(la, col, 2.6, 0.4, 0.07)
				scuoti(0.4)
		"rain":
			var R := float(c.raggio)
			anello(la, col, R, 0.8, 0.07)
			nube(la, R * 0.85, 1.6, c2, col)
			for i in range(12 + int(c.g) * 2):
				var a := randf() * TAU
				var d := R * sqrt(randf())
				_dopo(0.04 * i, _lama_dal_cielo.bind(Dati.suolo(la.x + cos(a) * d, la.z + sin(a) * d), col, c2))
		"mark":
			if su != null:
				forma(la, F_MIRINO, col, c.c3, 2.2, 1.1)
				fumo(la + Vector3(0, 0.3, 0), c2, 8, 0.4, 1.2, 1.0, 1.4)
				gocce(su.testa(), col, 8)
				bagliore(su.testa(), c.c3, 1.8, 0.3)
		_:
			_generico(c)


# ------------------------------------------------------------------ Risvegli (cooldown offensivi)
## Colori dei colpi base durante il Risveglio: [principale, secondo, terzo]. Lama rosso e oro del drago, Ombra bianco
## lunare con bordo cremisi, Monaco bianco e oro del sole, Mistico oro e bianco degli astri.
const PALETTE_RISVEGLIO := {
	"lama": [Color(1.0, 0.3, 0.08), Color(1.0, 0.8, 0.25), Color(1.0, 0.55, 0.1)],
	"ombra": [Color(0.95, 0.95, 1.0), Color(0.05, 0.03, 0.08), Color(1.0, 0.15, 0.25)],
	"monaco": [Color(1.0, 0.95, 0.7), Color(1.0, 0.8, 0.3), Color(1.0, 1.0, 1.0)],
	"mistico": [Color(1.0, 0.85, 0.3), Color(1.0, 1.0, 0.9), Color(1.0, 0.6, 0.15)],
}
const RISVEGLIO_DI := {"risveglio_drago": "lama", "eclissi": "ombra", "cuore_sole": "monaco", "congiunzione": "mistico"}


## Il fiato trattenuto prima del Risveglio: faville e due anelli che da ogni parte corrono verso il petto (col suono: suoni_lotta.gd).
func _fiato(chi: Entita, pr: Array) -> void:
	var tempo := SuoniLotta.RISVEGLIO_FRA
	var petto := chi.petto()
	var p := _particelle(petto, pr[0], 46, tempo, 0.17)
	p.one_shot = true
	p.explosiveness = 0.55
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE_SURFACE
	p.emission_sphere_radius = 2.7
	p.gravity = Vector3.ZERO
	p.spread = 0.0
	p.radial_accel_min = -46.0
	p.radial_accel_max = -38.0
	p.emitting = true
	_dopo(tempo * 2.0 + 0.1, p.queue_free)
	Tecniche.onda(self, petto, Vector3(0.25, 1.0, 0.1), pr[0], Color.WHITE, 2.9, 0.25, tempo, 0.03)
	_dopo(0.08, Tecniche.onda.bind(self, petto + Vector3(0, 0.3, 0), Vector3(-0.35, 1.0, 0.2), pr[1], pr[0], 2.3, 0.2, tempo - 0.08, 0.025))


func _divampa(c: Dictionary) -> void:
	if is_instance_valid(c.da):
		c.qui = (c.da as Entita).global_position        # intanto può essersi mosso
	_risveglio_accendi(c)


## Accensione del Risveglio: uno scoppio attorno al corpo nei colori della classe (niente segni a terra).
func _risveglio_accendi(c: Dictionary) -> void:
	var pr: Array = PALETTE_RISVEGLIO.get(c.cls, [Color.WHITE, Color.WHITE, Color.WHITE])
	var p: Vector3 = c.qui + Vector3(0, 1.1, 0)
	bagliore(p, pr[0], 4.5, 0.4)
	scintille(p, pr[1], 40, 9.0, 0.7, -3.0, 0.16)
	match String(c.cls):
		"lama":
			fiamme(c.qui, pr[0], 26, 0.7, 3.2, 0.9)
			for i in range(3):
				_dopo(0.08 * i, taglio.bind(p, randf() * TAU, pr[1], 2.6 + 0.4 * i, TAU, 0.35, randf_range(-0.5, 0.5)))
		"ombra":
			fumo(p, pr[1], 16, 1.0, 1.2, 1.6, 0.4)
			for i in range(4):
				_dopo(0.06 * i, taglio_ombra.bind(p, randf() * TAU, pr[0], pr[1], 2.6, 2.6, 0.35, randf_range(-1.2, 1.2)))
		"monaco":
			fiamme(c.qui, pr[1], 30, 0.8, 3.6, 1.0)
			stelle(p, pr[2], 16, 6.0, 0.8, 1.5, 0.3)
		_:
			stelle(p, pr[0], 28, 7.0, 1.0, 2.0, 0.34)
			spirale(c.qui, pr[1], 1.0, 3.0, 1.0, 2.5, "stella", 0.3)
	scuoti(0.35)
	Tecniche.risveglio_accendi(self, c, pr)        # la figura della classe (drago, eclissi, sole, congiunzione)


## L'effetto in più di un colpo base risvegliato (il server ha già fatto il secondo colpo o lo scoppio).
func _potenziato(c: Dictionary) -> void:
	var da: Entita = c.da
	var su: Entita = c.su
	var col: Color = c.colore
	var c2: Color = c.c2
	var c3: Color = c.c3
	var la: Vector3 = c.la
	var p := su.petto() if su != null else la + Vector3(0, 1.2, 0)
	if c.area and su == null:
		p = c.qui + Vector3(0, 1.2, 0)
	match String(c.cls):
		"lama":
			# il secondo colpo: un fendente d'oro di traverso, con lingue di fuoco e scintille
			_dopo(0.14, taglio.bind(c.qui + Vector3(0, 1.2, 0), da.r, c2, (float(c.raggio) if c.area else 3.2), (TAU if c.area else 2.6), 0.3, randf_range(0.7, 1.1)))
			_dopo(0.14, fiamme.bind(p - Vector3(0, 0.9, 0), col, 12, 0.5, 2.2, 0.5))
			_dopo(0.14, scintille.bind(p, c2, 22, 9.0, 0.45, -14.0, 0.13))
		"ombra":
			# il taglio d'eclissi: una mezzaluna bianca col bordo cremisi e un alone scuro
			_dopo(0.16, taglio_ombra.bind(p, da.r + PI * 0.5, col, c2, 2.9, 2.8, 0.34, randf_range(-0.4, 0.4)))
			_dopo(0.16, scintille.bind(p, c3, 12, 6.0, 0.4, -6.0, 0.11))
			_dopo(0.16, bagliore.bind(p, col, 1.8, 0.16))
		"monaco":
			# la vampa del sole: scoppio di fiamme chiare e faville tutt'attorno al bersaglio
			_dopo(0.08, fiamme.bind(p - Vector3(0, 1.0, 0), c2, 26, 2.2, 2.6, 0.6))
			_dopo(0.08, stelle.bind(p, c3, 14, 8.0, 0.5, 0.0, 0.3))
			_dopo(0.08, bagliore.bind(p, col, 4.0, 0.25))
			_dopo(0.08, scuoti.bind(0.25))
		"mistico":
			# il secondo astro: una stella d'oro che segue la prima, con una pioggia di scintille all'arrivo
			if su != null:
				_dopo(0.14, proiettile.bind(c.mano + Vector3(randf_range(-0.6, 0.6), 0.8, 0), su, c3, 34.0, 0.2, stelle.bind(p, c2, 14, 6.0, 0.6, 0.5, 0.3), false))
			else:
				_dopo(0.14, stelle.bind(p, c2, 20, 7.0, 0.7, 0.5, 0.32))


## Finché dura il Risveglio il corpo arde nei colori della classe: particelle agganciate a chi l'ha acceso.
class Temporaneo:
	extends Node3D
	var resto := 1.0

	func _process(dt: float) -> void:
		resto -= dt
		if resto <= 0.0:
			set_process(false)
			for f in get_children():
				if f is CPUParticles3D:
					(f as CPUParticles3D).emitting = false
			get_tree().create_timer(1.6).timeout.connect(queue_free)


func risveglio(chi: Entita, id: String, ms: float) -> void:
	var cls := String(RISVEGLIO_DI.get(id, ""))
	if chi == null or not PALETTE_RISVEGLIO.has(cls):
		return
	var vecchio := chi.get_node_or_null("risveglio")
	if vecchio != null:
		vecchio.name = "risveglio_vecchio"
		vecchio.queue_free()
	var pr: Array = PALETTE_RISVEGLIO[cls]
	var g := Temporaneo.new()
	g.name = "risveglio"
	g.resto = ms / 1000.0
	chi.add_child(g)
	var h := chi.alta()
	Tecniche.emblema_risveglio(g, cls, pr, ms / 1000.0)      # il segno che resta dietro le spalle finché dura
	# lingue che salgono lungo il corpo
	var su := Equip.particelle(g, 22, 0.42, 0.8, pr[0], pr[2], 0.85, cls == "ombra")
	su.position = Vector3(0, 0.3, 0)
	su.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	su.emission_sphere_radius = 0.45
	su.direction = Vector3.UP
	su.spread = 14.0
	su.initial_velocity_min = 1.6
	su.initial_velocity_max = 3.2
	su.gravity = Vector3(0, 1.2, 0)
	if cls == "monaco" or cls == "lama":
		Equip.a_lingue(su, Vector2(0.24, 0.50), pr[0])
	# faville (o stelle) che orbitano all'altezza del petto
	var fa := Equip.particelle(g, 14, 0.2, 1.1, pr[1] if cls != "ombra" else pr[2], pr[0], 0.95)
	fa.position = Vector3(0, h * 0.55, 0)
	fa.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	fa.emission_ring_axis = Vector3.UP
	fa.emission_ring_radius = 0.75
	fa.emission_ring_inner_radius = 0.6
	fa.emission_ring_height = h * 0.5
	fa.direction = Vector3.UP
	fa.spread = 40.0
	fa.initial_velocity_min = 0.4
	fa.initial_velocity_max = 1.2
	if cls == "mistico" or cls == "monaco":
		fa.material_override = Afflizioni.mat_stella().duplicate()
		(fa.material_override as StandardMaterial3D).billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		(fa.material_override as StandardMaterial3D).vertex_color_use_as_albedo = true
		(fa.material_override as StandardMaterial3D).albedo_color = Color.WHITE


# ------------------------------------------------------------------ Ombra: kit a generatore e scarichi
## Ogni tecnica dell'Ombra ha il suo effetto, diverso con i pugnali (tagli d'ombra dal bordo acido, fumo viola, copie
## d'ombra, gocce di veleno) e con l'arco (frecce vere, scie d'aria, penne). Niente cerchi, rune o segni sul terreno:
## solo colpi, proiettili, fumo e particelle. I gradi dell'abilità aggiungono colpi e copie, non strati a terra.
func _arma_di(e: Entita) -> String:
	var w = e.info.get("w") if e != null else null
	if w != null and Dati.ITEMS.has(w):
		return String(Dati.ITEMS[w].get("wt", ""))
	return ""


func _ombra_kit(c: Dictionary) -> void:
	var da: Entita = c.da
	var arco := _arma_di(da) == "bow"
	if c.get("pot", false):
		if arco:
			_ombra_arco(c)
		else:
			_ombra_lame(c)
		return
	if arco:
		var pv: Array = PALETTE.vento
		c.colore = pv[0] if int(c.g) < 4 else (pv[0] as Color).lerp(ORO_PERFETTO, 0.35)
		c.c2 = pv[1]
		c.c3 = pv[2]
		_ombra_arco(c)
	else:
		var po: Array = PALETTE.ombra
		c.colore = po[0] if int(c.g) < 4 else (po[0] as Color).lerp(ORO_PERFETTO, 0.35)
		c.c2 = po[1]
		c.c3 = po[2]
		_ombra_lame(c)


func _ombra_lame(c: Dictionary) -> void:
	var da: Entita = c.da
	var su: Entita = c.su
	var col: Color = c.colore
	var c2: Color = c.c2
	var c3: Color = c.c3
	var qui: Vector3 = c.qui
	var la: Vector3 = c.la
	var g: int = c.g
	var veleno := String(c.sk.get("via", "")) == "pugnali"
	var p := su.petto() if su != null else la + Vector3(0, 1.2, 0)
	match String(c.fx):
		"slash":
			# Colpo Rapido: una stoccata sola, secca
			taglio_ombra(p, da.r + randf_range(-0.5, 0.5), col, c2, 1.9, 1.7, 0.22, randf_range(-0.9, 0.9))
			scintille(p, c3, 6 + g * 2, 4.5, 0.3, -8.0, 0.1)
			fumo(p - Vector3(0, 0.3, 0), c2, 3, 0.3, 0.6, 0.8)
		"gemello":
			# Taglio Gemello: due tagli che si incrociano a X, il secondo viola
			var inc := randf_range(0.7, 1.0)
			taglio_ombra(p, da.r, col, c2, 2.3, 2.0, 0.26, inc)
			_dopo(0.11, taglio_ombra.bind(p, da.r, c3, c2, 2.4, 2.0, 0.26, -inc))
			_dopo(0.11, scintille.bind(p, col, 10 + g * 3, 6.0, 0.35, -10.0, 0.11))
			if g >= 2:
				_dopo(0.2, taglio_ombra.bind(p, da.r + PI, col, c2, 2.0, 1.8, 0.22, 0.0))
			if veleno:
				gocce(p, col, 6)
		"pesante":
			# colpo pesante: una copia d'ombra si lancia sul bersaglio, poi il colpo
			_guizzo(qui, la, c2, c3)
			if veleno:
				# Morso della Vipera: due zanne che si chiudono dall'alto, schizzo di veleno
				var lato := Vector3(cos(da.r), 0, -sin(da.r)) * 0.35
				_dopo(0.1, taglio_ombra.bind(p + lato + Vector3(0, 0.5, 0), da.r, col, c2, 2.6, 1.5, 0.3, 1.35))
				_dopo(0.1, taglio_ombra.bind(p - lato + Vector3(0, 0.5, 0), da.r, col, c2, 2.6, 1.5, 0.3, -1.35))
				_dopo(0.18, gocce.bind(p, col, 26 + g * 4))
				_dopo(0.18, fumo.bind(p, Color(0.12, 0.4, 0.08), 8, 0.6, 1.0, 1.1, 1.0))
				_dopo(0.18, bagliore.bind(p, col, 2.6, 0.2))
			else:
				_dopo(0.1, taglio_ombra.bind(p, da.r, c3, c2, 3.5, 2.6, 0.32, randf_range(-0.3, 0.3)))
				_dopo(0.16, scintille.bind(p, c3, 22, 8.0, 0.4, -12.0, 0.12))
				_dopo(0.16, bagliore.bind(p, c3, 2.4, 0.18))
			_dopo(0.16, fumo.bind(p - Vector3(0, 0.4, 0), c2, 10, 0.8, 0.9, 1.2))
			_dopo(0.16, scuoti.bind(0.4))
		"danza":
			# Danza delle Lame: copie d'ombra che attraversano il gruppo da ogni lato, un fendente a ondata
			var R := float(c.raggio)
			var onde := int(c.sk.get("waves", 5))
			var passo := float(c.sk.get("waveGap", 0.28))
			for i in range(onde):
				_dopo(passo * i, _onda_danza.bind(la, R, col, c2, c3, i == onde - 1, g))
		"ventaglio":
			# Ventaglio di Lame: una raggiera di coltelli lanciati che attraversa la zona
			var R2 := float(c.raggio)
			var verso := atan2(la.x - qui.x, la.z - qui.z)
			taglio_ombra(qui + Vector3(0, 1.2, 0), verso, col, c2, 2.4, 3.0, 0.26, 0.0)
			var n := 8 + g * 2
			for i in range(n):
				var a := verso + lerpf(-1.9, 1.9, float(i) / float(n - 1))
				var fine := Dati.suolo(la.x + sin(a) * R2 * 0.9, la.z + cos(a) * R2 * 0.9) + Vector3(0, 0.9, 0)
				dardo(c.mano, fine, col if i % 2 == 0 else c3, 34.0, "lama", fumo.bind(fine, c2, 2, 0.25, 0.5, 0.7))
			_dopo(0.12, scintille.bind(p, col, 14, 7.0, 0.35, -8.0, 0.11))
		"mark":
			# Colpo alla Gola: una stoccata muta, fumo attorno alla testa
			if su != null:
				var gola := su.testa() - Vector3(0, 0.3, 0)
				taglio_ombra(gola, da.r, c3, c2, 1.5, 1.2, 0.2, 0.0)
				bagliore(gola, c3, 1.4, 0.15)
				fumo(gola, c2, 7, 0.35, 1.0, 0.9, 0.6)
				scintille(gola, Color.WHITE, 6, 3.5, 0.3, -6.0, 0.1)
		_:
			_ombra(c)


func _onda_danza(la: Vector3, R: float, col: Color, c2: Color, c3: Color, ultima: bool, g: int) -> void:
	var a := randf() * TAU
	var fuori := Vector3(sin(a), 0, cos(a)) * R * 0.8
	_guizzo(la + fuori, la - fuori, c2, c3)
	var centro := la + Vector3(0, 1.2, 0)
	taglio_ombra(centro, a + PI, col if not ultima else c3, c2, minf(R, 4.2), 2.8, 0.3, randf_range(-0.5, 0.5))
	for k in range(2 + (1 if g >= 2 else 0)):
		var b := randf() * TAU
		var d := R * sqrt(randf()) * 0.85
		var q := la + Vector3(sin(b) * d, 1.1, cos(b) * d)
		taglio_ombra(q, randf() * TAU, c3 if k % 2 == 0 else col, c2, 1.7, 1.8, 0.24, randf_range(-1.1, 1.1))
		scintille(q, col, 5, 4.0, 0.3, -8.0, 0.1)
	fumo(la + Vector3(0, 0.5, 0), c2, 5, R * 0.45, 0.8, 1.2)
	if ultima:
		scintille(centro, c3, 26, 9.0, 0.45, -10.0, 0.13)
		scuoti(0.4)


func _ombra_arco(c: Dictionary) -> void:
	var da: Entita = c.da
	var su: Entita = c.su
	var col: Color = c.colore
	var c2: Color = c.c2
	var c3: Color = c.c3
	var qui: Vector3 = c.qui
	var la: Vector3 = c.la
	var g: int = c.g
	var mano: Vector3 = c.mano
	var p := su.petto() if su != null else la + Vector3(0, 1.2, 0)
	var dir := (la - qui)
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.01 else Vector3(sin(da.r), 0, cos(da.r))
	var lato := Vector3(dir.z, 0, -dir.x)
	match String(c.fx):
		"slash":
			# Colpo Rapido: una freccia tesa
			dardo(mano, su if su != null else p, col, 52.0, "freccia", _impatto_freccia.bind(p, c2, col, 5))
		"gemello":
			# Taglio Gemello: due frecce una dietro l'altra, da due lati
			dardo(mano + lato * 0.25, su if su != null else p, col, 52.0, "freccia", _impatto_freccia.bind(p, c2, col, 5))
			_dopo(0.12, dardo.bind(mano - lato * 0.25, su if su != null else p, c3, 52.0, "freccia", _impatto_freccia.bind(p, c2, c3, 7 + g * 2)))
		"pesante":
			# Freccia Perforante: una freccia grossa che passa il bersaglio da parte a parte
			bagliore(mano, col, 1.6, 0.18)
			dardo(mano, su if su != null else p, col, 64.0, "freccia", _impatto_perforante.bind(p, dir, col, c2, c3, g), 1.9)
		"danza":
			# Pioggia di Frecce: scrosci che cadono dal cielo su tutta la zona
			var R := float(c.raggio)
			var onde := int(c.sk.get("waves", 5))
			var passo := float(c.sk.get("waveGap", 0.28))
			# la salva che sale: un fascio di frecce verso il cielo
			for i in range(5):
				dardo(mano, mano + Vector3(randf_range(-1.5, 1.5), 16.0, randf_range(-1.5, 1.5)) + dir * 4.0, col, 60.0, "freccia")
			for i in range(onde):
				_dopo(0.2 + passo * i, _scroscio.bind(la, R, col, c2, 7 + g, i == onde - 1))
		"ventaglio":
			# Ventaglio: una raggiera di frecce che si apre sulla zona
			var R2 := float(c.raggio)
			var verso := atan2(dir.x, dir.z)
			var n := 7 + g
			for i in range(n):
				var a := verso + lerpf(-1.25, 1.25, float(i) / float(n - 1))
				var dist := (la - qui).length()
				var fine := Dati.suolo(la.x + sin(a) * R2 * 0.85 - dir.x * 0.5, la.z + cos(a) * R2 * 0.85 - dir.z * 0.5) + Vector3(0, 1.0, 0)
				if dist > R2 * 1.5:
					fine = Dati.suolo(la.x + lato.x * lerpf(-R2, R2, float(i) / float(n - 1)) * 0.9, la.z + lato.z * lerpf(-R2, R2, float(i) / float(n - 1)) * 0.9) + Vector3(0, 1.0, 0)
				dardo(mano, fine, col, 50.0, "freccia", _impatto_freccia.bind(fine, c2, col, 3))
			petali(mano, c2, 6, 0.4, 0.9, -0.5, Vector2(0.07, 0.3))
		"mark":
			# Colpo alla Gola con l'arco: una freccia corta alla gola
			if su != null:
				var gola := su.testa() - Vector3(0, 0.3, 0)
				dardo(mano, gola, c3, 60.0, "freccia", bagliore.bind(gola, c3, 1.3, 0.15), 0.8)
				_dopo(0.1, fumo.bind(gola, Color(0.25, 0.25, 0.3), 6, 0.3, 0.9, 0.8, 0.6))
		_:
			_vento(c)


func _impatto_freccia(p: Vector3, penne: Color, col: Color, quante: int) -> void:
	scintille(p, col, quante, 4.5, 0.3, -8.0, 0.1)
	petali(p, penne, maxi(2, quante / 2), 0.3, 0.9, -0.7, Vector2(0.06, 0.28))


func _impatto_perforante(p: Vector3, dir: Vector3, col: Color, c2: Color, c3: Color, g: int) -> void:
	# la freccia esce dall'altra parte e prosegue: scia oltre il bersaglio, penne e scintille
	var oltre := p + dir * (5.0 + g)
	dardo(p, oltre, col, 64.0, "freccia", Callable(), 1.9)
	scintille(p, col, 24 + g * 4, 9.0, 0.45, -10.0, 0.13)
	petali(p, c2, 12, 0.5, 1.2, -0.6, Vector2(0.07, 0.34))
	bagliore(p, col.lightened(0.3), 2.4, 0.16)
	scuoti(0.4)


func _scroscio(la: Vector3, R: float, col: Color, c2: Color, quante: int, ultima: bool) -> void:
	for i in range(quante):
		var a := randf() * TAU
		var d := R * sqrt(randf())
		var q := Dati.suolo(la.x + sin(a) * d, la.z + cos(a) * d)
		_dopo(randf() * 0.15, dardo.bind(q + Vector3(randf_range(-2.0, 2.0), 14.0, randf_range(-2.0, 2.0)), q + Vector3(0, 0.15, 0), col, 62.0, "freccia",
				_impatto_freccia.bind(q + Vector3(0, 0.4, 0), c2, col, 3)))
	if ultima:
		scuoti(0.3)
		polvere(la, R * 0.7, 14)


## I Marchi esplodono (Esecuzione dell'Ombra): le schegge cremisi si chiudono sul nemico una dopo l'altra, poi lo scoppio.
## Più Marchi, più grande: n = 1..5. Niente segni a terra.
func esplosione_marchi(su: Entita, n: int) -> void:
	if su == null:
		return
	var p := su.petto()
	var rosso := Color(1.0, 0.12, 0.3)
	var scuro := Color(0.08, 0.02, 0.1)
	var k := float(clampi(n, 1, 5))
	for i in range(int(k)):
		var a := TAU * i / k + randf() * 0.4
		_dopo(0.035 * i, taglio_ombra.bind(p, a, rosso, scuro, 2.0 + 0.25 * k, 2.0, 0.3, randf_range(-1.3, 1.3)))
	var t0 := 0.035 * k + 0.03
	_dopo(t0, bagliore.bind(p, Color(1.0, 0.85, 0.9), 1.6 + 0.9 * k, 0.22))
	_dopo(t0, bagliore.bind(p, rosso, 2.4 + 1.1 * k, 0.35))
	_dopo(t0, scintille.bind(p, rosso, 10 + int(8 * k), 6.0 + 1.6 * k, 0.55, -9.0, 0.14))
	_dopo(t0, fumo.bind(p - Vector3(0, 0.3, 0), scuro, 4 + int(2 * k), 0.4 + 0.15 * k, 0.9, 1.3, 0.5))
	_dopo(t0, petali.bind(p, rosso, 4 + int(3 * k), 0.4, 0.9, -1.2, Vector2(0.08, 0.3), true, rosso))
	_dopo(t0, scuoti.bind(0.2 + 0.1 * k))


## Guizzo d'ombra da un punto a un altro: una fila di sbuffi di fumo scuro e scintille viola (una copia che attraversa).
func _guizzo(da: Vector3, a: Vector3, scuro: Color, viola: Color) -> void:
	var n := clampi(int((a - da).length() / 0.9), 3, 7)
	for i in range(n):
		var q := da.lerp(a, float(i) / float(n - 1)) + Vector3(0, 1.0, 0)
		_dopo(0.025 * i, fumo.bind(q, scuro, 3, 0.25, 0.5, 1.4, 0.2))
	scintille(a + Vector3(0, 1.1, 0), viola, 6, 3.0, 0.3, 0.0, 0.1)


static var _mat_coda: Dictionary = {}


## Dardo che vola dritto verso un punto o un bersaglio: una freccia vera o un coltello da lancio, con una coda sottile.
## Niente globi di luce: all'arrivo chiama solo `fine`.
func dardo(da: Vector3, verso, colore: Color, velocita := 50.0, tipo := "freccia", fine := Callable(), scala := 1.0) -> void:
	var nodo := Node3D.new()
	nodo.position = da
	add_child(nodo)
	var corpo := Node3D.new()
	corpo.scale = Vector3.ONE * scala
	nodo.add_child(corpo)
	if tipo == "lama":
		var lama := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.075, 0.014, 0.36)
		lama.mesh = b
		lama.material_override = Edifici.mat(Color(0.1, 0.09, 0.14), 0.3, 0.8, 0.0)
		lama.position.z = -0.12
		corpo.add_child(lama)
		var filo := MeshInstance3D.new()
		var bf := BoxMesh.new()
		bf.size = Vector3(0.09, 0.006, 0.34)
		filo.mesh = bf
		filo.material_override = Edifici.mat(colore, 0.3, 0.0, 2.5)
		filo.position.z = -0.12
		corpo.add_child(filo)
		var manico := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.03, 0.03, 0.14)
		manico.mesh = bm
		manico.material_override = Edifici.mat(Color(0.2, 0.1, 0.25), 0.8, 0.0, 0.0)
		manico.position.z = 0.13
		corpo.add_child(manico)
	else:
		var asta := MeshInstance3D.new()
		var b2 := BoxMesh.new()
		b2.size = Vector3(0.024, 0.024, 0.85)
		asta.mesh = b2
		asta.material_override = Edifici.mat(Color(0.45, 0.3, 0.16), 0.8, 0.0, 0.0)
		corpo.add_child(asta)
		var punta := MeshInstance3D.new()
		var cp := CylinderMesh.new()
		cp.top_radius = 0.0
		cp.bottom_radius = 0.04
		cp.height = 0.16
		cp.radial_segments = 6
		punta.mesh = cp
		punta.material_override = Edifici.mat(colore.lightened(0.3), 0.3, 0.6, 1.5)
		punta.rotation.x = -PI * 0.5
		punta.position.z = -0.5
		corpo.add_child(punta)
		for k in range(2):
			var penna := MeshInstance3D.new()
			var q := QuadMesh.new()
			q.size = Vector2(0.11, 0.2)
			penna.mesh = q
			var mp := Edifici.mat(Color(0.95, 0.93, 0.85), 0.9, 0.0, 0.0)
			mp.cull_mode = BaseMaterial3D.CULL_DISABLED
			penna.material_override = mp
			penna.rotation = Vector3(PI * 0.5, 0, k * PI * 0.5)
			penna.position.z = 0.36
			corpo.add_child(penna)
	for mi in corpo.get_children():
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# coda: due nastri incrociati che sfumano dietro al dardo
	var chiave := colore.to_html()
	if not _mat_coda.has(chiave):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		var gr := Gradient.new()
		gr.offsets = PackedFloat32Array([0.0, 1.0])
		gr.colors = PackedColorArray([Color(colore.r, colore.g, colore.b, 0.55), Color(colore.r, colore.g, colore.b, 0.0)])
		var gt := GradientTexture2D.new()
		gt.gradient = gr
		gt.fill_from = Vector2(0.5, 0.0)
		gt.fill_to = Vector2(0.5, 1.0)
		gt.width = 4
		gt.height = 32
		m.albedo_texture = gt
		_mat_coda[chiave] = m
	for k in range(2):
		var nastro := MeshInstance3D.new()
		var qn := QuadMesh.new()
		qn.size = Vector2(0.07 * scala, 1.5 * scala)
		nastro.mesh = qn
		nastro.material_override = _mat_coda[chiave]
		nastro.rotation = Vector3(-PI * 0.5, 0, 0)
		nastro.rotate_object_local(Vector3(0, 1, 0), k * PI * 0.5)
		nastro.position.z = 0.75 * scala + 0.2
		nastro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		nodo.add_child(nastro)
	var meta0: Vector3 = (verso as Entita).petto() if verso is Entita else verso
	if (meta0 - da).length() > 0.05:
		nodo.look_at(meta0, Vector3.UP if absf((meta0 - da).normalized().y) < 0.98 else Vector3.RIGHT)
	_proiettili.append({"n": nodo, "verso": verso, "v": velocita, "c": colore, "fine": fine, "t": 0.0, "r": 0.1, "dardo": true})


## Un coltello d'ombra che cala dal cielo: bordo acido, lascia uno sbuffo di fumo.
func _lama_dal_cielo(p: Vector3, col: Color, c2: Color) -> void:
	proiettile(p + Vector3(randf_range(-1, 1), 12.0, randf_range(-1, 1)), p + Vector3(0, 0.2, 0), col, 45.0, 0.11,
			fumo.bind(p + Vector3(0, 0.6, 0), c2, 4, 0.4, 0.7, 1.0), false)


func _vento(c: Dictionary) -> void:
	var su: Entita = c.su
	var col: Color = c.colore
	var qui: Vector3 = c.qui
	var la: Vector3 = c.la
	var forte: bool = c.forte
	match String(c.fx):
		"arrow":
			if su != null:
				proiettile(c.mano, su, col, 48.0, 0.09, _impatto_vento.bind(la, c), false)
			scia_aria(qui, la, c.c2, 0.7 if forte else 0.35, 0.35)
			petali(c.mano, c.c2, 5, 0.4, 1.0, -0.5, Vector2(0.07, 0.34))
			if forte:
				scia_aria(qui, la, c.c3, 1.1, 0.45)
				forma(la, F_MIRINO, col, c.c2, 1.9, 0.9)
				forma(la, F_VENTO, c.c3, c.c2, 3.0, 1.1)
				scuoti(0.3)
		_:
			_generico(c)


func _impatto_vento(la: Vector3, c: Dictionary) -> void:
	petali(la + Vector3(0, 1.2, 0), c.c2, 12 if c.forte else 6, 0.5, 1.2, -0.6, Vector2(0.07, 0.34))
	anello(la, c.c3, 2.6 if c.forte else 1.4, 0.35, 0.07)
	scintille(la + Vector3(0, 1.2, 0), c.colore, 8, 4.0, 0.4, -6.0, 0.12)


# ------------------------------------------------------------------ Loto
## Un loto che sboccia a terra, onde d'acqua verde giada e petali in vortice.
func _fioritura(p: Vector3, c: Dictionary, r: float) -> void:
	forma(p, F_LOTO, c.colore, c.c2, r, 1.5)
	anello(p, c.c3, r * 0.8, 0.8, 0.07)
	_dopo(0.2, anello.bind(p, c.c3, r * 1.15, 0.8, 0.06))
	_dopo(0.4, anello.bind(p, c.c3.lightened(0.2), r * 1.5, 0.8, 0.05))
	petali(p + Vector3(0, 0.4, 0), c.colore, 18, r * 0.5, 1.4, 0.8, Vector2(0.18, 0.28), false, c.c2)
	spirale(p, c.colore, r * 0.55, 2.6, 1.0, 2.0, "petalo", 0.2, false)


# ------------------------------------------------------------------ aure e potenziamenti
func _aura(c: Dictionary) -> void:
	var qui: Vector3 = c.qui
	var col: Color = c.colore
	var c2: Color = c.c2
	var c3: Color = c.c3
	match String(c.tema):
		"vento":
			forma(qui, F_VENTO, c3, c2, 2.8, 1.3)
			forma(qui + Vector3(0, 3.3, 0), F_MIRINO, col, c2, 1.2, 1.4, 0.0)
			petali(qui + Vector3(0, 0.4, 0), c2, 10, 1.0, 1.4, -0.3, Vector2(0.07, 0.34))
			spirale(qui, c2, 1.2, 3.0, 1.0, 2.0, "petalo", 0.14, false)
		"fiamma":
			fiamme(qui, col, 22, 1.1, 2.4, 0.9)
			anello(qui, col, 2.6, 0.6, 0.12)
			_dopo(0.15, anello.bind(qui, c2, 3.6, 0.7, 0.08))
			colonna(qui, col, 1.0, 4.5, 1.0)
			bagliore(qui + Vector3(0, 1.3, 0), c2, 3.0, 0.35)
		"astrale":
			if c.fx == "wind":
				# vortice stellato
				forma(qui, F_VENTO, c3, c2, 3.8, 1.3)
			else:
				forma(qui + Vector3(0, 3.0, 0), F_COSTELLAZIONE, col, c2, 1.8, 1.6, 0.0)
			spirale(qui, c2, 1.3, 3.4, 1.0, 3.0, "stella", 0.26)
			rune(qui, col, 2.4, 1.2)
		"giada":
			forma(qui, F_SIGILLO, col, c2, 2.3, 1.3)
			colonna(qui, col, 1.2, 5.5, 1.1)
			petali(qui + Vector3(0, 0.3, 0), c2, 12, 0.9, 1.5, 1.0, Vector2(0.1, 0.3), true, col)
		"ombra":
			nube(qui, 2.0, 1.4, c2, col)
			fumo(qui + Vector3(0, 0.9, 0), c2, 10, 0.8, 1.2, 1.3, 0.6)
		"loto":
			_fioritura(qui, c, 2.3)
		_:
			rune(qui, col, 2.4, 1.2)
			colonna(qui, col, 1.3, 5.5, 1.0)
			spirale(qui, col, 1.1, 2.8, 0.9)
			bagliore(qui + Vector3(0, 1.3, 0), col, 3.0, 0.35)


# ------------------------------------------------------------------ scatti
## Punto di partenza e di arrivo dello scatto. Il server manda la partenza (fx, fz); l'arrivo è tx, tz se c'è, altrimenti si
## ricava dal bersaglio (davanti a lui, o alle spalle con `dietro`) perché chi scatta può non essere ancora stato spostato.
func _punti_scatto(c: Dictionary, dietro: bool) -> Array:
	var m: Dictionary = c.m
	var qui: Vector3 = c.qui
	var partenza := Dati.suolo(float(m.get("fx", qui.x)), float(m.get("fz", qui.z)))
	var arrivo := qui
	if m.has("tx") and m.has("tz"):
		arrivo = Dati.suolo(float(m.tx), float(m.tz))
	elif c.su != null:
		var su: Entita = c.su
		var d := su.global_position - partenza
		d.y = 0.0
		if d.length() > 0.1:
			var p := su.global_position + d.normalized() * (su.raggio + 1.1) * (1.0 if dietro else -1.0)
			arrivo = Dati.suolo(p.x, p.z)
	return [partenza, arrivo]


## Teletrasporto dell'Ombra: sparisce in uno sbuffo di fumo dove si trovava e riappare alle spalle del bersaglio con un altro
## sbuffo; niente scia lungo il percorso.
func _teletrasporto(c: Dictionary) -> void:
	var su: Entita = c.su
	var pp := _punti_scatto(c, true)
	var partenza: Vector3 = pp[0]
	var arrivo: Vector3 = pp[1]
	sbuffo_ombra(partenza, c, 1.0)
	var col: Color = c.colore
	var c2: Color = c.c2
	_dopo(0.12, func() -> void:
		sbuffo_ombra(arrivo, c, 1.2)
		Copia.lascia(self, c.da, c2, c.c3, {"durata": 0.45, "scura": 1.0, "via": Vector3(0, 0.5, 0)})
		var p := (su.petto() if is_instance_valid(su) else arrivo + Vector3(0, 1.2, 0))
		var yaw := atan2(arrivo.x - partenza.x, arrivo.z - partenza.z)
		taglio_ombra(p, yaw, col, c2, 2.8, 2.2, 0.26, -0.7)
		taglio_ombra(p, yaw + 0.5, col, c2, 2.6, 2.0, 0.24, 0.8)
		gocce(p, col, 8)
		scuoti(0.3))


## Ala di Vento (Arco): una folata porta l'arciere al punto d'arrivo, con scie d'aria e penne; verso il bersaglio parte una
## raffica di penne.
func _folata(c: Dictionary) -> void:
	var pp := _punti_scatto(c, false)
	var partenza: Vector3 = pp[0]
	var arrivo: Vector3 = pp[1]
	var col: Color = c.colore
	var su: Entita = c.su
	var alto := Vector3(0, 1.1, 0)
	for i in range(3):
		var lato := Vector3(randf_range(-0.5, 0.5), 0.35 * i, randf_range(-0.5, 0.5))
		scia_aria(partenza + alto + lato, arrivo + alto + lato, col, 0.5, 0.45)
	spirale(partenza, col, 0.9, 2.2, 0.6)
	petali(partenza + alto, c.c2, 10, 0.8, 1.0, 0.8)
	polvere(arrivo, 1.2, 8)
	_dopo(0.1, petali.bind(arrivo + alto, c.c2, 8, 0.7, 1.0, 0.5))
	if su != null:
		for i in range(5):
			var da := arrivo + Vector3(randf_range(-0.6, 0.6), 1.2 + randf_range(-0.2, 0.5), randf_range(-0.6, 0.6))
			_dopo(0.08 + 0.04 * i, proiettile.bind(da, su, col, 34.0, 0.1, Callable(), false))
		_dopo(0.3, func() -> void:
			if is_instance_valid(su):
				scintille(su.petto(), c.c2, 10, 4.0, 0.35, -8.0, 0.1))


## Passo di Luce (Mistico): ci si scioglie in una colonna di stelle (la propria immagine resta un attimo lì, e sale) e si riappare più avanti
## dentro un guscio di luce che si rompe.
func _passo_luce(c: Dictionary) -> void:
	var pp := _punti_scatto(c, false)
	var partenza: Vector3 = pp[0]
	var arrivo: Vector3 = pp[1]
	var col: Color = c.colore
	colonna(partenza, col, 0.7, 5.0, 0.6)
	stelle(partenza + Vector3(0, 1.0, 0), c.c2, 14, 2.5, 0.9, 1.5)
	for i in range(1, 6):
		var p := partenza.lerp(arrivo, i / 6.0) + Vector3(0, 1.1, 0)
		_dopo(0.025 * i, stelle.bind(p, col, 3, 0.8, 0.6, 0.3, 0.2))
	_dopo(0.14, func() -> void:
		Tecniche.onda(self, arrivo + Vector3(0, 0.3, 0), Vector3.UP, col, c.c2, 0.4, 2.2, 0.45, 0.04)
		colonna(arrivo, col.lightened(0.3), 0.5, 4.0, 0.45)
		Copia.lascia(self, c.da, col, c.c2, {"durata": 0.4, "forza": 1.5, "via": Vector3(0, 0.5, 0)})
		stelle(arrivo + Vector3(0, 1.0, 0), c.c2, 12, 3.0, 0.8, 0.8)
		bagliore(arrivo + Vector3(0, 1.2, 0), col, 2.4, 0.25))


# ------------------------------------------------------------------ cavalcature e tecniche senza classe (aspetto neutro)
func _generico(c: Dictionary) -> void:
	var sk: Dictionary = c.sk
	var da: Entita = c.da
	var su: Entita = c.su
	var colore: Color = c.colore
	var forte: bool = c.forte
	var raggio: float = c.raggio
	var qui: Vector3 = c.qui
	var la: Vector3 = c.la
	var tipo: String = c.tipo
	var area: bool = c.area
	var mano: Vector3 = c.mano
	var k: float = c.k
	var g: int = c.g
	var m: Dictionary = c.m
	match String(c.fx):
		"spin":
			taglio(qui + Vector3(0, 1.1, 0), da.r, colore, raggio * 0.95, TAU, 0.38 if forte else 0.3)
			anello(qui, colore, raggio, 0.45)
			if String(sk.get("via", "")) == "fulmine":
				for i in range(5 if forte else 3):
					var a := randf() * TAU
					var d := raggio * (0.4 + 0.5 * randf())
					_dopo(0.05 * i, fulmine.bind(Dati.suolo(qui.x + cos(a) * d, qui.z + sin(a) * d), colore, 11.0, 3.2, 0.32, false))
			if forte:
				_dopo(0.12, taglio.bind(qui + Vector3(0, 1.5, 0), da.r + 1.0, colore.lightened(0.35), raggio * 1.15, TAU, 0.34, 0.25))
				anello(qui, colore, raggio * 1.2, 0.6, 0.1)
				scintille(qui + Vector3(0, 1.0, 0), colore, 40, 10.0, 0.6, -6.0)
				scuoti(0.45)
		"slash":
			fendente(da, colore, (3.4 if forte else 2.6) * k, 2.9 if forte else 2.4, 0.3, randf_range(-0.5, 0.5))
			if su != null:
				scintille(su.petto(), colore, 26 if forte else 12, 6.5, 0.4)
				bagliore(su.petto(), colore.lightened(0.4), 3.2 if forte else 1.8, 0.2)
			if forte:
				_dopo(0.08, taglio.bind(qui + Vector3(0, 1.2, 0), da.r, colore.lightened(0.4), 3.9, 2.9, 0.36, randf_range(0.7, 1.1)))
				_dopo(0.16, taglio.bind(qui + Vector3(0, 1.2, 0), da.r, colore, 3.6, 2.6, 0.3, randf_range(-1.1, -0.7)))
				anello(la, colore, 3.2, 0.4)
				crepe(la, colore, 2.4, 1.4)
				scuoti(0.4)
		"lightning":
			if area:
				var quante := (9 if forte else 5) + g * 2
				rune(la, colore, raggio, 1.2)
				for i in range(quante):
					var a := randf() * TAU
					var d := raggio * sqrt(randf())
					_dopo(0.07 * i, fulmine.bind(Dati.suolo(la.x + cos(a) * d, la.z + sin(a) * d), colore, 16.0, 4.5, 0.4, i % 3 == 0))
				anello(la, colore, raggio, 0.7, 0.1)
			else:
				fulmine(la, colore, (20.0 if forte else 15.0) * k, (7.0 if forte else 4.5) * k, 0.5 if forte else 0.38)
				if su != null:
					scintille(su.petto(), colore, 28 if forte else 12, 8.0, 0.5)
			if forte:
				# il colpo potente: fendente carico, tre saette di contorno, onda d'urto
				fendente(da, colore.lightened(0.3), 3.6, 2.9, 0.32, randf_range(-0.4, 0.4))
				for i in range(3):
					var a := TAU * i / 3.0 + randf()
					_dopo(0.08 + 0.06 * i, fulmine.bind(Dati.suolo(la.x + cos(a) * 2.2, la.z + sin(a) * 2.2), colore.lightened(0.2), 13.0, 3.5, 0.3, false))
				anello(la, colore, 5.0, 0.55)
				scuoti(0.6)
		"quake":
			var centro := la if tipo == "strike" else qui
			var r := raggio if area else 3.5
			anello(centro, colore, r, 0.6, 0.22)
			anello(centro, colore.darkened(0.3), r * 0.7, 0.45, 0.3)
			crepe(centro, colore.lerp(Color(1.0, 0.55, 0.2), 0.5), r * 0.9, 2.6)
			polvere(centro, r, 30 if forte else 16)
			bagliore(centro + Vector3(0, 0.5, 0), colore.lightened(0.3), r * 1.2, 0.25)
			if tipo == "strike":
				fendente(da, colore, 3.0, 2.4, 0.3, 1.3)
			if forte:
				_dopo(0.15, anello.bind(centro, colore.lightened(0.3), r * 1.35, 0.6, 0.1))
			scuoti(0.7 if forte else 0.4)
		"bolt":
			bagliore(mano, colore, 1.6, 0.2)
			if area:
				proiettile(mano, la + Vector3(0, 0.6, 0), colore, 26.0, 0.3, _esplosione.bind(la, colore, raggio))
			elif su != null:
				proiettile(mano, su, colore, 30.0, (0.34 if forte else 0.22) * k, anello.bind(la, colore, (2.8 if forte else 1.5) * k, 0.35))
				if forte:
					for i in range(2):
						_dopo(0.08 * (i + 1), proiettile.bind(mano + Vector3(randf_range(-0.6, 0.6), 0.4, 0), su, colore.lightened(0.3), 26.0, 0.16, Callable(), false))
		"arrow":
			if su != null:
				proiettile(mano, su, colore, 46.0, 0.1, Callable(), false)
				if forte:
					scia(qui, la, colore, 0.8, 0.45)
					scia(qui, la, colore.lightened(0.6), 0.25, 0.3)
					anello(la, colore, 2.6, 0.35)
					crepe(la, colore, 1.8, 1.2)
		"rain":
			rune(la, colore, raggio, 1.3)
			anello(la, colore, raggio, 0.9, 0.08)
			for i in range((16 if forte else 10) + g * 3):
				var a := randf() * TAU
				var d := raggio * sqrt(randf())
				_dopo(0.05 * i, _freccia_dal_cielo.bind(Dati.suolo(la.x + cos(a) * d, la.z + sin(a) * d), colore, forte))
		"heal":
			colonna(la, colore, 1.0 if not area else raggio * 0.6, 5.0, 1.0)
			rune(la, colore, raggio if area else 1.9, 1.1)
			spirale(la, colore, 0.9 if not area else raggio * 0.5, 2.6, 0.9)
			scintille(la + Vector3(0, 0.6, 0), colore, 18, 2.2, 1.0, 3.0)
		"shield":
			colonna(la, colore, 1.1, 3.2, 0.9)
			rune(la, colore, 1.9, 1.0)
			bagliore(la + Vector3(0, 1.3, 0), colore, 3.4, 0.4)
		"mark", "taunt":
			if su != null:
				rune(la, colore, 2.0, 0.9)
				colonna(la, colore, 0.6, 5.0, 0.6)
				bagliore(su.testa(), colore, 1.8, 0.3)
				scintille(su.testa(), colore, 10, 3.0, 0.5)
		_:
			# aure e potenziamenti; un fx sconosciuto finisce qui senza errori
			_aura(c)


# ------------------------------------------------------------------ gradi di padronanza
func _esplosione(pos: Vector3, colore: Color, raggio: float) -> void:
	anello(pos, colore, raggio, 0.5, 0.16)
	bagliore(pos + Vector3(0, 0.8, 0), colore.lightened(0.4), raggio * 1.3, 0.3)
	scintille(pos + Vector3(0, 0.6, 0), colore, 30, 8.0, 0.6, -5.0)
	lampo(pos + Vector3(0, 1.5, 0), colore, 5.0, raggio * 2.0, 0.3)


func _freccia_dal_cielo(p: Vector3, colore: Color, esplode: bool) -> void:
	proiettile(p + Vector3(randf_range(-1, 1), 14.0, randf_range(-1, 1)), p + Vector3(0, 0.2, 0), colore, 60.0, 0.08, anello.bind(p, colore, 2.2 if esplode else 0.9, 0.3), false)


## Colpo andato a segno: scintille e un piccolo bagliore sul bersaglio.
func colpo(su: Entita, critico: bool) -> void:
	scintille(su.petto(), Color(1.0, 0.8, 0.4) if critico else Color(1.0, 0.92, 0.75), 14 if critico else 6, 5.5 if critico else 3.0, 0.3, -12.0, 0.2 if critico else 0.15)
	if critico:
		bagliore(su.petto(), Color(1.0, 0.9, 0.6), 2.2, 0.18)


func salita_livello(chi: Entita) -> void:
	Salita.parti(self, chi)


# ------------------------------------------------------------------ la Cadenza (cadenza.gd)
## La serie si chiude: i fili si sono stretti sul nemico (corde.gd) e sbocciano. Trucioli d'oro in tutte le direzioni, petali di giada e d'oro che si staccano e
## cadono, e la luce torna a chi l'ha tesa: tante gocce quanti erano i fili, che si alzano, girano al largo e gli si tuffano nel petto.
func chiusa(chi: Entita, su: Entita, note: int) -> void:
	var p := (su if su != null else chi).petto()
	var col: Color = Pezzi.PUNTI.get(String(chi.info.get("cls", "lama")), Color(1.0, 0.8, 0.4))
	var oro := Color(1.0, 0.66, 0.16)
	var k := float(clampi(note, 1, 5))
	bagliore(p, oro, 1.8 + 0.6 * k, 0.18)
	bagliore(p, col, 2.6 + 0.8 * k, 0.36)
	scintille(p, oro, 14 + int(8 * k), 8.0 + 1.6 * k, 0.55, -11.0, 0.24)
	petali(p, Color(0.16, 0.72, 0.46), 5 + int(3 * k), 0.5, 1.1, -1.5, Vector2(0.13, 0.30), false, oro)
	petali(p, Color(1.0, 0.70, 0.20), 4 + int(2 * k), 0.4, 1.0, -1.2, Vector2(0.10, 0.24), false, oro)
	lampo(p, oro, 2.4 + 0.9 * k, 8.0, 0.24)
	scuoti(0.10 + 0.05 * k)
	for i in range(int(k)):
		var a := TAU * i / k + 0.4
		_dopo(0.06 + 0.06 * i, _luce_torna.bind(p + Vector3(sin(a), 0.2, cos(a)) * 0.4, a, chi, oro if i % 2 == 0 else col))


func _luce_torna(da: Vector3, verso: float, chi: Entita, col: Color) -> void:
	if not is_instance_valid(chi):
		return
	var n := LuceTorna.new()
	n.fx = self
	n.chi = chi
	n.col = col
	n.da = da
	n.largo = da + Vector3(sin(verso) * 1.9, 1.7 + 0.35 * sin(verso * 2.0), cos(verso) * 1.9)
	n.position = da
	add_child(n)


## Una luce che torna a casa: una goccia con la coda, su una strada che si alza, gira al largo e scende sempre più svelta.
class LuceTorna:
	extends Node3D
	const DURA := 0.62
	const GROSSA := 0.075
	var fx: Effetti
	var chi: Entita
	var col := Color.WHITE
	var da := Vector3.ZERO
	var largo := Vector3.ZERO
	var _t := 0.0

	func _ready() -> void:
		var mi := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = GROSSA
		s.height = GROSSA * 3.0
		s.radial_segments = 14
		s.rings = 7
		mi.mesh = s
		var m := Tecniche.mat(col, col.lightened(0.22), 0.8, 1.5, 1.1 / GROSSA)
		m.set_shader_parameter("fase", 0.3)
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		Tecniche.coda_luce(self, col, col.lightened(0.35), GROSSA * 17.0, GROSSA * 2.8, GROSSA * 0.4)

	func _process(dt: float) -> void:
		if not is_instance_valid(chi) or not is_instance_valid(fx):
			queue_free()
			return
		_t += dt / DURA
		var casa := chi.petto()
		if _t >= 1.0:
			fx.bagliore(casa, col, 1.1, 0.2)
			fx.scintille(casa, col, 5, 3.4, 0.32)
			queue_free()
			return
		var u := _t * (0.55 + 0.45 * _t * _t)          # si stacca piano, arriva di corsa
		var qui := da.lerp(largo, u).lerp(largo.lerp(casa, u), u)
		var corsa := qui - position
		position = qui
		if corsa.length() > 0.004:
			basis = Tecniche.base(corsa, Vector3.UP)


## Presa nel suo varco (la situazione che quella tecnica premia: cadenza.gd): il colpo passa il nemico da parte a parte. Una lama di luce lo attraversa e resta un istante
## nell'aria, e tre schegge del colore della classe gli escono dalla schiena. Con un colpo ad area lo fanno solo i primi tre.
var _varchi := [0, 0.0]
func varco(chi: Entita, su: Entita) -> void:
	if chi == null or su == null:
		return
	var ora := Time.get_ticks_msec() / 1000.0
	if ora - float(_varchi[1]) > 0.25:
		_varchi = [0, ora]
	_varchi[0] = int(_varchi[0]) + 1
	var p := su.petto()
	var col: Color = Pezzi.PUNTI.get(String(chi.info.get("cls", "lama")), Color(1.0, 0.8, 0.4))
	var oro := Color(1.0, 0.74, 0.28)
	bagliore(p, oro, 2.4, 0.18)
	if int(_varchi[0]) > 3:
		return
	var verso := (su.global_position - chi.global_position) * Vector3(1, 0, 1)
	verso = verso.normalized() if verso.length() > 0.05 else Vector3(sin(chi.r), 0, cos(chi.r))
	var lato := verso.cross(Vector3.UP)
	var alto := Vector3(0, p.y - su.global_position.y - 0.9, 0)          # la striscia sta già a novanta centimetri da terra
	var prima := su.global_position - verso * (su.raggio + 1.3) + alto
	var oltre := su.global_position + verso * (su.raggio + 3.4) + alto
	scia(prima, oltre, col, 1.9, 0.42)
	scia(prima + verso * 0.3, oltre - verso * 0.5, oro, 0.75, 0.34)
	for i in range(3):
		var q := float(i - 1)
		var da := p + verso * 0.2 + lato * 0.12 * q
		var a := p + verso * (su.raggio + 3.4 - 0.6 * absf(q)) + lato * 1.15 * q + Vector3(0, 0.55 - 0.45 * absf(q), 0)
		Tecniche._scheggia_vola(self, da, a, oro if i == 1 else col, Color(1.0, 0.95, 0.82), 0.95 if i == 1 else 0.7, 15.0)
	scintille(p + verso * (su.raggio + 0.2), oro, 18, 10.0, 0.42, -9.0, 0.24)
	lampo(p, oro, 3.4, 7.0, 0.2)
	scuoti(0.16)


## Ha perso il passo: polvere sotto il piede che scivola, niente di più. È la mancanza di luce a dirlo.
func inciampo(chi: Entita) -> void:
	if chi == null:
		return
	polvere(chi.global_position + Vector3(0, 0.05, 0), 0.75, 9)
	schegge(chi.global_position + Vector3(0, 0.1, 0), 4, 2.4)


## Il contrattempo: il colpo del nemico gli torna addosso. Un lampo d'acciaio fra i due, schegge verso chi l'aveva caricato, un anello d'aria.
func contrattempo(chi: Entita, su: Entita) -> void:
	if chi == null or su == null:
		return
	var verso := (su.global_position - chi.global_position).normalized()
	var in_mezzo := su.petto() - verso * (su.raggio + 0.25)
	var argento := Color(0.70, 0.88, 1.0)
	var oro := Color(1.0, 0.76, 0.30)
	bagliore(in_mezzo, Color.WHITE, 2.6, 0.12)
	bagliore(in_mezzo, argento, 4.6, 0.32)
	scintille(in_mezzo, argento, 34, 11.0, 0.5, -9.0, 0.2)
	scintille(in_mezzo, oro, 18, 7.0, 0.6, -9.0, 0.16)
	lampo(in_mezzo, argento, 6.5, 12.0, 0.25)
	Tecniche.onda(self, in_mezzo, verso, argento, oro, 0.4, 3.4, 0.34, 0.10)
	for i in range(5):
		_dopo(0.02 * i, scia_aria.bind(in_mezzo + Vector3(randf_range(-0.5, 0.5), randf_range(-1.0, 0.3), randf_range(-0.5, 0.5)), su.petto() + verso * randf_range(1.6, 3.2) + Vector3(randf_range(-0.9, 0.9), randf_range(-0.9, 0.7), randf_range(-0.9, 0.9)), argento if i % 2 == 0 else oro, 0.35, 0.3))
	scuoti(0.42)
