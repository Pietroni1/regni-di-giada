class_name Equip
## Armi in mano ed effetti dell'equipaggiamento: forma delle armi per tipo e grado, presa calcolata sulla posa a riposo,
## scia dei colpi, bagliore e particelle per livello di potenziamento, aura dell'armatura.

## Livelli di potenziamento dell'arma: dal più alto. c1/c2 = colori, quante = particelle.
const LIVELLI := [
	{"min": 15, "nome": "leggenda", "c1": Color(1.0, 0.75, 0.25), "c2": Color(1.0, 0.38, 0.88), "quante": 46},
	{"min": 12, "nome": "tempesta", "c1": Color(0.69, 0.38, 1.0), "c2": Color(0.44, 0.69, 1.0), "quante": 30},
	{"min": 9, "nome": "fuoco", "c1": Color(1.0, 0.63, 0.13), "c2": Color(1.0, 0.25, 0.06), "quante": 22},
	{"min": 7, "nome": "gelo", "c1": Color(0.38, 0.75, 1.0), "c2": Color(0.75, 0.94, 1.0), "quante": 14},
]
const RARITA := [Color(0, 0, 0, 0), Color(0.42, 0.85, 0.42), Color(0.35, 0.63, 1.0), Color(0.75, 0.44, 1.0), Color(1.0, 0.6, 0.19)]

static var _alone: GradientTexture2D = null
static var _favilla: GradientTexture2D = null
static var _mat_particella: StandardMaterial3D = null
static var _mat_soffice: StandardMaterial3D = null


## Macchia luminosa morbida per particelle e bagliori.
static func alone() -> GradientTexture2D:
	if _alone == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.25, 0.6, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.75), Color(1, 1, 1, 0.18), Color(1, 1, 1, 0)])
		_alone = GradientTexture2D.new()
		_alone.gradient = g
		_alone.fill = GradientTexture2D.FILL_RADIAL
		_alone.fill_from = Vector2(0.5, 0.5)
		_alone.fill_to = Vector2(1.0, 0.5)
		_alone.width = 64
		_alone.height = 64
	return _alone


## Una favilla: un punto netto con un alone appena accennato. Con la macchia morbida le scintille attorno alle figure erano pallini sfocati.
static func favilla() -> GradientTexture2D:
	if _favilla == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.17, 0.28, 0.55, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.95), Color(1, 1, 1, 0.30), Color(1, 1, 1, 0.08), Color(1, 1, 1, 0)])
		_favilla = GradientTexture2D.new()
		_favilla.gradient = g
		_favilla.fill = GradientTexture2D.FILL_RADIAL
		_favilla.fill_from = Vector2(0.5, 0.5)
		_favilla.fill_to = Vector2(1.0, 0.5)
		_favilla.width = 64
		_favilla.height = 64
	return _favilla


## La pelle delle particelle che fanno luce. Fino a trenta centimetri sono faville nette; più grandi (vampe, sbuffi) restano macchie morbide.
static func mat_particella(misura := 0.1) -> StandardMaterial3D:
	if misura >= 0.3:
		if _mat_soffice == null:
			_mat_soffice = mat_particella().duplicate()
			_mat_soffice.albedo_texture = alone()
		return _mat_soffice
	if _mat_particella == null:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.vertex_color_use_as_albedo = true
		m.albedo_texture = favilla()
		m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		_mat_particella = m
	return _mat_particella


static func livello(up: int) -> Dictionary:
	for l in LIVELLI:
		if up >= int(l.min):
			return l
	return {}


## Tema degli effetti: cambia con la classe (dal tipo d'arma) e con il potenziamento (+7, +9, +12, +15).
## Lama = fulmine (saette e scintille), Ombra = ombra e veleno (fumo scuro, gocce), Mietitore = sangue (fiamme rosse e basse),
## Negromante = ossa (fuochi verdi in orbita). Restituisce { nome, stile, c1, c2, quante, passo } o {}.
const TEMI := {
	"fulmine": [[Color(0.45, 0.8, 1.0), Color(0.85, 0.96, 1.0)], [Color(0.25, 0.5, 1.0), Color(0.7, 0.9, 1.0)],
			[Color(0.68, 0.42, 1.0), Color(0.95, 0.75, 1.0)], [Color(1.0, 0.84, 0.35), Color(0.72, 0.5, 1.0)]],
	"ombra": [[Color(0.45, 0.9, 0.55), Color(0.1, 0.22, 0.14)], [Color(0.3, 0.95, 0.35), Color(0.08, 0.2, 0.08)],
			[Color(0.82, 0.3, 0.95), Color(0.2, 0.06, 0.3)], [Color(1.0, 0.22, 0.32), Color(0.28, 0.04, 0.1)]],
	"fiamma": [[Color(1.0, 0.75, 0.3), Color(1.0, 0.42, 0.1)], [Color(1.0, 0.45, 0.1), Color(1.0, 0.15, 0.05)],
			[Color(0.4, 0.75, 1.0), Color(0.85, 0.95, 1.0)], [Color(1.0, 0.86, 0.4), Color(1.0, 0.5, 0.15)]],
	"astrale": [[Color(0.45, 0.9, 1.0), Color(0.82, 1.0, 1.0)], [Color(1.0, 0.6, 0.85), Color(1.0, 0.86, 0.95)],
			[Color(0.7, 0.55, 1.0), Color(0.45, 0.8, 1.0)], [Color(1.0, 0.95, 0.75), Color(0.6, 0.8, 1.0)]],
	"sangue": [[Color(0.85, 0.16, 0.08), Color(0.5, 0.03, 0.02)], [Color(1.0, 0.12, 0.05), Color(0.6, 0.02, 0.02)],
			[Color(1.0, 0.06, 0.12), Color(0.85, 0.22, 0.05)], [Color(1.0, 0.10, 0.04), Color(1.0, 0.42, 0.10)]],
	"ossa": [[Color(0.45, 0.8, 0.3), Color(0.8, 0.95, 0.6)], [Color(0.35, 0.95, 0.25), Color(0.75, 1.0, 0.5)],
			[Color(0.3, 1.0, 0.45), Color(0.65, 1.0, 0.8)], [Color(0.55, 1.0, 0.2), Color(0.9, 1.0, 0.6)]],
	"brace": [[Color(1.0, 0.66, 0.30), Color(0.75, 0.30, 0.06)], [Color(1.0, 0.52, 0.16), Color(0.85, 0.26, 0.04)],
			[Color(1.0, 0.46, 0.10), Color(1.0, 0.70, 0.28)], [Color(1.0, 0.56, 0.16), Color(1.0, 0.82, 0.42)]],
}
## I temi nati col Mietitore e col Negromante si muovono come due di quelli di prima (fiamme che salgono, lumi in orbita): cambiano i colori e gli oggetti
## alle caviglie (segno_passi.gd).
const MUOVE := {"sangue": "fiamma", "ossa": "astrale", "brace": "fiamma"}
const STILE_DI := {"sword": "fulmine", "daggers": "ombra", "bow": "ombra", "fists": "fiamma", "staff": "ossa", "scythe": "sangue",
		"sword_u": "brace", "daggers_u": "sangue", "bow_u": "ossa"}          # `_u`: le armi uniche ardono del colore del loro Esattore (Personaggio._tema_arma)


static func tema(tipo: String, up: int) -> Dictionary:
	var l := livello(up)
	if l.is_empty():
		return {}
	var passo := 3 if up >= 15 else (2 if up >= 12 else (1 if up >= 9 else 0))
	var stile: String = STILE_DI.get(tipo, "fulmine")
	var c: Array = TEMI[stile][passo]
	return {"nome": l.nome, "stile": MUOVE.get(stile, stile), "segno": stile, "c1": c[0], "c2": c[1], "quante": l.quante, "passo": passo}


## Uno sbuffo di fumo, a fiocchi e con gli orli sfilacciati: con la sfumatura tonda dell'alone il fumo scuro ai piedi sembrava
## una palla nera.
static var _tex_fumo: ImageTexture = null
static func sbuffo() -> ImageTexture:
	if _tex_fumo == null:
		var n := 96
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		var rumore := FastNoiseLite.new()
		rumore.seed = 7
		rumore.frequency = 0.034
		rumore.fractal_octaves = 4
		for y in range(n):
			for x in range(n):
				var r := (Vector2(x + 0.5, y + 0.5) / n * 2.0 - Vector2.ONE).length()
				var f := clampf(rumore.get_noise_2d(x, y) * 0.9 + 0.5, 0.0, 1.0)
				var a := smoothstep(1.05, 0.1, r + (0.5 - f) * 0.9) * smoothstep(0.18, 0.72, f) * smoothstep(1.0, 0.66, r)
				img.set_pixel(x, y, Color(1, 1, 1, a * 0.8))
		_tex_fumo = ImageTexture.create_from_image(img)
	return _tex_fumo


## Materiale per il fumo (non additivo: resta scuro sopra gli sfondi chiari).
static var _mat_fumo: StandardMaterial3D = null
static func mat_fumo() -> StandardMaterial3D:
	if _mat_fumo == null:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.vertex_color_use_as_albedo = true
		m.albedo_texture = sbuffo()
		# senza, le particelle non ancora nate si vedono: nere, opache e tutte nell'origine del corpo (era la «palla nera»)
		m.billboard_keep_scale = true
		m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		_mat_fumo = m
	return _mat_fumo


## Fumo che sta rasente a terra: si dirada prima di toccarla, sennò il cartello che entra nel suolo si vede tagliato in una riga dritta. `alto` è quanto il nodo `p` sta sopra
## al terreno, in metri del mondo.
static var _bassi := {}
static func fumo_basso(p: CPUParticles3D, alto: float) -> void:
	var chiave := roundi(alto * 20.0)
	if not _bassi.has(chiave):
		var m := ShaderMaterial.new()
		m.shader = load("res://shader/fumo_basso.gdshader")
		m.set_shader_parameter("sbuffo", sbuffo())
		m.set_shader_parameter("alto", chiave / 20.0)
		_bassi[chiave] = m
	p.material_override = _bassi[chiave]


## Particelle generiche degli effetti (colore che sfuma da c1 a c2 e sparisce).
static func particelle(genitore: Node3D, quante: int, misura: float, vita: float, c1: Color, c2: Color, alfa := 0.8, fumo := false) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(misura, misura)
	p.mesh = q
	p.material_override = mat_fumo() if fumo else mat_particella(misura)
	p.amount = maxi(1, quante)
	p.lifetime = vita
	p.local_coords = false
	p.spread = 180.0
	p.gravity = Vector3.ZERO
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.2
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	g.colors = PackedColorArray([Color(c1.r, c1.g, c1.b, 0.0), Color(c1.r, c1.g, c1.b, alfa), Color(c2.r, c2.g, c2.b, 0.0)])
	p.color_ramp = g
	if fumo:                     # ogni sbuffo per conto suo: girato, si allarga mentre sale
		p.angle_min = -180.0
		p.angle_max = 180.0
		p.angular_velocity_min = -28.0
		p.angular_velocity_max = 28.0
		var cresce := Curve.new()
		cresce.max_value = 2.0
		cresce.add_point(Vector2(0.0, 0.55))
		cresce.add_point(Vector2(1.0, 1.75))
		p.scale_amount_curve = cresce
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	genitore.add_child(p)
	return p


## Dei due colori di un tema quello più carico: una fiamma del colore chiaro pare una piuma, o cera.
static func _acceso(a: Color, b: Color) -> Color:
	return a if a.s >= b.s else b


## Fa di un getto di particelle un fuoco: lingue strappate in punta (fx_lingua) al posto delle faville. `misura`: larga e alta, in metri.
static func a_lingue(p: CPUParticles3D, misura: Vector2, colore: Color) -> void:
	var q := p.mesh as QuadMesh
	q.size = misura
	q.center_offset.y = misura.y * 0.5 - 0.18         # la base nel punto dove nasce (fx_lingua la alza di 0,18): più giù la tagliava il terreno, dritta
	p.material_override = Effetti.mat_lingua()
	p.color_ramp = Effetti._brace(colore)
	p.angle_min = 0.0
	p.angle_max = 180.0                      # non gira: è il seme della lingua


## Fa di un getto di particelle scintille che schizzano: strisce sottili lungo la loro corsa (fx_favilla). `lunga` in metri.
static func a_strisce(p: CPUParticles3D, larga: float, lunga: float) -> void:
	(p.mesh as QuadMesh).size = Vector2(larga, 1.0)
	p.scale_amount_min = lunga * 0.5
	p.scale_amount_max = lunga
	p.particle_flag_align_y = true
	p.material_override = Effetti.mat_favilla()


## Saette che guizzano fra due punti (o, con raggio > 0, attorno a un corpo): nastri sottili rifatti più volte al secondo.
class Saette:
	extends MeshInstance3D
	var a := Vector3.ZERO
	var b := Vector3.UP
	var quante := 2
	var ampiezza := 0.07
	var spessore := 0.006
	var raggio := 0.0            # > 0: archi verticali in punti a caso su un cerchio (aura del corpo)
	var tinta := Color.WHITE     # alone attorno all'anima chiara
	var _anima := Color.WHITE
	var _t := 0.0

	func _init(colore: Color, alone_ := Color(0, 0, 0, 0)) -> void:
		tinta = alone_ if alone_.a > 0.0 else colore
		mesh = ImmediateMesh.new()
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.vertex_color_use_as_albedo = true
		m.albedo_color = Color(1, 1, 1, 1)
		_anima = Color(colore.r, colore.g, colore.b, 0.9).lightened(0.35)
		material_override = m
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	func _process(dt: float) -> void:
		_t -= dt
		if _t > 0.0:
			return
		_t = randf_range(0.05, 0.13)
		var im := mesh as ImmediateMesh
		im.clear_surfaces()
		if randf() < 0.25:
			return              # un attimo di buio: il guizzo
		var cam := get_viewport().get_camera_3d()
		var occhio := to_local(cam.global_position) if cam != null else Vector3(0, 0, 10)
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in range(quante):
			var da := a
			var verso := b
			if raggio > 0.0:
				var ang := randf() * TAU
				da = Vector3(cos(ang) * raggio, randf_range(0.1, 0.9), sin(ang) * raggio)
				verso = da + Vector3(randf_range(-0.25, 0.25), randf_range(0.5, 1.1), randf_range(-0.25, 0.25))
			var pt := _spezza(da, verso, ampiezza, 3 if raggio > 0.0 else 4)
			_nastro(im, pt, spessore, occhio)
			if randf() < 0.7:         # un ramo che scappa di lato e muore presto
				var i := randi_range(int(pt.size() * 0.25), int(pt.size() * 0.7))
				var via := (verso - da) * randf_range(0.18, 0.34) + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * ampiezza * 1.6
				_nastro(im, _spezza(pt[i], pt[i] + via, ampiezza * 0.5, 2), spessore * 0.55, occhio)
		im.surface_end()

	## La strada del fulmine: si spezza a metà, e poi ogni metà ancora, sempre di meno.
	func _spezza(da: Vector3, verso: Vector3, quanto: float, volte: int) -> PackedVector3Array:
		var pt := PackedVector3Array([da, verso])
		var asse := (verso - da).normalized()
		for v in range(volte):
			var fitti := PackedVector3Array()
			for i in range(pt.size() - 1):
				var fuori := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * quanto
				fitti.append(pt[i])
				fitti.append((pt[i] + pt[i + 1]) * 0.5 + fuori - asse * fuori.dot(asse) * 0.7)
			fitti.append(pt[pt.size() - 1])
			pt = fitti
			quanto *= 0.52
		return pt

	## Un nastro continuo rivolto a chi guarda: l'alone sfuma ai lati, in mezzo corre l'anima chiara, e in punta si assottiglia.
	func _nastro(im: ImmediateMesh, pt: PackedVector3Array, grosso: float, occhio: Vector3) -> void:
		var n := pt.size()
		var lati := PackedVector3Array()
		for i in range(n):
			var verso := pt[mini(i + 1, n - 1)] - pt[maxi(i - 1, 0)]
			lati.append(verso.cross(occhio - pt[i]).normalized() * grosso * (1.0 - 0.72 * pow(float(i) / (n - 1), 1.5)))
		var mezzo := Color(tinta.r, tinta.g, tinta.b, 0.34)
		var niente := Color(tinta.r, tinta.g, tinta.b, 0.0)
		for i in range(n - 1):
			var p := pt[i]
			var q := pt[i + 1]
			for s: float in [-4.2, 4.2]:
				for v: Array in [[p, mezzo], [p + lati[i] * s, niente], [q + lati[i + 1] * s, niente], [p, mezzo], [q + lati[i + 1] * s, niente], [q, mezzo]]:
					im.surface_set_color(v[1])
					im.surface_add_vertex(v[0])
			for v: Vector3 in [p - lati[i], p + lati[i], q + lati[i + 1], p - lati[i], q + lati[i + 1], q - lati[i + 1]]:
				im.surface_set_color(_anima)
				im.surface_add_vertex(v)


## Tiene un'arma lunga (il bastone) quasi a piombo anche se la mano si inclina: così resta dritta a fianco del corpo.
class Piombo:
	extends Node3D
	var quanto := 0.85
	var locale := Basis.IDENTITY       # orientamento «in mano» quando quanto = 0
	var volta := 0.0                   # di quanto gira su sé stessa mentre un gesto la comanda: un'arma col filo da un'altra parte (Personaggio.arma_lunga)

	func _process(_dt: float) -> void:
		var g := get_parent() as Node3D
		if g == null:
			return
		var in_mano := (g.global_basis * locale).orthonormalized()
		var av := in_mano.z - Vector3.UP * in_mano.z.dot(Vector3.UP)
		if av.length() < 0.05:
			av = in_mano.x - Vector3.UP * in_mano.x.dot(Vector3.UP)
		av = av.normalized()
		var dritto := Basis(Vector3.UP.cross(av).normalized(), Vector3.UP, av)
		var sc := g.global_basis.get_scale()
		var q := in_mano.get_rotation_quaternion().slerp(dritto.get_rotation_quaternion(), quanto)
		if volta != 0.0:
			q = q * Quaternion(Vector3.UP, volta * clampf(1.0 - quanto / 0.85, 0.0, 1.0))
		global_basis = Basis(q).scaled(sc)


# ------------------------------------------------------------------ presa
## Nodo dentro il pugno. Assi del nodo: +y = lato del pollice (dove esce la lama), +z = verso le dita.
## Si calcola sulla posa a riposo (braccia aperte, palmo in giù): lì il pollice guarda in avanti (+z dello scheletro).
## inclina: gradi di cui la lama piega verso le dita (positivo) o verso il braccio (negativo) rispetto al pollice.
static func impugna(sk: Skeleton3D, osso: String, inclina := 0.0) -> Node3D:
	var i := sk.find_bone(osso)
	var ba := BoneAttachment3D.new()
	ba.bone_name = osso
	sk.add_child(ba)
	var presa := Node3D.new()
	ba.add_child(presa)
	if i < 0:
		return presa
	var riposo := sk.get_bone_global_rest(i)
	var dita := riposo.basis.y.normalized()
	var pollice := Vector3(0, 0, 1)
	pollice = (pollice - dita * pollice.dot(dita)).normalized()
	var base := Basis(pollice.cross(dita).normalized(), pollice, dita)
	# centro del pugno: a metà del palmo, un poco sotto il dorso della mano
	var centro := riposo.origin + dita * 0.095 + Vector3(0, -0.028, 0)
	base = base * Basis(Vector3.RIGHT, deg_to_rad(inclina))
	presa.transform = riposo.affine_inverse() * Transform3D(base, centro)
	return presa


# ------------------------------------------------------------------ armi
## Forme delle armi (geometria da codice): vedi forme_armi.gd.
const Forme := preload("res://script/forme_armi.gd")

## Inclinazione della presa per tipo (gradi attorno all'asse del palmo): positivo = la lama scende verso le dita.
static var RZ := {"staff": -52.0, "scythe": -52.0}      # rotazione extra dell'arma attorno all'asse delle dita (gradi)
static var INCLINA := {"sword": 48.0, "daggers": 18.0, "bow": -60.0, "staff": -12.0, "scythe": -12.0, "fists": 0.0}

## Posa delle braccia per tipo di arma (vedi posa_arma.gd): dita chiuse, polso ruotato, gomito piegato (gradi).
static var POSE := {
	"sword": {"R": {"curl": 1.0}},
	"daggers": {"R": {"curl": 1.0}, "L": {"curl": 1.0}},
	"fists": {"R": {"curl": 1.0}, "L": {"curl": 1.0}},
	"bow": {"L": {"curl": 1.0, "roll": 60.0, "flex": 30.0}, "R": {"curl": 0.7}},
	"staff": {"R": {"curl": 1.0, "roll": 40.0, "flex": 14.0, "alza": 8.0}},     # braccio lungo il fianco: il bastone poggia a terra
	"scythe": {"R": {"curl": 1.0, "roll": 40.0, "flex": 14.0, "alza": 8.0}},
}


## Corda dell'arco: due tratti che si incontrano nel punto d'incocco; con «tiro» > 0 il punto segue la mano che tira.
class Corda:
	extends Node3D
	var alto := Vector3.ZERO
	var basso := Vector3.ZERO
	var mano: Node3D = null            # nodo della mano destra (la corda va lì quando si tira)
	var arco: Node3D = null
	var tiro := 0.0
	var in_mano := false               # la freccia è nella mano destra (la prende, la porta alla corda), anche prima di tirare
	var _su: MeshInstance3D
	var _giu: MeshInstance3D
	var _freccia: Node3D

	func _init() -> void:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.92, 0.9, 0.8)
		m.roughness = 0.7
		for i in range(2):
			var mi := MeshInstance3D.new()
			var b := BoxMesh.new()
			b.size = Vector3(0.006, 0.006, 1.0)
			mi.mesh = b
			mi.material_override = m
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi)
			if i == 0:
				_su = mi
			else:
				_giu = mi
		# freccia incoccata: asta lungo +z dal punto d'incocco, punta e penne
		_freccia = Node3D.new()
		var asta := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.006
		cm.bottom_radius = 0.006
		cm.height = 0.9
		asta.mesh = cm
		asta.rotation.x = PI / 2
		asta.position.z = 0.45
		asta.material_override = Forme.opaco(Color(0.7, 0.55, 0.3), 0.6)
		_freccia.add_child(asta)
		var punta := MeshInstance3D.new()
		var pc := CylinderMesh.new()
		pc.top_radius = 0.0
		pc.bottom_radius = 0.016
		pc.height = 0.07
		punta.mesh = pc
		punta.rotation.x = PI / 2
		punta.position.z = 0.935
		punta.material_override = Forme.acciaio(Color(0.8, 0.82, 0.86), 0.3)
		_freccia.add_child(punta)
		for k in range(3):
			var penna := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.002, 0.04, 0.1)
			penna.mesh = bm
			penna.position = Vector3(0, 0, 0.07)
			penna.rotation.z = k * TAU / 3.0
			penna.material_override = Forme.opaco(Color(0.85, 0.2, 0.15), 0.8)
			_freccia.add_child(penna)
		_freccia.visible = false
		add_child(_freccia)

	## Corda e freccia seguono le mani: si mettono quando lo scheletro ha finito la posa di questo fotogramma. In `_process` si leggeva
	## la mano del fotogramma prima: quando corre, la freccia restava 15-25 cm indietro.
	func _ready() -> void:
		var n: Node = mano
		while n != null and not n is Skeleton3D:
			n = n.get_parent()
		if n != null:
			(n as Skeleton3D).skeleton_updated.connect(_segui)
			set_process(false)

	func _process(_dt: float) -> void:
		_segui()

	func _segui() -> void:
		var riposo := (alto + basso) * 0.5
		var p := riposo
		if tiro > 0.001 and mano != null and arco != null and mano.is_inside_tree():
			p = riposo.lerp(arco.to_local(mano.global_position), tiro)
		_segmento(_su, alto, p)
		_segmento(_giu, p, basso)
		_freccia.visible = tiro > 0.05 or in_mano
		_freccia.position = p
		_freccia.basis = Basis.IDENTITY
		if in_mano and tiro <= 0.05 and mano != null and mano.is_inside_tree():
			# non ancora incoccata: la tiene la mano, e la punta cerca l'arco man mano che ci arriva
			_freccia.position = arco.to_local(mano.global_position)
			var verso := (Vector3(0, 0, 0.1) - _freccia.position)
			var sua := (arco.global_basis.inverse() * mano.global_basis.y).normalized()
			var d := sua.slerp(verso.normalized(), smoothstep(0.75, 0.3, verso.length())) if verso.length() > 0.05 else sua
			_freccia.basis = Basis(Quaternion(Vector3(0, 0, 1), d.normalized()))

	func _segmento(mi: MeshInstance3D, a: Vector3, b: Vector3) -> void:
		var d := b - a
		var l := d.length()
		if l < 0.001:
			return
		var su := Vector3.UP if absf(d.normalized().dot(Vector3.UP)) < 0.95 else Vector3.RIGHT
		mi.transform = Transform3D(Basis.looking_at(d / l, su) * Basis.from_scale(Vector3(1, 1, l)), (a + b) * 0.5)


## Costruisce le armi in mano. Restituisce i nodi delle armi (ognuno con meta «lama»: [base, punta] in coordinate sue).
static func metti(sk: Skeleton3D, tipo: String, grado: int) -> Array:
	var armi: Array = []
	if sk == null:
		return armi
	grado = clampi(grado, 1, Unici.UNICO)          # il quinto: i pezzi unici
	match tipo:
		"sword":
			var a := impugna(sk, "hand_R", INCLINA.sword)
			var p := Node3D.new()
			a.add_child(p)
			p.rotation.y = PI / 2.0                    # il filo guarda verso le dita (in basso a braccio lungo il fianco), le facce piatte verso l'esterno
			Forme.spada(p, grado)
			armi.append(p)
		"daggers":
			for osso in ["hand_R", "hand_L"]:
				var d := impugna(sk, osso, INCLINA.daggers)
				var p := Node3D.new()
				d.add_child(p)
				p.rotation.y = PI / 2.0
				Forme.pugnale(p, grado, 1.0 if osso == "hand_R" else -1.0)
				armi.append(p)
		"fists":
			for osso in ["hand_R", "hand_L"]:
				var d := impugna(sk, osso, 0.0)
				var p := Node3D.new()
				d.add_child(p)
				Forme.pugni(p, mini(grado, 4), 1.0 if osso == "hand_R" else -1.0)
				armi.append(p)
		"bow":
			var b := impugna(sk, "hand_L", INCLINA.bow)
			var p := Node3D.new()
			b.add_child(p)
			var punte: Array = Forme.arco(p, grado)
			var corda := Corda.new()
			corda.arco = p
			corda.alto = punte[0]
			corda.basso = punte[1]
			corda.mano = impugna(sk, "hand_R", 0.0)
			p.add_child(corda)
			p.set_meta("corda", corda)
			armi.append(p)
		"staff":
			var s2 := impugna(sk, "hand_R", INCLINA.staff)
			var p := Piombo.new()
			p.locale = Basis(Vector3(0, 0, 1), deg_to_rad(RZ.staff))
			s2.add_child(p)
			p.rotation.z = deg_to_rad(RZ.staff)
			var gira: Node3D = Forme.bastone(p, grado, 1.14)
			if gira != null and grado >= 2:
				var tw := gira.create_tween().set_loops()          # (legata a chi gira: tolto lui, finisce anche lei)
				tw.tween_property(gira, "rotation:y", TAU, 9.0 - grado).from(0.0)
			armi.append(p)
		"scythe":
			# tenuta come il bastone; il ferro in cima, il filo a +x
			var s3 := impugna(sk, "hand_R", INCLINA.scythe)
			var p := Piombo.new()
			p.locale = Basis(Vector3(0, 0, 1), deg_to_rad(RZ.scythe))
			s3.add_child(p)
			p.rotation.z = deg_to_rad(RZ.scythe)
			Forme.falce(p, grado, 1.14)
			armi.append(p)
	return armi


# ------------------------------------------------------------------ effetti per livello di potenziamento
## Bagliore, particelle e (al +15) spirali sull'arma. up: potenziamento, rar: rarità (0-4).
static func effetti_arma(arma: Node3D, up: int, rar: int, con_luce: bool, tipo := "sword") -> void:
	var l := tema(tipo, up)
	var punti: Array = arma.get_meta("lama", [Vector3.ZERO, Vector3(0, 1, 0)])
	var base: Vector3 = punti[0]
	var punta: Vector3 = punti[1]
	var centro := (base + punta) * 0.5
	var colore := Color(0, 0, 0, 0)
	if not l.is_empty():
		colore = l.c1
	elif rar >= 1 and up >= 4:
		colore = RARITA[clampi(rar, 0, 4)]
	if colore.a <= 0.0:
		return
	# la lama si accende
	for n in arma.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi != null and mi.has_meta(Forme.ACCENDI) and mi.material_override is ShaderMaterial:
			var ms: ShaderMaterial = mi.material_override.duplicate()
			ms.set_shader_parameter("brace", colore)
			ms.set_shader_parameter("brace_forza", 0.45 if l.is_empty() else (0.8 + 0.13 * (up - 7)))
			mi.material_override = ms
		elif mi != null and mi.has_meta(Forme.ACCENDI) and mi.material_override is StandardMaterial3D:
			var m: StandardMaterial3D = (mi.material_override as StandardMaterial3D).duplicate()
			m.emission_enabled = true
			m.emission = colore
			m.emission_energy_multiplier = 0.45 if l.is_empty() else (0.8 + 0.13 * (up - 7))     # col bloom oltre ~1,3 diventa bianco
			mi.material_override = m
	if l.is_empty():
		return
	# particelle lungo la lama, lasciate indietro nel mondo quando l'arma si muove
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	# armi corte (pugnali, guanti): meno particelle e più piccole, altrimenti coprono l'arma con una macchia bianca
	var lunga := (punta - base).length()
	var corta := clampf(lunga / 1.0, 0.35, 1.0)
	var grande := (0.085 if String(l.nome) != "leggenda" else 0.10) * (0.6 + 0.4 * corta)
	q.size = Vector2(grande, grande)
	p.mesh = q
	p.material_override = mat_particella()
	p.amount = maxi(8, int(float(l.quante) * corta))
	p.lifetime = 0.7
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.03, 0.03, 0.03) + (punta - base).abs() * 0.5
	p.position = centro
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 0.05
	p.initial_velocity_max = 0.4
	p.gravity = Vector3(0, 0.9 if String(l.nome) != "gelo" else -0.5, 0)
	var stile := String(l.stile)
	var passo := int(l.passo)
	match stile:
		"fulmine":      # scintille secche che schizzano e cadono
			p.lifetime = 0.3
			p.initial_velocity_min = 0.8
			p.initial_velocity_max = 2.4
			p.gravity = Vector3(0, -3.5, 0)
		"ombra":        # gocce di veleno che colano
			p.lifetime = 0.9
			p.initial_velocity_max = 0.15
			p.gravity = Vector3(0, -1.4, 0)
		"fiamma":       # fiamme che salgono
			p.lifetime = 0.55
			p.initial_velocity_min = 0.3
			p.initial_velocity_max = 0.9
			p.spread = 25.0
			p.gravity = Vector3(0, 2.6, 0)
		"astrale":      # polvere di stelle che scende lenta
			p.lifetime = 1.3
			p.initial_velocity_max = 0.12
			p.gravity = Vector3(0, -0.25, 0)
	p.scale_amount_min = 0.4
	p.scale_amount_max = 1.2
	var sf := Gradient.new()
	sf.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	sf.colors = PackedColorArray([Color(l.c1.r, l.c1.g, l.c1.b, 0.0), Color(l.c1.r, l.c1.g, l.c1.b, 0.85), Color(l.c2.r, l.c2.g, l.c2.b, 0.0)])
	p.color_ramp = sf
	if stile == "fulmine":
		a_strisce(p, 0.055, 0.26)
	elif stile == "fiamma":
		a_lingue(p, Vector2(0.17, 0.23) * (0.8 + 0.10 * passo), _acceso(l.c1, l.c2))
		p.amount = maxi(6, int(p.amount * 0.6))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arma.add_child(p)
	# lo strato proprio della classe
	match stile:
		"fulmine":
			var sa := Saette.new(l.c2, l.c1)
			sa.a = base
			sa.b = punta
			sa.quante = 1 + (passo + 1) / 2
			sa.ampiezza = 0.05 + 0.02 * passo
			arma.add_child(sa)
		"ombra":
			var fumo := particelle(arma, int(10 + 6 * passo), 0.2 + 0.04 * passo, 1.1, Color(l.c2.r, l.c2.g, l.c2.b), Color(0.02, 0.02, 0.03), 0.55, true)
			fumo.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
			fumo.emission_box_extents = Vector3(0.03, 0.03, 0.03) + (punta - base).abs() * 0.5
			fumo.position = centro
			fumo.gravity = Vector3(0, 0.5, 0)
			fumo.initial_velocity_max = 0.15
		"fiamma":
			if passo >= 2:          # tre comete di chi che girano attorno al pugno (o all'arma)
				var chi := Comete.crea("chi", [Comete.cometa(0.19, 0.0, 1.25, 0.0, 0.26, 0.022, 0.05, Vector2(0.2, 0.0), 0.0),
						Comete.cometa(0.19, 0.0, 1.25, 0.333, 0.26, 0.022, 0.05, Vector2(0.2, 0.0), 1.0), Comete.cometa(0.19, 0.0, 1.25, 0.667, 0.26, 0.022, 0.05, Vector2(0.2, 0.0), 0.0)], l.c2, l.c1, 34.0)
				chi.position = centro
				arma.add_child(chi)
		"astrale":
			# comete in orbita attorno alla cima, ognuna sulla sua strada
			var strade: Array = []
			for k in range(2 + passo):
				var verso := 1.0 if k % 2 == 0 else -1.0
				strade.append(Comete.cometa(0.24 + 0.055 * k, 0.0, verso / (1.7 + 0.45 * k), k / 5.0, 0.24, 0.020, 0.062, Vector2(0.50 * sin(k * 2.4), 0.50 * cos(k * 2.4)), float(k % 2)))
			var cima := Comete.crea("cima%d" % passo, strade, l.c1, l.c2)
			cima.position = punta
			arma.add_child(cima)
	# alone attorno alla lama: steso lungo l'arma (sulle armi corte più tenue)
	var al := MeshInstance3D.new()
	var qa := QuadMesh.new()
	var largo: float = arma.get_meta("largo", 0.5)
	qa.size = Vector2(largo, maxf(largo, lunga * 1.25))
	al.mesh = qa
	var ma := ShaderMaterial.new()
	ma.shader = preload("res://shader/alone_arma.gdshader")
	var vampa := lunga >= 0.6 and tipo != "bow" and tipo != "staff"
	ma.set_shader_parameter("colore", Color(l.c1.r, l.c1.g, l.c1.b, 0.30 + 0.05 * (up - 7) if vampa else (0.22 + 0.04 * (up - 7)) * (0.4 if lunga < 0.6 or tipo == "bow" else 1.0)))
	ma.set_shader_parameter("colore2", l.c2)
	ma.set_shader_parameter("affila", 1.0 if vampa else 0.0)
	al.material_override = ma
	al.transform = Transform3D(Basis(Quaternion(Vector3.UP, (punta - base).normalized())), centro) if lunga > 0.01 else Transform3D(Basis.IDENTITY, centro)
	al.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arma.add_child(al)
	if con_luce and up >= 9:
		var luce := OmniLight3D.new()
		# le armi corte stanno a un palmo dal corpo, e sono due: con la luce di una spada la figura diventava tutta verde
		luce.light_color = (l.c1 as Color).lerp(Color.WHITE, 0.3)
		luce.light_energy = (0.6 + 0.07 * (up - 9)) * (0.3 if lunga < 0.6 else 0.75)
		luce.omni_range = 2.2 if lunga < 0.6 else 3.5
		luce.omni_attenuation = 0.4          # senza il picco a un palmo dalla lama: in sella la spada sta sulle gambe, e tingeva il petto
		luce.light_specular = 0.3
		luce.position = centro
		arma.add_child(luce)
	if String(l.nome) == "leggenda" and lunga >= 0.6:
		# due comete che salgono a spirale lungo la lama (solo sulle armi lunghe)
		var sale := Comete.crea("lama%d" % roundi(lunga * 20.0), [Comete.cometa(0.12, 0.0, 1.1, 0.0, 0.42, 0.018, 0.05, Vector2.ZERO, 0.0, lunga, 1.5),
				Comete.cometa(0.12, 0.0, 1.1, 0.5, 0.42, 0.018, 0.05, Vector2.ZERO, 1.0, lunga, 1.5)], l.c1, l.c2)
		sale.transform = Transform3D(Basis(Quaternion(Vector3.UP, (punta - base).normalized())), base)
		arma.add_child(sale)


## Aura dell'armatura: scintille che salgono dal +9 (o dalla rarità Epica), oggetti attorno alle caviglie dal +12 (segno_passi.gd), di più al +15 o Leggendaria.
static func aura_armatura(corpo: Node3D, bu: int, br: int, tipo := "sword") -> void:
	# il potenziamento dell'armatura decide il passo; una rarità alta vale come un potenziamento
	var vale := maxi(bu, 15 if br >= 4 else (9 if br >= 3 else 0))
	var l := tema(tipo, vale)
	if l.is_empty():
		return
	var passo := int(l.passo)
	var c1: Color = l.c1
	var c2: Color = l.c2
	# ciò che sta a terra ha un nodo suo: in sella resta sul terreno, sotto il cavallo (Personaggio.segni_a_terra)
	var terra: Node3D = (corpo as Personaggio).terra() if corpo is Personaggio else corpo
	# base comune: scintille che salgono attorno ai piedi
	var p := particelle(terra, 10 + 5 * passo, 0.085, 1.6, c1, c2, 0.95)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_radius = 0.75
	p.emission_ring_inner_radius = 0.45
	p.emission_ring_height = 0.2
	p.position.y = 0.2
	p.direction = Vector3.UP
	p.spread = 12.0
	p.initial_velocity_min = 0.5
	p.initial_velocity_max = 1.1
	p.gravity = Vector3(0, 0.25, 0)
	match String(l.stile):
		"fulmine":      # archi che risalgono il corpo
			var sa := Saette.new(c2, c1)
			sa.raggio = 0.55
			sa.quante = 1 + (passo + 1) / 2
			sa.ampiezza = 0.09
			sa.spessore = 0.007
			corpo.add_child(sa)
			p.lifetime = 0.5
			p.initial_velocity_max = 2.2
			a_strisce(p, 0.05, 0.30)
		"ombra":        # fumo scuro che striscia ai piedi
			var fumo := particelle(terra, 14 + 8 * passo, 0.42, 2.0, c2.lerp(c1, 0.18), c2, 0.34, true)
			fumo.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
			fumo.emission_ring_axis = Vector3.UP
			fumo.emission_ring_radius = 0.85
			fumo.emission_ring_inner_radius = 0.45        # attorno ai piedi: in mezzo si ammassava in una macchia nera
			fumo.emission_ring_height = 0.1
			fumo.position.y = 0.15
			fumo.gravity = Vector3(0, 0.25, 0)
			fumo.initial_velocity_max = 0.2
			fumo_basso(fumo, 0.15)
		"fiamma":       # fiamme del chi che salgono dal suolo
			var f := particelle(terra, 12 + 6 * passo, 0.22, 0.75, c1, c2, 0.7)
			a_lingue(f, Vector2(0.24, 0.32) * (0.85 + 0.08 * passo), _acceso(c1, c2))
			f.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
			f.emission_ring_axis = Vector3.UP
			f.emission_ring_radius = 0.7
			f.emission_ring_inner_radius = 0.5
			f.emission_ring_height = 0.1
			f.position.y = 0.1
			f.direction = Vector3.UP
			f.spread = 8.0
			f.initial_velocity_min = 0.3
			f.initial_velocity_max = 0.9
			f.gravity = Vector3(0, 0.8, 0)
		"astrale":      # comete attorno al busto, e una costellazione per diadema
			# (a terra ci sono le lune: SegnoPassi)
			var cose: Array = []
			for k in range(2 + passo):
				var verso := 1.0 if k % 2 == 0 else -1.0
				cose.append(Comete.cometa(0.74 + 0.05 * (k % 3), 0.78 + 0.34 * k, verso / (2.7 + 0.5 * k), k / 4.0, 0.20, 0.024, 0.075, Vector2(0.13 * sin(k * 2.1), 0.13 * cos(k * 2.1)), float(k % 2)))
			var stelle: Array = []
			var n := 7 + 2 * passo                    # sopra la testa le punte della corona sono stelle, unite da un filo
			var su := [0.10, 0.02, 0.13, 0.055, 0.16, 0.0, 0.085, 0.12, 0.03, 0.15, 0.05, 0.11, 0.01]     # storta come una costellazione: alta e bassa a turno era una dentellatura
			for i in range(n):
				var h: float = su[i % su.size()]
				stelle.append([(i + 0.22 * sin(i * 5.1)) / n, 2.36 + h, 0.040 + 0.30 * h])
			cose.append(Comete.costellazione(0.30, 0.045, stelle, true, 0.0045))
			corpo.add_child(Comete.crea("busto%d" % passo, cose, c1, c2))
	if passo >= 2:
		var segno := SegnoPassi.crea(String(l.segno), c1, c2, passo)      # oggetti veri attorno alle caviglie, uno per classe
		if segno != null:
			segno.chi = corpo as Personaggio
			terra.add_child(segno)


## I colori e il motivo delle aure di classe: gli oggetti che girano attorno al corpo li fa `Tecniche.aura`.
const AURE := {
	"grido_guerra": {"c1": Color(1.0, 0.3, 0.12), "c2": Color(1.0, 0.78, 0.25), "stile": "guerra"},
	"velo_ombra": {"c1": Color(0.5, 0.25, 0.85), "c2": Color(0.7, 1.0, 0.35), "stile": "ombra"},
	"ali_corvo": {"c1": Color(0.85, 0.06, 0.05), "c2": Color(1.0, 0.42, 0.25), "stile": "corvi"},
	"aura_anime": {"c1": Color(0.45, 1.0, 0.28), "c2": Color(0.85, 1.0, 0.6), "stile": "anime"},
}

## Cerchio di rune a terra: resta solo per gli obelischi vecchi e per il rito del Tempio, finché non saranno scolpiti anche quelli.
static func cerchio_rune(raggio: float, colore: Color, fisso: bool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(raggio * 2.0, raggio * 2.0)
	mi.mesh = pm
	var m := ShaderMaterial.new()
	m.shader = preload("res://shader/fx_rune.gdshader")
	m.set_shader_parameter("colore", colore)
	m.set_shader_parameter("fisso", 1.0 if fisso else 0.0)
	mi.material_override = m
	mi.position.y = 0.07
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


# ------------------------------------------------------------------ scia dei colpi
## Colore della scia senza potenziamenti: acciaio, ombra, fiamma, astri.
const SCIA_DI := {"sword_u": Color(1.0, 0.74, 0.40), "daggers_u": Color(1.0, 0.40, 0.36), "sword": Color(0.72, 0.86, 1.0), "daggers": Color(0.72, 0.42, 0.98), "fists": Color(1.0, 0.58, 0.22), "staff": Color(0.62, 0.95, 0.50), "scythe": Color(1.0, 0.32, 0.22)}
const SCIA_LUNGA := Color(0.80, 0.88, 1.0)          # le armi lunghe dei mostri: acciaio, non incantesimo


class Scia:
	extends MeshInstance3D
	## La scia del colpo: una falce di luce che segue la punta dell'arma. Fra un fotogramma e l'altro la lama gira anche di
	## 60 gradi: l'arco si ricostruisce facendo ruotare la lama fra le due pose (sennò si vedono teli squadrati), e si
	## accende solo quando la punta corre davvero: niente veli mentre si carica il colpo.
	var vita := 0.17
	var arma: Node3D
	var attiva := false
	var colore := Color(0.72, 0.86, 1.0):
		set(v):
			colore = v
			_mat.set_shader_parameter("colore", v)
	var _campioni: Array = []       # [base, punta, età, forza], dal più nuovo
	var _im := ImmediateMesh.new()
	var _mat := ShaderMaterial.new()
	var _chi := Vector3.INF         # dov'era il personaggio
	## Lo scheletro da aspettare. In `_process` le ossa sono ancora quelle del fotogramma prima: con una spada non si nota, ma il ferro di un mostro fa anche due metri a
	## fotogramma e la scia gli restava staccata dietro. Con questo la lama si prende quando lo scheletro ha finito di muoversi (come la corda dell'arco).
	var scheletro: Skeleton3D = null
	var _passato := 0.0             # tempo passato e non ancora disegnato

	func _init() -> void:
		mesh = _im
		top_level = true
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_mat.shader = preload("res://shader/fx_falce.gdshader")
		material_override = _mat

	func _process(dt: float) -> void:
		if scheletro == null:
			_avanza(dt)
			return
		if not scheletro.skeleton_updated.is_connected(_ossa_ferme):
			scheletro.skeleton_updated.connect(_ossa_ferme)          # qui e non prima: le mani che tengono l'arma si devono essere già legate allo scheletro
		if _passato > 0.0:
			_avanza(_passato)          # nel fotogramma prima lo scheletro non si è mosso: la scia svanisce lo stesso
		_passato = dt

	func _ossa_ferme() -> void:
		var dt := _passato
		_passato = 0.0
		if dt > 0.0 and is_inside_tree():
			_avanza(dt)

	func _avanza(dt: float) -> void:
		if not attiva and _campioni.is_empty():
			_chi = Vector3.INF
			return
		global_transform = Transform3D.IDENTITY
		for c in _campioni:
			c[2] += dt
		while not _campioni.is_empty() and _campioni[-1][2] > vita:
			_campioni.pop_back()
		if attiva and is_instance_valid(arma) and dt > 0.0:
			_campiona(dt)
		_im.clear_surfaces()
		if _campioni.size() >= 2:
			_disegna()

	## Una striscia sola: fra due pose l'impugnatura e la direzione della lama seguono una curva che tiene conto delle pose
	## prima e dopo, così la punta disegna un arco liscio anche con tre o quattro fotogrammi per colpo.
	func _disegna() -> void:
		var n := _campioni.size()
		_im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in range(n - 1):
			var c0: Array = _campioni[maxi(i - 1, 0)]
			var c1: Array = _campioni[i]
			var c2: Array = _campioni[i + 1]
			var c3: Array = _campioni[mini(i + 2, n - 1)]
			var d0: Vector3 = (c0[1] - c0[0]).normalized()
			var d1: Vector3 = (c1[1] - c1[0]).normalized()
			var d2: Vector3 = (c2[1] - c2[0]).normalized()
			var d3: Vector3 = (c3[1] - c3[0]).normalized()
			var lungo: float = (c1[1] - c1[0]).length()
			var largo := maxf(lungo * 0.8, 0.45)          # artigli e pugnali sono corti: la falce resta larga mezzo metro
			var passi := clampi(ceili(d1.angle_to(d2) / 0.07 + (c1[1] as Vector3).distance_to(c2[1]) / 0.3), 1, 16)
			for k in range(passi + (1 if i == n - 2 else 0)):
				var t := float(k) / passi
				var base := (c1[0] as Vector3).cubic_interpolate(c2[0], c0[0], c3[0], t)
				var punta := base + d1.cubic_interpolate(d2, d0, d3, t).normalized() * lungo
				var eta := clampf(lerpf(float(c1[2]), float(c2[2]), t) / vita, 0.0, 1.0)
				var forza := Color(1, 1, 1, lerpf(float(c1[3]), float(c2[3]), t))
				# verso la coda la falce si assottiglia sulla punta
				_im.surface_set_color(forza)
				_im.surface_set_uv(Vector2(0.0, eta))
				_im.surface_add_vertex(punta + (base - punta).normalized() * largo * (pow(1.0 - eta, 0.7) + 0.03))
				_im.surface_set_color(forza)
				_im.surface_set_uv(Vector2(1.0, eta))
				_im.surface_add_vertex(punta)
		_im.surface_end()

	func _campiona(dt: float) -> void:
		var punti: Array = arma.get_meta("lama", [Vector3.ZERO, Vector3(0, 1, 0)])
		var a: Vector3 = arma.global_transform * (punti[0] as Vector3)
		var b: Vector3 = arma.global_transform * (punti[1] as Vector3)
		var chi: Vector3 = (get_parent() as Node3D).global_position
		var mosso := Vector3.ZERO if _chi == Vector3.INF else chi - _chi
		_chi = chi
		if not _campioni.is_empty() and mosso.length() > 2.0:
			_campioni.clear()                # teletrasporto o scatto: niente scia
		if _campioni.is_empty():
			_campioni.push_front([a, b, 0.0, 0.0])
			return
		var veloce := (b - (_campioni[0][1] as Vector3) - mosso).length() / dt
		_campioni.push_front([a, b, 0.0, smoothstep(4.0, 12.0, veloce)])
