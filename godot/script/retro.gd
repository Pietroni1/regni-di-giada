class_name Retro
extends Node
## Stile «retro» (prova PSX, `Impostazioni.stile == 2`): un test di grafica a pochi poligoni come sulle console di
## metà anni Novanta. Non cambia modelli né dati: cambia come si disegna.
##  - passata finale `retro_post`: poche righe (pixel quadrati interi), colore a 15 bit con retinatura 4×4;
##  - vertici a scatti: parametro globale `retro_griglia`, letto da tutti gli shader spaziali (shader/retro.gdshaderinc);
##  - pochi poligoni: i modelli importati (personaggi, bestie, destrieri, piante) usano i livelli di dettaglio più
##    poveri già da vicino (`Viewport.mesh_lod_threshold`);
##  - terreno a texel grossi (`Mondo.retro`), niente ombre del sole, niente bagliore, niente antialias, nebbia piatta
##    e vicina con il cielo dello stesso colore;
##  - i corpi con le loro texture passano a `retro_std` (texture senza filtro, mappatura affine): `Retro.corpo`.
## Si accende dalle Impostazioni, con `--stile=2` o col comando `stile 2` del copione.

const RIGHE := 270.0            # righe dell'immagine finta (a 1080p: pixel di 4×4)
const SCATTO := 0.7             # la griglia dei vertici è un po' più grossa dei pixel: il tremolio si vede
const SOGLIA_LOD := 64.0        # pixel di errore concessi ai livelli di dettaglio (1 = il meglio): personaggi a facce
const BESTIE := 6.0             # bestie e destrieri tengono sei volte più dettaglio (sennò diventano schegge)

var _strato: CanvasLayer
var _post: ShaderMaterial
var _acceso := false
var _amb: Dictionary = {}       # ambiente di partenza → la sua copia retro
var _ombre_tolte := false
var _lod_base := 1.0
static var righe := RIGHE       # si può cambiare da riga di comando (--retro_righe=N) per le prove
static var soglia_lod := SOGLIA_LOD   # idem (--retro_lod=N)


static func attivo() -> bool:
	return Impostazioni.stile == 2


func _ready() -> void:
	_strato = CanvasLayer.new()
	_strato.layer = -1
	add_child(_strato)
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_post = ShaderMaterial.new()
	_post.shader = preload("res://shader/retro_post.gdshader")
	r.material = _post
	_strato.add_child(r)
	_strato.visible = false
	_lod_base = get_viewport().mesh_lod_threshold
	get_viewport().size_changed.connect(_misure)
	applica()


## Pixel interi: il lato del pixel grosso è lo schermo diviso per le righe, arrotondato.
func _misure() -> void:
	var vp := get_viewport().get_visible_rect().size
	var lato := maxf(1.0, roundf(vp.y / righe))
	var ris := Vector2(ceilf(vp.x / lato), ceilf(vp.y / lato))
	_post.set_shader_parameter("righe", vp / lato)
	if _acceso:
		RenderingServer.global_shader_parameter_set("retro_griglia", ris.y * SCATTO)


## Accende o spegne tutto secondo `Impostazioni.stile`. `we` e `sole` sono quelli della scena (possono mancare).
func applica(we: WorldEnvironment = null, sole: DirectionalLight3D = null) -> void:
	var si := attivo()
	var vp := get_viewport()
	if si != _acceso:
		_acceso = si
		_strato.visible = si
		if si:
			vp.mesh_lod_threshold = soglia_lod
			vp.msaa_3d = Viewport.MSAA_DISABLED
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
		else:
			vp.mesh_lod_threshold = _lod_base
			RenderingServer.global_shader_parameter_set("retro_griglia", 0.0)
			Impostazioni.applica()
		Mondo.retro = si
	_misure()
	if sole != null:
		if si and sole.shadow_enabled:
			_ombre_tolte = true
			sole.shadow_enabled = false
		elif not si and _ombre_tolte:
			_ombre_tolte = false
			sole.shadow_enabled = true
	if si and we != null and we.environment != null:
		we.environment = _ambiente(we.environment)
		if OS.get_cmdline_user_args().has("--retro_debug"):
			print("RETRO ambiente: sfondo ", we.environment.background_mode, " nebbia ", we.environment.fog_density, " ", we.environment.fog_light_color)


## La copia retro di un ambiente: niente bagliore, nebbia piatta e più vicina, cielo del colore della nebbia.
func _ambiente(base: Environment) -> Environment:
	var k := base.get_instance_id()
	if _amb.has(k):
		return _amb[k]
	for v in _amb.values():
		if v == base:
			return base
	var e := base.duplicate() as Environment
	e.glow_enabled = false
	e.ssao_enabled = false
	var cielo := e.background_mode == Environment.BG_SKY
	var col := e.fog_light_color if e.fog_enabled else Color(0.56, 0.68, 0.84)
	if cielo:
		# all'aperto: il cielo diventa una tinta sola, la stessa in cui svanisce il mondo
		if not e.fog_enabled or col.v < 0.2:
			col = Color(0.56, 0.68, 0.84)
		e.background_mode = Environment.BG_COLOR
		e.background_color = col
		e.sky = null                              # con il cielo ancora attaccato il renderer leggero lo disegna lo stesso
		e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		e.ambient_light_color = col.lerp(Color.WHITE, 0.5)
		e.ambient_light_energy = 0.75
		e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	e.fog_enabled = true
	e.fog_light_color = col
	if cielo:
		e.fog_light_energy = 1.0
	e.fog_density = maxf(e.fog_density * 1.4, 0.009) if cielo else e.fog_density * 1.25
	e.fog_aerial_perspective = 0.0
	e.fog_sun_scatter = 0.0
	e.fog_sky_affect = 0.0
	_amb[k] = e
	return e


## Tiene più dettaglio su un modello (moltiplica la distanza a cui scende di livello).
static func dettaglio(radice: Node, quanto: float) -> void:
	for n in radice.find_children("*", "GeometryInstance3D", true, false):
		(n as GeometryInstance3D).lod_bias = quanto


## Il materiale retro di un corpo con texture (materiale normale del modello importato): texture senza filtro, affine.
static var _corpi: Dictionary = {}
static func corpo(m: Material) -> Material:
	var std := m as BaseMaterial3D
	if std == null:
		return m
	var k := std.get_instance_id()
	if not _corpi.has(k):
		var s := ShaderMaterial.new()
		s.shader = preload("res://shader/retro_std.gdshader")
		s.set_shader_parameter("colore", std.albedo_color)
		s.set_shader_parameter("ruvido", std.roughness)
		if std.albedo_texture != null:
			s.set_shader_parameter("tex", std.albedo_texture)
			s.set_shader_parameter("ha_tex", true)
		_corpi[k] = s
	return _corpi[k]


## Mette ai corpi dipinti di un personaggio il materiale retro (chiamata da Personaggio.umano a stile acceso).
static func vesti_corpo(mi: MeshInstance3D) -> void:
	if mi.mesh == null:
		return
	for si in range(mi.mesh.get_surface_count()):
		var mo := mi.mesh.surface_get_material(si)
		if mo is BaseMaterial3D and (mo as BaseMaterial3D).transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
			mi.set_surface_override_material(si, corpo(mo))
