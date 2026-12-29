extends Node3D
## Banco dei tre Esattori, senza server: la figura intera nella notte, con chi gioca sotto per la misura.
##   godot --path godot res://scene/anteprima_esattori.tscn --fixed-fps 30 -- --chi=omote|nanashi|kotoba --cartella=… "--viste=nome:x,y,z:x,y,z[;…]" [--dopo=1.5] [--com=1] [--faccia=2] [--batti=0.8] [--io=z] [--vis=lineamenti] [--sesso=f] [--battuta=chi:testo] [--tutti=1]
var _arg := {}
var e: Esattori
var cam: Camera3D


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and a.contains("="):
			var kv := a.substr(2).split("=", true, 1)
			_arg[kv[0]] = kv[1]
	var chi := String(_arg.get("chi", "omote"))
	var we := WorldEnvironment.new()
	var env := Environment.new()
	var mat := ProceduralSkyMaterial.new()
	mat.sky_top_color = Color(0.010, 0.016, 0.060)
	mat.sky_horizon_color = Color(0.05, 0.08, 0.24)
	mat.ground_horizon_color = Color(0.03, 0.04, 0.12)
	mat.ground_bottom_color = Color(0.01, 0.015, 0.05)
	mat.sun_angle_max = 0.0
	var cielo := Sky.new()
	cielo.sky_material = mat
	env.background_mode = Environment.BG_SKY
	env.sky = cielo
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.55, 0.85)
	env.ambient_light_energy = 0.62
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_intensity = 0.9
	env.glow_bloom = 0.10
	env.glow_hdr_threshold = 0.95
	env.fog_enabled = true
	env.fog_light_color = Color(0.05, 0.08, 0.3)
	env.fog_density = 0.0042
	env.fog_sky_affect = 0.0
	we.environment = env
	add_child(we)
	RenderingServer.global_shader_parameter_set("notte", 1.0)
	var luna := DirectionalLight3D.new()
	luna.rotation_degrees = Vector3(-42, 28, 0)
	luna.light_energy = 0.85
	luna.light_color = Color(0.82, 0.88, 1.0)
	add_child(luna)
	var terra := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(400, 400)
	terra.mesh = pm
	var tm := StandardMaterial3D.new()
	tm.albedo_color = Color(0.10, 0.14, 0.10)
	tm.roughness = 1.0
	terra.material_override = tm
	add_child(terra)
	var opz := {"volto": {"modello": "base_donna" if _arg.get("sesso", "m") == "f" else "base_uomo", "asp": {}}}
	if _arg.has("vis"):                          # --vis=6,-4,…: i lineamenti scelti da chi gioca, per vedere se il volto grande è davvero il suo
		opz.volto.asp = {"vis": Array(String(_arg.vis).split_floats(","))}
	if chi == "omote" and _arg.get("copia", "1") == "1":
		var c := Entita.da_info({"id": 2, "k": "p", "n": "", "x": 0.0, "z": 0.0, "r": 0.0, "cls": "lama", "sx": String(_arg.get("sesso", "m")), "kd": "fenice", "lvl": 40, "hp": 100, "mhp": 100, "w": "spada_gru", "b": "armatura_nubi"}, false)
		c.set_process(false)
		opz["copia"] = c
	e = Esattori.crea(chi, opz)
	add_child(e)
	e.comparsa = float(_arg.get("com", "1"))
	if _arg.has("tutti"):                        # la scena del 63, dal punto di vista di chi gioca (a z = 96)
		for q: Array in [["omote", -0.50, 40.0], ["nanashi", 0.50, 50.0]]:
			var a := PI + float(q[1]) * -1.0
			var f := Esattori.crea(q[0], {})
			f.position = Vector3(sin(a) * float(q[2]), 0, 96.0 + cos(a) * float(q[2]))
			f.rotation.y = a + PI
			add_child(f)
			f.comparsa = 1.0
	if _arg.has("faccia"):
		e.cambia_faccia(int(_arg.faccia))
	if _arg.has("io"):
		var io := Entita.da_info({"id": 1, "k": "p", "n": "", "x": 0.0, "z": float(_arg.io), "r": PI, "cls": "lama", "sx": "m", "kd": "fenice", "lvl": 40, "hp": 100, "mhp": 100, "w": "spada_gru", "b": "armatura_nubi"}, true)
		add_child(io)
		io.position.y = 0.0
		io.set_process(false)
		e.guarda = Vector3(0, 1.6, float(_arg.io))
	if _arg.has("battuta"):
		# --battuta=chi:testo: le bande e la battuta come nel gioco (apparizioni.gd)
		var a := Apparizioni.new()
		add_child(a)
		var chi_b := String(_arg.battuta).get_slice(":", 0)
		a._bande = 1.0
		a._chi_parla = Apparizioni.NOMI.get(chi_b, chi_b)
		a._tinta = Apparizioni.TINTE.get(chi_b, Color.WHITE)
		a._battuta = String(_arg.battuta).get_slice(":", 1)
		a._scritto = 999.0
	cam = Camera3D.new()
	cam.fov = float(_arg.get("fov", "55"))
	cam.far = 900.0
	add_child(cam)
	cam.current = true
	_scatta.call_deferred()


func _guarda(v: PackedStringArray) -> void:
	var p := v[1].split_floats(",")
	var m := v[2].split_floats(",")
	cam.position = Vector3(p[0], p[1], p[2])
	cam.look_at(Vector3(m[0], m[1], m[2]))


func _scatta() -> void:
	var viste := String(_arg.get("viste", "intero:0,2.6,40:0,12,0")).split(";")
	_guarda(viste[0].split(":"))
	await get_tree().create_timer(float(_arg.get("dopo", "1.2"))).timeout
	if _arg.has("batti"):
		e.batti()
		await get_tree().create_timer(float(_arg.batti)).timeout
	for t in viste:
		var v := t.split(":")
		_guarda(v)
		for i in range(3):
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(String(_arg.get("cartella", "user://")).path_join(v[0] + ".png"))
		print("foto: ", v[0])
	if _arg.has("pesa"):
		print("disegni ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " triangoli ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	get_tree().quit()
