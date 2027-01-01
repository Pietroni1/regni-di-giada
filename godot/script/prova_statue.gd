extends Node3D
## Le statue senza server, montate dalle stesse funzioni del gioco, di giorno e di notte, da vicino e da lontano.
##   tools/banco/scena.sh prova_statue nome [--cosa=re0,re1,re2,re3,dolente,rotta,giurato,leone,leonessa,mano,drago,fenice,tigre,guerriero,guardiano,corvi,png:registro,png:forestiero:cieco]
##         (--cosa=oggetto:albero_storto,oggetto:runica_alta: le forme di modelli/oggetti.glb una per una; --cosa=scena:tombe:3,scena:ossa:1: un oggetto della
##         scenografia col suo seme, com'è montato nel mondo; --passo=1 ci mette accanto una sagoma alta un metro e ottanta; --neve=1 innevati)
##         (--cosa=spauracchio:1 … 5 montati, spauracchio:0 la testa a metà, confine:covone, confine:viso_2…: le forme di modelli/confine.glb)
##         [--ora=giorno|notte|tutte, oppure cripta|custode|forgia: l'aria, le luci e la passata finale di quella Prova] [--giri=25,180] (da che parte si guarda, gradi) [--dist=1.0] (1 = figura intera; 0.4 da vicino) [--alza=0.0] [--sopra=0.10] (0.5 = come guarda chi gioca)
## Esce una foto per statua, ora e giro nella cartella del banco. La luce è alla buona: quella vera si giudica nel gioco.

const TUTTE := "re0,re1,re2,re3,dolente,rotta,giurato,leone,leonessa,mano,drago,fenice,tigre,guerriero,guardiano"

var _arg := {}
var _cam: Camera3D
var _sole: DirectionalLight3D
var _amb: Environment
var _we: WorldEnvironment
var _nella_prova: Node = null


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and a.contains("="):
			var kv := a.substr(2).split("=", true, 1)
			_arg[kv[0]] = kv[1]
	position = Vector3(87.3, 0.0, -70.6)          # lontano dall'origine, come nel mondo: all'origine il seme degli shader vale zero e certi difetti non si vedono
	var we := WorldEnvironment.new()
	_amb = Environment.new()
	_amb.background_mode = Environment.BG_COLOR
	_amb.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_amb.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = _amb
	add_child(we)
	_we = we
	_sole = DirectionalLight3D.new()
	_sole.shadow_enabled = true
	_sole.directional_shadow_max_distance = 60.0
	add_child(_sole)
	var prato := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(200, 200)
	prato.mesh = pl
	prato.material_override = Edifici.mat(Color(0.22, 0.27, 0.17), 0.95)
	add_child(prato)
	_cam = Camera3D.new()
	_cam.fov = 40.0
	_cam.far = 300.0
	add_child(_cam)
	_cam.current = true
	_giro.call_deferred()


## [la cosa, quanto è alta (metri), quanto è larga]
func _fai(chi: String) -> Array:
	var g := Node3D.new()
	add_child(g)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var M := {"pietra": Edifici.pietra(Color(0.34, 0.33, 0.37)), "scura": Edifici.pietra(Color(0.2, 0.2, 0.24)), "chiara": Edifici.pietra(Color(0.47, 0.45, 0.48)), "muschio": Edifici.mat(Color(0.2, 0.36, 0.18), 0.95),
		"lume": Edifici.lume(Vestigia.VIOLA, 3.2, 0.3), "candela": Edifici.lume(Color(1.0, 0.8, 0.5), 3.0, 0.2), "cera": Edifici.mat(Color(0.62, 0.58, 0.5), 0.8)}
	if chi.begins_with("png:"):          # png:registro, png:forestiero:cieco: chi sta nei villaggi, vestito come nel gioco (entita.gd)
		var e := Entita.new()
		e.id = 2
		e.tipo = "n"
		e.info = {"role": chi.split(":")[1], "kd": String(_arg.get("regno", "fenice")), "n": chi}
		if chi.split(":").size() > 2:
			e.info["fo"] = chi.split(":")[2]
		var fig := e._png()
		e.free()
		g.add_child(fig)
		return [g, 1.95, 1.2]
	if chi.begins_with("lucciola:"):          # lucciola:0:1 (tipo e fascia del nodo): la lucciola di chi raccoglie, nel suo primo giro; col tempo che si vuole: --fotogrammi=14
		var io := Node3D.new()
		g.add_child(io)
		Edifici.cilindro(0.22, 0.24, 1.8, Vector3(0, 0.9, 0), Edifici.mat(Color(0.16, 0.13, 0.13)), io, 16)
		var finto := Finto.new()
		finto.me = io
		var l := Raccolta.Lucciola.new()
		l.gioco = finto
		var t: Color = Raccolta.LUCI[int(chi.split(":")[1])][int(chi.split(":")[2])]
		l.colore = Color.from_hsv(t.h, clampf(t.s * 1.25, 0.62, 0.92), 1.0)
		l.verso = g.global_position + Vector3(30, 0, 0)
		g.add_child(l)
		l.position = Vector3(1.2, 0.6, 0.8)
		return [g, 2.4, 4.0]
	if chi.begins_with("banco:"):          # banco:vuoto, banco:kin …, banco:tuo (un giocatore con la casata): i banchi del mercato (banco_mercato.gd)
		var chi_e := chi.split(":")[1]
		var ban = null
		if chi_e == "tuo":
			ban = {"n": "Yumi", "s": [1, 1, 7, 1], "g": [{"id": "arco_40", "up": 5, "r": 3}, {"id": "gemma_giada_2", "r": 0}, {"id": "essenza_celeste"}, {"id": "elmo_drago", "r": 2, "up": 3}, {"id": "spada_ferro", "r": 4, "up": 7}]}
		elif chi_e != "vuoto":
			ban = {"n": chi_e, "f": chi_e, "g": (Dati.gioco.FORESTIERI[chi_e].vende as Array).map(func(v: Array) -> Dictionary: return {"id": v[0]})}
			if chi_e == "cieco":
				ban.g = [{"id": "spada_ferro", "r": 3, "up": 4}, {"id": "spada_giada", "r": 3, "up": 6}, {"id": "bastone_40", "r": 3, "up": 3}, {"id": "pugnali_40", "r": 3, "up": 5}]
			if chi_e == "moneta":
				ban.g.append_array([{"id": "sacchetto_chiuso"}, {"id": "sacchetto_chiuso"}])
		g.add_child(BancoMercato.crea(ban))
		return [g, 2.7, 3.4]
	if chi.begins_with("spauracchio:"):          # spauracchio:1 … 5: quelli del campo di miglio (incontri_confine.gd); spauracchio:0 la testa lasciata a metà, sul ceppo
		var quale := int(chi.split(":")[1])
		g.add_child(IncontriConfine.spauracchio(quale) if quale > 0 else IncontriConfine.a_meta())
		return [g, 3.0 if quale > 0 else 1.7, 2.0]
	if ":" in chi:
		var parti := chi.split(":")
		if parti[0] == "confine":
			IncontriConfine.forme()
		if parti[0] == "oggetto" or parti[0] == "confine":
			Scolpiti.crea(parti[1], g, Vector3.ZERO, 0.0, 1.0, {"altro_luce": Color(0.4, 0.85, 1.0)} if parti[1].begins_with("runica") else {}, 0.0)
		else:
			rng.seed = int(parti[2]) if parti.size() > 2 else 7
			g.add_child(Scenografia._fai(parti[1], rng))
		var ab := AABB()
		for q in g.find_children("*", "MeshInstance3D", true, false):
			if (q as MeshInstance3D).mesh is not QuadMesh:
				var suo := g.global_transform.affine_inverse() * (q as MeshInstance3D).global_transform * (q as MeshInstance3D).get_aabb()
				ab = suo if ab.size == Vector3.ZERO else ab.merge(suo)
		if _arg.has("neve"):
			for q in g.find_children("*", "MeshInstance3D", true, false):
				(q as MeshInstance3D).material_override = Scolpiti.innevata((q as MeshInstance3D).material_override)
		if _arg.has("passo"):
			Edifici.cilindro(0.22, 0.24, 1.8, Vector3(ab.position.x - 0.5, 0.9, 0), Edifici.mat(Color(0.5, 0.3, 0.3)), g, 16)
		return [g, maxf(ab.end.y, 0.5), maxf(ab.size.x, ab.size.z)]
	match chi:
		"re0", "re1", "re2", "re3":
			Vestigia._re(g, int(chi.substr(2)), M, rng, [])
			return [g, 9.0, 5.0]
		"dolente", "rotta":
			for seme in range(200):          # il caso decide se ha la testa: si cerca un seme che dia quella chiesta
				rng.seed = seme
				if (rng.randf() < 0.35) == (chi == "rotta"):
					break
			rng.seed = rng.seed
			g.add_child(Scenografia._statua(rng))
			return [g, 3.6, 1.8]
		"giurato":
			var tempio: GDScript = load("res://script/luogo_tempio.gd")
			tempio.forme()
			tempio._giurato(g, Vector3.ZERO, Vector3(-4.6, 0, 1.5))
			return [g, 7.0, 6.0]
		"leone", "leonessa":
			var l := LagoSacro.new()
			l._leone(g, M, chi == "leonessa")
			l.free()
			g.rotation.y = PI
			return [g, 4.0, 2.4]
		"mano":
			Statue.crea("mano", {"colore": Color(0.42, 0.44, 0.45), "muschio": 1.0, "colature": 0.9, "crepe": 0.6}, g)
			return [g, 10.0, 9.0]
		"drago", "fenice", "tigre":
			g.add_child(Edifici.centro_piazza(chi, {"drago": Color(0.2, 0.6, 0.5), "fenice": Color(0.8, 0.3, 0.2), "tigre": Color(0.8, 0.7, 0.4)}[chi]))
			return [g, 4.6, 3.0]
		"corvi":                 # i tre posati, i tre in volo e i due pipistrelli di corvi.gd
			Edifici.cilindro(0.05, 0.07, 2.6, Vector3(0, 0.62, 0), Edifici.legno(Color(0.24, 0.18, 0.13)), g, 8).rotation.z = PI / 2.0
			for k in range(8):
				var u := MeshInstance3D.new()
				var posato: bool = k < 3
				var topo: bool = k > 5
				u.mesh = Corvi.forma("posato" if posato else ("pipistrello" if topo else "volo"))
				var m := Corvi._materiale(Corvi.MEMBRANA if topo else Corvi.PENNE, 17.0 if topo else 8.5, 0.70 if topo else 0.55, false)
				m.set_shader_parameter("orbita", false)
				m.set_shader_parameter("posato", posato)
				m.set_shader_parameter("fase_libera", 0.13 * k)
				u.material_override = m
				u.position = Vector3(-0.8 + 0.75 * k, 0.69, 0) if posato else (Vector3(-0.7 + 1.4 * (k - 6), 2.75, 0) if topo else Vector3(-1.45 + 1.45 * (k - 3), 1.75 + 0.2 * (k % 2), -0.3))
				u.scale = Vector3.ONE * (0.6 if topo else 1.0)
				u.rotation.y = 0.6 * k
				g.add_child(u)
			return [g, 3.0, 3.6]
		_:
			var pietra: Dictionary = Cripta.PIETRE["bronzo" if chi == "guardiano" else "terracotta"]
			Statue.crea(chi, pietra.merged({"fiamma": Vector4(0, 0.12, 0.62, 2.5), "fiamma_colore": Color(1.0, 0.70, 0.38)}), g)
			return [g, 2.1, 1.0]


## Dentro una Prova i colori caldi si accendono molto più che qui: aria, torce (o i bracieri della sala del custode) e passata finale sono quelle vere.
func _prova(ora: String, alta: float, a: float) -> void:
	if _nella_prova != null:
		_nella_prova.queue_free()
	_nella_prova = Node.new()
	add_child(_nella_prova)
	var id := "forgia" if ora == "forgia" else "cripta"
	var tema: Dictionary = Cripta.TEMI[id]
	RenderingServer.global_shader_parameter_set(&"notte", 1.0)
	_we.environment = Cripta.ambiente(id)
	_sole.visible = false
	for sx in [-1.0, 1.0]:
		var l := OmniLight3D.new()
		l.light_color = tema.boss if ora == "custode" else tema.lume
		l.omni_range = 7.0 * alta / 2.1
		l.light_energy = 1.5
		l.position = Basis(Vector3.UP, a) * Vector3(sx * 0.95 * alta, (0.55 if ora == "custode" else 1.05) * alta, 0.75 * alta)
		_nella_prova.add_child(l)
	var strato := CanvasLayer.new()
	strato.layer = -1
	_nella_prova.add_child(strato)
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	var m := ShaderMaterial.new()
	m.shader = preload("res://shader/tenebra_post.gdshader")
	var tv: Dictionary = Tenebra.NOTTE_BASE.merged(Tenebra.TAVOLOZZE[id], true)
	for k in ["ombra", "mezzo", "luce", "forza", "soglia", "colore", "contrasto", "scuro", "fondo", "bordi", "nitidezza"]:
		if tv.has(k):
			m.set_shader_parameter(k, tv[k])
	r.material = m
	strato.add_child(r)


func _giro() -> void:
	for chi in String(_arg.get("cosa", TUTTE)).split(","):
		var fatta := _fai(chi)
		var alta: float = fatta[1]
		for ora in (["giorno", "notte"] if String(_arg.get("ora", "giorno")) == "tutte" else [String(_arg.get("ora", "giorno"))]):
			var buio: bool = ora == "notte"
			RenderingServer.global_shader_parameter_set(&"notte", 1.0 if buio else 0.0)
			_amb.background_color = Color(0.05, 0.08, 0.20) if buio else Color(0.55, 0.72, 0.92)
			_amb.ambient_light_color = Color(0.36, 0.44, 0.80) if buio else Color(0.72, 0.80, 0.95)
			_amb.ambient_light_energy = 0.85 if buio else 0.7
			_sole.light_color = Color(0.66, 0.76, 1.0) if buio else Color(1.0, 0.94, 0.84)
			_sole.light_energy = 0.8 if buio else 1.45
			for q in String(_arg.get("giri", "25,180")).split(","):
				var a := deg_to_rad(float(q))
				_sole.rotation = Vector3(-0.72, a + 0.85, 0)
				if ora in ["cripta", "custode", "forgia"]:
					_prova(ora, alta, a)
				var guarda := Vector3(0, alta * 0.48 + float(_arg.get("alza", "0")), 0)
				var lontano := maxf(alta, float(fatta[2]) * 0.8) * 1.62 * float(_arg.get("dist", "1.0"))
				_cam.position = guarda + Vector3(sin(a), float(_arg.get("sopra", "0.10")), cos(a)) * lontano
				_cam.look_at(global_position + guarda)
				for i in range(int(_arg.get("fotogrammi", "4"))):
					await RenderingServer.frame_post_draw
				var f := "%s/%s_%s_%s.png" % [String(_arg.get("cartella", ".")), chi.replace(":", "_"), ora, q.replace("-", "m")]
				get_viewport().get_texture().get_image().save_png(f)
				print("foto: ", f)
		(fatta[0] as Node3D).queue_free()
		await get_tree().process_frame
	get_tree().quit()


## Quello che una cosa del gioco chiede al gioco, quando il gioco non c'è: dove sta chi gioca.
class Finto:
	extends RefCounted
	var me: Node3D
