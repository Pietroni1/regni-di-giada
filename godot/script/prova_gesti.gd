extends Node3D
## Banco dei gesti d'attacco: il personaggio vero, con armatura, arma, scie e stoffe, fa un gesto dentro il suo albero di animazione (partendo dalla
## guardia, come in gioco) e se ne fa un foglio: una fila di istanti visti di spalle e una visti di lato.
##   tools/banco/scena.sh prova_gesti lama --gesti=spada_1,squarcio --classe=lama [--sesso=f] [--grado=3] [--istanti=12] [--colonne=6] [--arma=bow]
##        [--viste=dietro,lato,fronte] [--corsa=1: mentre corre] [--sella=1: sul destriero] [--da=0.2 --a=0.7] [--cella=240] [--zoom=1]
##   Esce una foto per gesto in $BANCO/foto/<nome>/.   --film=1: i gesti in fila a tempo vero, fotogrammi per ffmpeg (FPS=30).

const VISTE := {"spalle": [0.0, 20.0], "dietro": [22.0, 16.0], "lato": [90.0, 3.0], "fronte": [205.0, 8.0], "sinistra": [-90.0, 3.0]}

var _arg := {}
var _p: Personaggio
var _e: Entita = null             # con --sella: il cavaliere col suo destriero
var _riquadri: Array = []         # [SubViewport, Camera3D]


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and a.contains("="):
			var kv := a.substr(2).split("=", true, 1)
			_arg[kv[0]] = kv[1]
	_luci()
	var classe := String(_arg.get("classe", "lama"))
	var donna := String(_arg.get("sesso", "m")) == "f"
	var g := clampi(int(_arg.get("grado", "3")), 0, 4)
	var arma := String(_arg.get("arma", {"lama": "sword", "ombra": "daggers", "mietitore": "scythe", "negromante": "staff"}.get(classe, "sword")))
	var info := {"cls": classe, "sx": "f" if donna else "m", "kd": "drago", "asp": Aspetto.di_classe(classe, donna)}
	if g > 0:
		info["b"] = "corazza_%d" % [5, 15, 25, 40][g - 1]
	for id in Dati.ITEMS:
		if String(Dati.ITEMS[id].get("wt", "")) == arma:
			info["w"] = id
	var sella := _arg.has("sella")
	if sella:
		# un cavaliere vero, col suo destriero (--sella=20: il livello; 1 = uno qualunque), fermo sul piano del banco
		_e = Entita.da_info(info.merged({"id": 1, "k": "p", "n": "", "x": 0.0, "z": 0.0, "r": 0.0, "lvl": 40, "hp": 100, "mhp": 100}), true)
		add_child(_e)
		_e.set_process(false)
		_e.position = Vector3.ZERO
		_e.in_sella(int(_arg.sella) if int(_arg.sella) > 1 else 12)
		_p = _e.corpo
	else:
		_p = Entita.figura_giocatore(info, false)
		add_child(_p)
	var lato := int(_arg.get("cella", "240"))
	for v in String(_arg.get("viste", "dietro,lato")).split(","):
		var sv := SubViewport.new()
		sv.size = Vector2i(lato, lato)
		sv.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(sv)
		var cam := Camera3D.new()
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.size = (5.0 if sella else 3.9) / float(_arg.get("zoom", "1"))
		sv.add_child(cam)
		var voce: Array = VISTE[v]
		var gira := deg_to_rad(float(voce[0]))
		var su := deg_to_rad(float(voce[1]))
		var mira := Vector3(0, 1.35 if not sella else 2.0, 0.2)
		# gira = 0: di spalle; 90: dalla sua destra
		cam.position = mira + Vector3(-sin(gira) * cos(su), sin(su), -cos(gira) * cos(su)) * 8.0
		cam.look_at_from_position(cam.position, mira)
		cam.current = true
		_riquadri.append([sv, cam])
	_lavora()


func _avanza(dt: float) -> void:
	var v := 6.5 if _arg.has("corsa") else 0.0
	if _e != null:
		_e.velocita = v
		_e.passo_sella(dt)
	else:
		_p.muovi(v, dt)


func _passa(secondi: float) -> void:
	var fatto := 0.0
	while fatto < secondi - 0.0001:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		_avanza(dt)
		fatto += dt


func _lavora() -> void:
	await _passa(0.5)
	var cartella := String(_arg.get("cartella", "user://"))
	var n := int(_arg.get("istanti", "12"))
	var film := _arg.has("film")
	var foto := 0
	for gesto in String(_arg.get("gesti", "spada_1")).split(","):
		if not _p.player.has_animation(gesto):
			print("manca il gesto ", gesto)
			continue
		var m := Gesti.di(gesto)
		var dura := _p.player.get_animation(gesto).length
		var da := float(_arg.get("da", "0"))
		var a := float(_arg.get("a", str(dura)))
		var segno := Gesti.segno(gesto)
		var tempi: Array = []
		for i in range(n):
			tempi.append(lerpf(da, a, float(i) / maxi(n - 1, 1)))
		if segno >= da and segno <= a and not film:          # più istanti attorno al colpo
			tempi.clear()
			for i in range(n):
				var u := float(i) / maxi(n - 1, 1)
				tempi.append(_fitto(u, da, a, segno))
		_p.fai("guardia_x")
		_p._fine_gesto = Gesti.ora()                         # in guardia
		await _passa(0.6)
		var lato: int = _riquadri[0][0].size.x
		var col := int(_arg.get("colonne", "6"))
		var righe := ceili(float(n) / col)
		var foglio := Image.create(lato * mini(col, n), lato * righe * _riquadri.size(), false, Image.FORMAT_RGB8)
		_p.fai(gesto)
		var t := 0.0
		var i := 0
		while i < n if not film else t < dura + 0.35:
			await get_tree().process_frame
			var dt := get_process_delta_time()
			_avanza(dt)
			t += dt
			if film or t >= float(tempi[i]) - dt * 0.5:
				for r in _riquadri:
					(r[0] as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE
				await RenderingServer.frame_post_draw
				for v in range(_riquadri.size()):
					var im: Image = (_riquadri[v][0] as SubViewport).get_texture().get_image()
					im.convert(Image.FORMAT_RGB8)
					if film:
						if v == 0:
							foto += 1
							im.save_png("%s/f%04d.png" % [cartella, foto])
						continue
					if not m.is_empty() and absf(t - segno) < dt * 0.6:
						for x in range(lato):
							for y in range(4):
								im.set_pixel(x, y, Color(1.0, 0.35, 0.2))
					foglio.blit_rect(im, Rect2i(0, 0, lato, lato), Vector2i((i % col) * lato, (v * righe + floori(float(i) / col)) * lato))
				i += 1
		if not film:
			foglio.save_png("%s/%s.png" % [cartella, gesto])
			print("foglio ", gesto, " ", tempi.map(func(x: float) -> String: return "%.2f" % x))
	get_tree().quit()


## Istanti più fitti vicino al colpo: metà del foglio sta fra 0,15 s prima e 0,15 s dopo.
func _fitto(u: float, da: float, a: float, segno: float) -> float:
	var p0 := maxf(da, segno - 0.15)
	var p1 := minf(a, segno + 0.15)
	if u < 0.25:
		return lerpf(da, p0, u / 0.25)
	if u < 0.7:
		return lerpf(p0, p1, (u - 0.25) / 0.45)
	return lerpf(p1, a, (u - 0.7) / 0.3)


func _luci() -> void:
	RenderingServer.global_shader_parameter_set("notte", 0.0)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.20, 0.23, 0.30)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.72, 0.78, 0.92)
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 6.0
	we.environment = env
	add_child(we)
	var sole := DirectionalLight3D.new()
	sole.rotation_degrees = Vector3(-50, 205, 0)
	sole.light_energy = 1.25
	sole.shadow_enabled = true
	add_child(sole)
	var terra := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(12, 12)
	terra.mesh = pm
	var tm := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = "shader_type spatial;\nvarying vec3 q;\nvoid vertex() { q = VERTEX; }\nvoid fragment() { vec2 g = abs(fract(q.xz * 2.0 + 0.5) - 0.5); float r = 1.0 - smoothstep(0.012, 0.03, min(g.x, g.y)); ALBEDO = mix(vec3(0.17, 0.20, 0.17), vec3(0.32, 0.36, 0.32), r); ROUGHNESS = 1.0; }"
	tm.shader = sh
	terra.material_override = tm
	add_child(terra)
