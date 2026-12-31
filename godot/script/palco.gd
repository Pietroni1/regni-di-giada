class_name Palco
extends Control
## Un piccolo palco dentro una finestra: una cosa vera del gioco che gira piano nella luce della sua rarità. Lo usano il mercato (i sacchetti di Tre Monete) e i mestieri (quello che si sta per fare,
## e quello che si è appena fatto).
##   Palco.new(misura)       `posa(s)` la mostra e basta · `apri(s)` esce da un sacchetto · `nasce(s)` esce dalla luce, appena fatta

const COLORI := ["d8cdb8", "2fbf4a", "2f7dff", "a040ff", "ff8412"]
var _vp: SubViewport
var _tela: TextureRect
var _sacco: Node3D
var _cosa: Node3D = null
var _luce: OmniLight3D
var _nome: Label
var _corsa: Tween
var _gira := 0.0
var _alone: TextureRect

func _init(misura: Vector2) -> void:
	custom_minimum_size = misura
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_vp.handle_input_locally = false
	add_child(_vp)
	var amb := Environment.new()
	amb.background_mode = Environment.BG_CLEAR_COLOR
	amb.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.ambient_light_color = Color(0.62, 0.58, 0.62)
	amb.ambient_light_energy = 0.8
	amb.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	amb.tonemap_white = 1.7
	var cam := Camera3D.new()
	cam.fov = 21.0
	cam.environment = amb
	_vp.add_child(cam)
	cam.look_at_from_position(Vector3(0.0, 0.86, 3.1), Vector3(0.0, 0.42, 0.0))
	var s := DirectionalLight3D.new()
	s.rotation_degrees = Vector3(-42, -28, 0)
	s.light_color = Color(1.0, 0.92, 0.80)
	s.light_energy = 1.3
	_vp.add_child(s)
	_luce = OmniLight3D.new()
	_luce.position = Vector3(0, 0.5, 0.75)
	_luce.omni_range = 3.0
	_luce.light_energy = 0.0
	_vp.add_child(_luce)
	_sacco = OggettoTerra.in_mostra({"id": "sacchetto_chiuso"})
	_sacco.scale = Vector3.ONE * 1.25
	_vp.add_child(_sacco)
	var luce := GradientTexture2D.new()          # l'alone del colore della rarità, dietro la cosa
	luce.gradient = Gradient.new()
	luce.gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	luce.gradient.colors = PackedColorArray([Color(1, 1, 1, 0.75), Color(1, 1, 1, 0.22), Color(1, 1, 1, 0.0)])
	luce.fill = GradientTexture2D.FILL_RADIAL
	luce.fill_from = Vector2(0.5, 0.5)
	luce.fill_to = Vector2(1.0, 0.5)
	_alone = TextureRect.new()
	_alone.texture = luce
	_alone.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_alone.offset_bottom = -14.0
	_alone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_alone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_alone.modulate.a = 0.0
	add_child(_alone)
	_tela = TextureRect.new()
	_tela.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tela.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tela.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_tela)
	_nome = Pezzi.con_orlo(Stile.scritta("", 20, Stile.ORO_CHIARO, true), 6)
	_nome.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_nome.offset_top = -30.0
	_nome.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_nome)
	resized.connect(_misura)
	visibility_changed.connect(_accendi)

func _ready() -> void:
	_tela.texture = _vp.get_texture()
	_misura()
	_accendi()

func _misura() -> void:
	var s := size * clampf(get_global_transform_with_canvas().get_scale().x, 1.0, 2.0)
	_vp.size = Vector2i(maxi(int(s.x), 8), maxi(int(s.y), 8))

func _accendi() -> void:
	_vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE if is_visible_in_tree() else SubViewport.UPDATE_DISABLED

func _process(dt: float) -> void:
	if _cosa != null and is_visible_in_tree():
		_gira += dt
		_cosa.rotation.y = _gira * 1.1

## La mostra e basta (`s` null: il palco vuoto).
func posa(s) -> void:
	_ferma()
	_sacco.visible = false
	_nome.text = ""
	_luce.light_energy = 0.0
	_alone.modulate.a = 0.0
	if not (s is Dictionary):
		return
	var r := clampi(Oggetti.rarita(s), 0, 4)
	_metti(s)
	_cosa.scale = Vector3.ONE * float(_cosa.get_meta("k"))
	_alone.modulate = Color(Color(String(COLORI[r])), 0.10 + 0.05 * r)


## Il sacchetto si scuote, sbuffa, e quello che c'era dentro sale girando nella luce della sua rarità.
func apri(s: Dictionary) -> void:
	_ferma()
	var r := clampi(Oggetti.rarita(s), 0, 4)
	_nome.text = ""
	_sacco.visible = true
	_sacco.scale = Vector3.ONE * 1.25
	_sacco.rotation = Vector3.ZERO
	_luce.light_energy = 0.0
	_alone.modulate.a = 0.0
	_corsa = create_tween()
	for k in 5 + r:          # più è raro e più si fa aspettare
		_corsa.tween_property(_sacco, "rotation:z", (0.11 + 0.02 * k) * (1.0 if k % 2 == 0 else -1.0), 0.055)
	_corsa.tween_property(_sacco, "scale", Vector3(1.62, 0.86, 1.62), 0.10).set_ease(Tween.EASE_IN)
	_corsa.tween_callback(_sorge.bind(s, Oggetti.nome(s)))


## Appena fatta: un lampo, e la cosa è lì. `scritta`: quello che si legge sotto.
func nasce(s: Dictionary, scritta := "") -> void:
	_ferma()
	_sorge(s, scritta if scritta != "" else Oggetti.nome(s))


func _ferma() -> void:
	if _corsa != null:
		_corsa.kill()
	if _cosa != null:
		_cosa.queue_free()
		_cosa = null


func _metti(s: Dictionary) -> void:
	_cosa = OggettoTerra.in_mostra(s)
	_gira = -0.5
	var alto := maxf(0.2, float(_cosa.get_meta("alto", 0.4)))
	_cosa.set_meta("k", clampf(0.80 / alto, 0.6, 2.4))
	_vp.add_child(_cosa)


func _sorge(s: Dictionary, scritta: String) -> void:
	var r := clampi(Oggetti.rarita(s), 0, 4)
	var c := Color(String(COLORI[r]))
	_sacco.visible = false
	_metti(s)
	_cosa.scale = Vector3.ONE * 0.05
	_luce.light_color = c.lerp(Color.WHITE, 0.25)
	_luce.light_energy = 1.2 + 1.4 * r
	_alone.modulate = Color(c, 0.0)
	_nome.text = scritta
	_nome.add_theme_color_override("font_color", Oggetti.colore(s))
	_nome.modulate.a = 0.0
	Suoni.momento("momento_vittoria") if r >= 4 else Suoni.suona("campanelle" if r >= 2 else "moneta", -5.0)
	_corsa = create_tween()
	_corsa.tween_property(_cosa, "scale", Vector3.ONE * float(_cosa.get_meta("k")), 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_corsa.parallel().tween_property(_nome, "modulate:a", 1.0, 0.25)
	_corsa.parallel().tween_property(_alone, "modulate:a", 0.35 + 0.16 * r, 0.12)
	_corsa.tween_property(_alone, "modulate:a", 0.16 + 0.10 * r, 1.4)
	_corsa.parallel().tween_property(_luce, "light_energy", 0.5 + 0.7 * r, 0.9)
