extends SceneTree
# Fa girare un Node di prova dentro il progetto Godot senza una scena sua, quando gli autoload ci sono già:
#   godot --headless --path godot -s "$PWD/tools/banco/lancia.gd" -- --corpo=/percorso/prova.gd      (percorsi assoluti)
# Finisce quando la prova chiama `get_tree().quit()`. Con --foto=x.png --dopo=N scatta al fotogramma N ed esce.
var _n := 0
var _foto := ""
var _dopo := 6
var _corpo := ""


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--foto="):
			_foto = a.substr(7)
		if a.begins_with("--dopo="):
			_dopo = int(a.substr(7))
		if a.begins_with("--corpo="):
			_corpo = a.substr(8)
	_metti.call_deferred()


func _metti() -> void:
	var s: Variant = load(_corpo)
	if s == null:
		printerr("Prova non trovata: ", _corpo)
		quit(1)
		return
	root.add_child(s.new())


func _process(_d: float) -> bool:
	_n += 1
	if _foto != "" and _n == _dopo:
		root.get_texture().get_image().save_png(_foto)
		return true
	return false
