extends Node3D
## Le piante senza server: un gruppetto della stessa specie su un prato, da vicino e da lontano, di giorno e di notte.
##   tools/banco/scena.sh prova_piante nome [--specie=ciliegio,pino,acero,bambu,cespuglio] [--ora=giorno|notte|tutte]
##         [--dist=2.5,7,22]  quanto sta lontana la visuale   ·   [--foro=1]  un omino dietro la chioma, col foro aperto come in gioco
## Esce una foto per specie, distanza e ora nella cartella del banco.

var _arg := {}
var _cam: Camera3D
var _sole: DirectionalLight3D
var _amb: Environment


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and a.contains("="):
			var kv := a.substr(2).split("=", true, 1)
			_arg[kv[0]] = kv[1]
	var we := WorldEnvironment.new()
	_amb = Environment.new()
	_amb.background_mode = Environment.BG_COLOR
	_amb.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_amb.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = _amb
	add_child(we)
	_sole = DirectionalLight3D.new()
	_sole.rotation = Vector3(-0.85, 0.7, 0)
	_sole.shadow_enabled = true
	_sole.directional_shadow_max_distance = 60.0
	add_child(_sole)
	var prato := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(200, 200)
	prato.mesh = pl
	prato.material_override = Edifici.mat(Color(0.20, 0.34, 0.14), 0.95)
	add_child(prato)
	_cam = Camera3D.new()
	_cam.fov = 60.0
	_cam.far = 300.0
	add_child(_cam)
	_cam.current = true
	_giro.call_deferred()


func _giro() -> void:
	var radice := (load(Mondo.NATURA) as PackedScene).instantiate()
	var forme := {}
	for n in radice.find_children("*", "MeshInstance3D", true, false):
		forme[String(n.name)] = (n as MeshInstance3D).mesh
	radice.free()
	var chioma := ShaderMaterial.new()
	chioma.shader = load("res://shader/chioma.gdshader")
	var corteccia := ShaderMaterial.new()
	corteccia.shader = load("res://shader/corteccia.gdshader")
	var omino := MeshInstance3D.new()
	omino.mesh = CapsuleMesh.new()
	(omino.mesh as CapsuleMesh).radius = 0.32
	(omino.mesh as CapsuleMesh).height = 1.8
	omino.material_override = Edifici.mat(Color(0.75, 0.2, 0.15), 0.8)
	add_child(omino)
	omino.visible = _arg.has("foro")
	for specie in String(_arg.get("specie", "ciliegio,pino,acero,bambu,cespuglio")).split(","):
		var posti := [[0.0, 0.0, 0.0, 1.0, 0.4], [5.5, 0.0, -4.0, 1.1, 2.0], [-6.0, 0.0, -5.5, 0.9, 4.1], [1.5, 0.0, -11.0, 1.15, 5.2], [-11.0, 0.0, -14.0, 1.0, 1.0], [12.0, 0.0, -13.0, 1.0, 3.0]]
		var gruppo := Node3D.new()
		add_child(gruppo)
		if forme.get(specie + "_tronco") != null:
			Mondo.semina(gruppo, forme[specie + "_tronco"], corteccia, posti, 1.0, 0.0, [], true)
		Mondo.semina(gruppo, forme[specie + "_chioma"], chioma, posti, 1.0, 0.0, Mondo.TINTE[specie], true)
		var cassa: AABB = (forme[specie + "_chioma"] as Mesh).get_aabb()
		var mezzo := cassa.position + cassa.size * 0.5
		for ora in (["giorno", "notte"] if String(_arg.get("ora", "giorno")) == "tutte" else [String(_arg.get("ora", "giorno"))]):
			var buio: bool = ora == "notte"
			RenderingServer.global_shader_parameter_set(&"notte", 1.0 if buio else 0.0)
			_amb.background_color = Color(0.03, 0.05, 0.14) if buio else Color(0.55, 0.72, 0.92)
			_amb.ambient_light_color = Color(0.30, 0.38, 0.72) if buio else Color(0.72, 0.80, 0.95)
			_amb.ambient_light_energy = 0.7 if buio else 0.75
			_sole.light_color = Color(0.62, 0.72, 1.0) if buio else Color(1.0, 0.95, 0.86)
			_sole.light_energy = 0.55 if buio else 1.5
			for d in String(_arg.get("dist", "2.5,7,22")).split(","):
				var dist := float(d)
				if _arg.has("foro"):
					# come in gioco: la visuale dietro e sopra, la chioma in mezzo
					omino.position = Vector3(0, 0.9, -mezzo.y * 0.9)
					_cam.position = Vector3(0, 1.2 + dist * 0.55, omino.position.z + dist)
					_cam.look_at(omino.position + Vector3(0, 0.5, 0))
					RenderingServer.global_shader_parameter_set(&"chi_gioca", Vector4(omino.position.x, 1.2, omino.position.z, 2.3))
					RenderingServer.global_shader_parameter_set(&"da_dove", _cam.global_position)
				else:
					_cam.position = mezzo + Vector3(0.25, 0.15, 1.0).normalized() * (cassa.size.z * 0.5 + dist)
					_cam.position.y = maxf(_cam.position.y, 0.6)
					_cam.look_at(mezzo)
				for i in range(4):
					await RenderingServer.frame_post_draw
				var f := "%s/%s_%s_%s.png" % [String(_arg.get("cartella", ".")), specie, ora, d.replace(".", "")]
				get_viewport().get_texture().get_image().save_png(f)
				print("foto: ", f)
		gruppo.queue_free()
		await get_tree().process_frame
	get_tree().quit()
