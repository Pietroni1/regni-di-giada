extends Node3D
## Una mappa lontana senza server: terreno, piante, luoghi, col sole, la luna, la nebbia e la passata finale del gioco (Cielo e Tenebra sono
## quelli veri: qui al posto del gioco c'è un segnaposto). Un minuto invece dei dieci di una partita.
##   tools/banco/scena.sh prova_mappa nome --mappa=selva|distesa|vestigia|lago|arena [--ore=13,22] [--tempo=sereno|nebbia|pioggia…]
##         --viste=nome:x:su:z:tx:tsu:tz,…   da dove si guarda e che cosa (coordinate della mappa, metri sopra il suolo)
##         [--giro=x:z]                      invece delle viste: otto direzioni da quel punto, a 2,6 m da terra
##         [--aria=sangue|gelo|aurora…]      il cielo e l'aria di un'altra zona (Tenebra.TAVOLOZZE): «sangue» sono i tre Regni
## Esce una foto per vista e ora nella cartella del banco.

class Segnaposto extends Node:
	var cielo: Cielo
	var cam: Camera3D
	var me: Entita
	var mondo: Node3D
	var ents := {}
	var _zona_amb := ""
	func nome_zona() -> String:
		return ""

var _arg := {}
var _finto := Segnaposto.new()


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and a.contains("="):
			var kv := a.substr(2).split("=", true, 1)
			_arg[kv[0]] = kv[1]
	Cielo.subito = true
	Impostazioni.qualita = int(_arg.get("qualita", "2"))
	# ambiente e sole: gli stessi della scena del gioco
	var st := (load("res://scene/principale.tscn") as PackedScene).get_state()
	for i in range(st.get_node_count()):
		var n: Node = null
		match String(st.get_node_name(i)):
			"Ambiente":
				n = WorldEnvironment.new()
			"Sole":
				n = DirectionalLight3D.new()
		if n == null:
			continue
		for p in range(st.get_node_property_count(i)):
			n.set(st.get_node_property_name(i, p), st.get_node_property_value(i, p))
		n.name = st.get_node_name(i)
		add_child(n)
	_giro.call_deferred()


func _giro() -> void:
	var id := String(_arg.get("mappa", "selva"))
	var d: Dictionary = Mappe.definizioni()[id]
	add_child(_finto)
	_finto.cam = Camera3D.new()
	_finto.cam.fov = float(_arg.get("fov", "60"))
	_finto.cam.far = 620.0
	add_child(_finto.cam)
	_finto.cam.current = true
	_finto.me = Entita.new()
	add_child(_finto.me)
	_finto.mondo = Node3D.new()
	add_child(_finto.mondo)
	_finto.cielo = Cielo.new()
	_finto.cielo.gioco = _finto
	add_child(_finto.cielo)
	var ten := Tenebra.new()
	ten.gioco = _finto
	add_child(ten)
	add_child(TerraLontana.crea(id))
	_finto._zona_amb = id
	var we: WorldEnvironment = $Ambiente
	ten.zona(id, false, "", we, we.environment)
	if _arg.has("aria"):
		ten._meta = String(_arg.aria)
	_finto.mondo.visible = false
	var viste: Array = []
	if _arg.has("giro"):
		var c := String(_arg.giro).split_floats(":")
		for k in range(8):
			var a := k * TAU / 8.0
			viste.append(["%03d" % (k * 45), c[0], 2.6, c[1], c[0] + sin(a) * 40.0, 5.5, c[1] + cos(a) * 40.0])
	else:
		for v in String(_arg.get("viste", "arrivo:0:2.6:-128:0:8:-60")).split(","):
			var p := v.split(":")
			viste.append([p[0], float(p[1]), float(p[2]), float(p[3]), float(p[4]), float(p[5]), float(p[6])])
	var centro := Vector2(float(d.cx), float(d.cz))
	for ora in String(_arg.get("ore", "13,22")).split(","):
		_finto.cielo._su_cielo({"h": float(ora), "g": 0.0, "m": {id: String(_arg.get("tempo", "sereno"))}})
		for v in viste:
			_finto.me.x = centro.x + v[1]
			_finto.me.z = centro.y + v[3]
			var suolo := Mappe.altezza(_finto.me.x, _finto.me.z)
			_finto.me.global_position = Vector3(_finto.me.x, suolo, _finto.me.z)
			_finto.cam.global_position = Vector3(_finto.me.x, suolo + v[2], _finto.me.z)
			_finto.cam.look_at(Vector3(centro.x + v[4], suolo + v[5], centro.y + v[6]))
			for i in range(int(_arg.get("attesa", "14"))):           # la nebbia volumetrica si assesta in una dozzina di fotogrammi
				await RenderingServer.frame_post_draw
			var f := "%s/%s_%s.png" % [String(_arg.get("cartella", ".")), v[0], ora]
			get_viewport().get_texture().get_image().save_png(f)
			print("foto: ", f)
	get_tree().quit()
