extends SceneTree
## Scrive i vertici delle armature come li ha messi Godot importando (li riordina): li legge zone_armature.py, che dice a che pezzo appartiene ognuno.
##   godot --headless --path godot -s ../tools/godot/zone_armature.gd -- cartella
func _init() -> void:
	var dove := OS.get_cmdline_user_args()[0]
	for f in ["uomo", "donna"]:
		var s: Node = (load("res://modelli/antiche_%s.glb" % f) as PackedScene).instantiate()
		var w := FileAccess.open("%s/vertici_%s.bin" % [dove, f], FileAccess.WRITE)
		for mi: MeshInstance3D in s.find_children("capo_*", "MeshInstance3D", true, false):
			var v: PackedVector3Array = mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			w.store_pascal_string(String(mi.name))
			w.store_32(v.size())
			w.store_buffer(v.to_byte_array())
		w.close()
		s.free()
	quit()
