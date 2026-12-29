extends SceneTree
## Vedi shader_veloce.sh.
func _init() -> void:
	for f in OS.get_cmdline_user_args():
		print("== ", f)
		var s := load(f) as Shader
		if s != null:
			RenderingServer.get_shader_parameter_list(s.get_rid())
	print("== uno rotto apposta")
	var r := Shader.new()
	r.code = "shader_type spatial;\nvoid fragment() { ALBEDO = vec4(1.0); }\n"
	RenderingServer.get_shader_parameter_list(r.get_rid())
	quit()
