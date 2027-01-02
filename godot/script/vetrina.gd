extends Node3D
## Vetrina dei completi: una fila di personaggi della stessa classe, uno per grado d'armatura, senza server.
## Serve a guardare (e fotografare) i completi di tools/blender/completi.py con gli shader del gioco.
##   godot --path godot res://scene/vetrina.tscn -- --classe=lama --sesso=m --posa=fermo|corsa|attacco
##         [--gradi=0,1,2,3,4] [--yaw=0] [--foto=cartella/nome.png] [--zoom=3 --mira=1.45 --fuoco=2]
##   --posa=giro --film=9: corre in tondo, si ferma, colpisce (per guardare mantelli e vesti che si muovono; con --write-movie)
##   --segue=1 [--raggio=7 --lontano=5.4]: la visuale segue la prima figura da dietro, come in gioco
##   --classe=lama,ombra,mietitore,negromante --gradi=4: una figura per classe invece che una per grado (--sessi=m,f,m,f)
##   --varia=cap|tin|pel|occ|bar|seg|tru|volto [--sesso=f --classe=ombra]: una figura per ogni valore di quella voce
##   dell'aspetto (shared/aspetto.js), partendo da quello della classe; [--asp={"seg":3}] fissa altre voci; [--elmo=1] il
##   copricapo del grado in --gradi. --png=maestro,erbe,guardia [--regno=tigre]: i PNG di quei ruoli. Primo piano: --zoom=1 --passo=0.42 --mira=2.1
## Il grado 4 porta anche gli effetti dell'armatura +15 Leggendaria (Equip.aura_armatura, con gli oggetti attorno alle caviglie di segno_passi.gd).
##   --notte=1 (o 0.5): luce di notte e l'uniforme globale `notte` a quel valore   --arma=bow: un'altra arma in mano
##   --antico=0: senza lo stile antico (antico.gd)
##   --armi=spada,pugnale,arco,pugni,bastone,falce --gradi=3,4 [--up=12]: le armi da sole, in fila (con --passo=0.5)

const ARMI := {"lama": "sword", "ombra": "daggers", "mietitore": "scythe", "negromante": "staff"}

var _arg := {}
var _figure: Array = []
var _t := 0.0
var _colpo := 0.0
var _posti: Array = []           # --posa=giro: centro del giro di ogni figura
var _corsa := 0.0                # e quanto hanno corso
var _cam: Camera3D
var _cam_yaw := INF


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and a.contains("="):
			var kv := a.substr(2).split("=", true, 1)
			_arg[kv[0]] = kv[1]
	if String(_arg.get("antico", "1")) != "0":
		Antico.traduci_tutti(true)
	var classi := String(_arg.get("classe", "lama")).split(",")
	var sessi := String(_arg.get("sessi", _arg.get("sesso", "m"))).split(",")
	var gradi: Array = []
	for g in String(_arg.get("gradi", "0,1,2,3,4")).split(","):
		gradi.append(int(g))
	while gradi.size() < classi.size():
		gradi.append(gradi[-1])
	_ambiente()
	var regno := Color(0.16, 0.42, 0.82)
	var passo := float(_arg.get("passo", "1.5"))
	var yaw := float(_arg.get("yaw", "0"))
	if _arg.has("armi"):
		gradi = _rastrelliera(String(_arg.armi).split(","), gradi, passo, yaw)
	elif _arg.has("varia"):
		gradi = _varianti(classi[0], sessi[0], gradi[0], passo, yaw)
	elif _arg.has("png"):
		gradi = _persone(String(_arg.png).split(","), passo, yaw)
	elif _arg.has("indosso"):
		gradi = _indossate(String(_arg.indosso).split(","), passo, yaw)
	for i in range(gradi.size() if not (_arg.has("varia") or _arg.has("png") or _arg.has("armi") or _arg.has("indosso")) else 0):
		_figura(i, gradi, classi[mini(i, classi.size() - 1)], sessi[mini(i, sessi.size() - 1)] == "f", regno, passo, yaw)
	var cam := Camera3D.new()
	cam.fov = 26.0
	var largo := gradi.size() * passo
	var dist := maxf(5.0, largo * 1.02 / (2.0 * tan(deg_to_rad(cam.fov * 0.5)) * 1.78))
	# primo piano: --zoom=3 (distanza divisa), --mira=1.45 (quota guardata), --fuoco=2 (figura al centro, da 0)
	var zoom := float(_arg.get("zoom", "1"))
	var mira := float(_arg.get("mira", "1.2"))
	var cx := 0.0
	if _arg.has("fuoco"):
		cx = (int(_arg.fuoco) - (gradi.size() - 1) / 2.0) * passo
	cam.position = Vector3(cx, mira + float(_arg.get("su", "0.1")), dist / zoom)
	add_child(cam)
	cam.look_at(Vector3(cx, mira, 0))
	cam.current = true
	_cam = cam
	if _arg.has("segue"):
		cam.fov = 48.0
		_sassi()


## Una fila di figure che cambiano in una sola voce dell'aspetto. Risponde con un elenco lungo quante sono le figure.
func _varianti(classe: String, sesso: String, grado: int, passo: float, yaw: float) -> Array:
	var voce := String(_arg.varia)
	var donna := sesso == "f"
	var t := Aspetto.tabelle()
	var elenco: Array = {"cap": Aspetto.capelli_per(donna), "tin": t.tinte, "pel": t.pelli, "occ": t.occhi, "bar": t.barbe, "seg": t.segni,
			"tru": t.trucchi, "volto": t.volti["f" if donna else "m"], "vis": range(12)}[voce]
	var fatti := []
	for i in range(elenco.size()):
		var asp := Aspetto.di_classe(classe, donna)
		if _arg.has("asp"):
			asp.merge(JSON.parse_string(String(_arg.asp)), true)
		match voce:
			"cap": asp.cap = elenco[i].id
			"volto": asp.vis = elenco[i].vis
			"vis":
				asp.vis = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
				asp.vis[i] = int(_arg.get("quanto", "10"))
			_: asp[voce] = i
		var info := {"cls": classe, "sx": sesso, "kd": String(_arg.get("regno", "drago")), "asp": asp}
		if grado > 0:
			info["b"] = "corazza_%d" % [5, 15, 25, 40][clampi(grado, 1, 4) - 1]
		if _arg.has("elmo"):
			info["h"] = "elmo_%d" % [5, 15, 25, 40][clampi(int(_arg.elmo), 1, 4) - 1]
		var p := Entita.figura_giocatore(info, false)
		p.position = Vector3((i - (elenco.size() - 1) / 2.0) * passo, 0, 0)
		p.rotation.y = yaw
		add_child(p)
		_figure.append(p)
		_posti.append(p.position)
		fatti.append(i)
	return fatti


## I PNG di quei ruoli, come nascono nel mondo (Entita._png).
func _persone(ruoli: PackedStringArray, passo: float, yaw: float) -> Array:
	var fatti := []
	for i in range(ruoli.size()):
		var e := Entita.new()
		e.id = i * 2 + int(_arg.get("dado", "0"))
		e.info = {"role": ruoli[i], "kd": String(_arg.get("regno", "drago")), "n": ruoli[i] + str(i), "x": i * 10.0, "z": 0.0}
		var p := e._png()
		e.free()
		p.position = Vector3((i - (ruoli.size() - 1) / 2.0) * passo, 0, 0)
		p.rotation.y = yaw
		add_child(p)
		_figure.append(p)
		_posti.append(p.position)
		fatti.append(i)
	return fatti


func _figura(i: int, gradi: Array, classe: String, donna: bool, regno: Color, passo: float, yaw: float) -> void:
	if classe != "dama" and not _arg.has("tenebra") and not _arg.has("vecchio"):
		# come in gioco: la figura nasce dagli oggetti che porta (--elmo=0 senza copricapo, --armato=0 a mani nude)
		var g0: int = gradi[i]
		var ups := String(_arg.get("up", "15" if g0 >= 4 and not _arg.has("spoglio") else "0")).split(",")
		var u := int(ups[mini(i, ups.size() - 1)])
		var info := {"cls": classe, "kd": String(_arg.get("regno", "fenice")), "sx": "f" if donna else "m", "wu": u, "bu": u, "wr": 4 if u >= 12 else 0, "br": 4 if u >= 12 else 0}
		if _arg.has("hup"):             # --hup=7,9,12,15: solo il copricapo potenziato, uno per figura
			var hh := String(_arg.hup).split(",")
			info["hu"] = int(hh[mini(i, hh.size() - 1)])
		else:
			info["hu"] = u
		for id in Dati.ITEMS:
			var it: Dictionary = Dati.ITEMS[id]
			if int(it.get("tier", 0)) != clampi(g0, 1, 4) or it.has("boss"):
				continue
			if String(it.type) == "body" and g0 > 0 and not info.has("b"):
				info["b"] = id
			elif String(it.type) == "head" and g0 > 0 and String(_arg.get("elmo", "1")) != "0" and not info.has("h"):
				info["h"] = id
			elif String(it.type) == "weapon" and String(it.get("wt", "")) == String(_arg.get("arma", ARMI.get(classe, "sword"))) and String(_arg.get("armato", "1")) != "0" and not info.has("w"):
				info["w"] = id
		info["asp"] = Aspetto.di_classe(classe, donna)
		if _arg.has("gr"):               # --gr='[{"z":{"s":"ombra4"}},{}…]': l'aspetto del Guardaroba, uno per figura
			var gr: Array = JSON.parse_string(String(_arg.gr))
			info["gr"] = gr[mini(i, gr.size() - 1)]
			info["tn"] = (info.gr as Dictionary).get("t", {}).get("dr")
		if _arg.has("aura"):             # --aura=grido_guerra: quella accesa
			info["au"] = String(_arg.aura)
		var f := Entita.figura_giocatore(info, false)
		f.position = Vector3((i - (gradi.size() - 1) / 2.0) * passo, 0, 0)
		f.rotation.y = yaw
		add_child(f)
		_figure.append(f)
		_posti.append(f.position)
		return
	var look: Dictionary = Dati.CLASSES.get(classe, {}).get("look", {})
	var colori := {"stoffa": Dati.colore(look.get("robe", 0x555555)), "stoffa2": Dati.colore(look.get("pants", 0x333333)),
			"fascia": Dati.colore(look.get("trim", 0x8a7a5a)), "regno": regno}
	if _arg.has("tenebra"):
		Impostazioni.stile = 1               # i completi scuri valgono solo con «sempre notte» (Tenebra.scuro)
		colori = Tenebra.colori(classe, regno)
	var modello := String(_arg.get("modello", "base_donna" if donna else "base_uomo"))
	var g: int = gradi[i]
	var wear := Entita.completo(classe, g, colori)
	if _arg.has("tenebra") and Tenebra.ha_modelli(modello, classe):
		wear = {classe + "_base": colori, classe + "_t": colori, classe + "_te": colori}
	if _arg.has("nuovo"):
		# --nuovo=1: i cinque gradi nello stile nuovo (capi `<classe>_n<g>`, tools/blender/completi.py `nuovo`)
		wear = Entita.completo_nuovo(modello, classe, g, colori)
	if classe == "dama":
		# --classe=dama: gli abiti delle PNG donne (gradi 0-2), con le tinte di prova
		wear = {"dama_%d" % g: {"stoffa": [Color(0.55, 0.08, 0.12), Color(0.1, 0.35, 0.45), Color(0.5, 0.06, 0.05)][clampi(g, 0, 2)],
				"stoffa2": Color(0.12, 0.08, 0.1), "fascia": Color(0.1, 0.08, 0.1), "regno": regno}}
	if not _arg.has("nuovo"):          # i completi nuovi hanno i loro stivali
		wear[String(_arg.get("piedi", "sandali"))] = true
	if _arg.has("elmo"):
		# --elmo=1: ogni figura porta il copricapo della classe del suo grado (1-4); --elmo=vecchio: gli elmi di prima
		if String(_arg.elmo) == "vecchio":
			wear[["cappello_paglia", "elmo_bronzo", "elmo_cornuto", "elmo_drago"][clampi(g, 1, 4) - 1]] = true
		else:
			wear["%s_e%d" % [classe, clampi(g, 1, 4)]] = colori
	var p := Personaggio.umano(modello, wear, String(_arg.get("arma", ARMI.get(classe, "sword"))), clampi(g, 1, 4), Color(0.8, 0.56, 0.4), colori.fascia)
	if _arg.has("tenebra"):                    # prova dello stile dark fantasy: copricapo, occhi, mantello e velo
		var acc: Color = Tenebra.ACCENTI.get(classe, Color(0.6, 0.7, 1.0))
		if not Tenebra.ha_modelli(modello, classe):
			Tenebra.trucca(p, classe, acc)
		Tenebra.vela_corpo(p, acc, 0.5, 1.25)
	var stile := String(look.get("hairStyle", "short"))
	if donna and stile in ["topknot", "bald"]:
		stile = "long"
	if _arg.has("elmo"):
		stile = "short" if stile != "bald" else "bald"
	if _arg.has("capelli"):
		stile = String(_arg.capelli)          # --capelli=long|short|topknot|hood|bald
	p.metti_testa(stile, Dati.colore(look.get("hair", 0x1a1210)) if look.get("hair") != null else Color(0.1, 0.08, 0.07), colori.stoffa)
	if _arg.has("up"):
		# --up=7,9,12,15: un potenziamento per figura (arma e armatura), per provare gli effetti
		var ups := String(_arg.up).split(",")
		var u := int(ups[mini(i, ups.size() - 1)])
		p.metti_effetti(u, 0, u, 0, false)
	elif g >= 4:
		p.metti_effetti(15, 4, 15, 4, false)
	p.position = Vector3((i - (gradi.size() - 1) / 2.0) * passo, 0, 0)
	p.rotation.y = yaw
	add_child(p)
	_figure.append(p)
	_posti.append(p.position)


## --indosso=lama:m:spada_rintocco+campana_kotoba,ombra:f:…  figure coi pezzi detti (gli altri del quarto grado)
func _indossate(quali: PackedStringArray, passo: float, yaw: float) -> Array:
	var fatti := []
	for i in range(quali.size()):
		var v := quali[i].split(":")
		var info := {"cls": v[0], "sx": v[1], "kd": String(_arg.get("regno", "drago")), "b": "corazza_60", "h": "elmo_60", "wu": int(_arg.get("up", "0")), "bu": 0, "hu": int(_arg.get("hup", "0")), "asp": Aspetto.di_classe(v[0], v[1] == "f")}
		info["w"] = {"lama": "spada_60", "ombra": "pugnali_60", "mietitore": "falce_60", "negromante": "bastone_60"}[v[0]]
		for id in v[2].split("+"):
			if id != "":
				info["w" if String(Dati.ITEMS[id].type) == "weapon" else "h"] = id
		var p := Entita.figura_giocatore(info, false)
		p.position = Vector3((i - (quali.size() - 1) / 2.0) * passo, 0, 0)
		p.rotation.y = yaw
		add_child(p)
		_figure.append(p)
		_posti.append(p.position)
		fatti.append(i)
	return fatti


## Le armi da sole, sospese a mezz'aria, ognuna col lato piatto verso la visuale.
func _rastrelliera(quali: PackedStringArray, gradi: Array, passo: float, yaw: float) -> Array:
	const Forme := preload("res://script/forme_armi.gd")
	const TIPO := {"spada": "sword", "pugnale": "daggers", "arco": "bow", "pugni": "fists", "bastone": "staff", "falce": "scythe"}
	var posti: Array = []
	for q in quali:
		for g in gradi:
			posti.append([q, clampi(int(g), 1, 5)])
	for i in range(posti.size()):
		var n := Node3D.new()
		n.position = Vector3((i - (posti.size() - 1) / 2.0) * passo, float(_arg.get("mira", "1.2")), 0)
		n.rotation.y = yaw
		add_child(n)
		var a := Node3D.new()
		n.add_child(a)
		match String(posti[i][0]):
			"spada":
				Forme.spada(a, posti[i][1])
				a.position.y = -0.55
			"pugnale":
				Forme.pugnale(a, posti[i][1])
				a.position.y = -0.2
			"arco":
				Forme.arco(a, posti[i][1])
				a.rotation.y = PI * 0.5
			"pugni":
				Forme.pugni(a, posti[i][1], -1.0)
				a.rotation.y = PI * 0.5
				a.rotation.x = 0.0
			"bastone":
				Forme.bastone(a, posti[i][1], 1.14)
				a.position.y = -float(_arg.get("abbassa", "0.0"))
			"falce":
				Forme.falce(a, posti[i][1], 1.14)
				a.position.x = -0.4
		if _arg.has("up"):
			Equip.effetti_arma(a, int(_arg.up), 3, false, TIPO[posti[i][0]])
	return posti


func _ambiente() -> void:
	var notte := float(_arg.get("notte", "0"))
	RenderingServer.global_shader_parameter_set("notte", notte)
	Tenebra.buio = notte
	var we := WorldEnvironment.new()
	var env := Environment.new()
	var cielo := Sky.new()
	var mat := ProceduralSkyMaterial.new()
	mat.sky_top_color = Color(0.36, 0.55, 0.82).lerp(Color(0.03, 0.05, 0.14), notte)
	mat.sky_horizon_color = Color(0.75, 0.8, 0.85).lerp(Color(0.10, 0.13, 0.28), notte)
	mat.ground_horizon_color = Color(0.5, 0.52, 0.5).lerp(Color(0.05, 0.07, 0.14), notte)
	cielo.sky_material = mat
	env.background_mode = Environment.BG_SKY
	env.sky = cielo
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = lerpf(0.55, 1.5, notte)
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_intensity = 0.8
	env.glow_hdr_threshold = 1.0
	we.environment = env
	add_child(we)
	var sole := DirectionalLight3D.new()
	sole.rotation_degrees = Vector3(-48, 30, 0)
	sole.light_energy = lerpf(1.3, 0.55, notte)
	sole.light_color = Color.WHITE.lerp(Color(0.62, 0.74, 1.0), notte)
	sole.shadow_enabled = true
	add_child(sole)
	var terra := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(40, 40)
	terra.mesh = pm
	var tm := StandardMaterial3D.new()
	tm.albedo_color = Color(0.24, 0.3, 0.19)
	tm.roughness = 1.0
	terra.material_override = tm
	add_child(terra)


func _process(dt: float) -> void:
	_t += dt
	var posa := String(_arg.get("posa", "fermo"))
	if posa == "giro":
		_giro(dt)
	else:
		for p: Personaggio in _figure:
			p.muovi(6.5 if posa == "corsa" else 0.0, dt)
	if _arg.has("film") and _t >= float(_arg.film):
		get_tree().quit()
	if posa == "attacco":
		_colpo -= dt
		if _colpo <= 0.0:
			_colpo = 1.0
			for p: Personaggio in _figure:
				p.attacca()
	var quando := float(_arg.get("dopo", "1.6"))
	if _t >= quando and _arg.has("foto"):
		get_viewport().get_texture().get_image().save_png(String(_arg.foto))
		print("foto: ", _arg.foto)
		_arg.erase("foto")
		get_tree().quit()


## Corsa vera in tondo (raggio --raggio=2.6), poi una fermata con due colpi: i mantelli si alzano, restano indietro nella
## svolta, ricadono e si calmano.
func _giro(dt: float) -> void:
	var r := float(_arg.get("raggio", "2.6"))
	var fase := fmod(_t, 6.4)
	var corre := fase < 3.6
	if corre:
		_corsa += 6.5 * dt
	for i in range(_figure.size()):
		var p: Personaggio = _figure[i]
		var a := _corsa / r + 1.2
		p.position = (_posti[i] as Vector3) + Vector3(cos(a), 0, -sin(a)) * r
		p.rotation.y = atan2(-sin(a), -cos(a))
		p.muovi(6.5 if corre else 0.0, dt)
	if _arg.has("segue"):
		var p0: Personaggio = _figure[0]
		_cam_yaw = p0.rotation.y + 0.9 if _cam_yaw == INF else lerp_angle(_cam_yaw, p0.rotation.y, minf(1.0, dt * 1.5))
		var lontano := float(_arg.get("lontano", "5.4"))
		_cam.position = p0.position - Vector3(sin(_cam_yaw), 0, cos(_cam_yaw)) * lontano + Vector3.UP * 2.5
		_cam.look_at(p0.position + Vector3.UP * 1.25)
	if not corre and (fase > 4.5 and _colpo < 1.0 or fase > 5.3 and _colpo < 2.0):
		_colpo += 1.0
		for p: Personaggio in _figure:
			p.attacca()
	if corre:
		_colpo = 0.0


## Sassi e ciuffi sul prato, così si vede che la figura corre davvero.
func _sassi() -> void:
	var caso := RandomNumberGenerator.new()
	caso.seed = 7
	for tipo in range(2):
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var m := StandardMaterial3D.new()
		m.roughness = 1.0
		var forma := SphereMesh.new()
		forma.radial_segments = 8
		forma.rings = 4
		forma.radius = 0.5
		forma.height = 0.6 if tipo == 0 else 0.1
		m.albedo_color = Color(0.36, 0.37, 0.4) if tipo == 0 else Color(0.17, 0.25, 0.12)
		forma.material = m
		mm.mesh = forma
		mm.instance_count = 170 if tipo == 0 else 420
		for i in range(mm.instance_count):
			var quanto := caso.randf_range(0.08, 0.34) if tipo == 0 else caso.randf_range(0.5, 1.7)
			var b := Basis(Vector3.UP, caso.randf() * TAU).scaled(Vector3(quanto, quanto * caso.randf_range(0.5, 1.0) if tipo == 0 else 0.3, quanto * caso.randf_range(0.6, 1.0)))
			mm.set_instance_transform(i, Transform3D(b, Vector3(caso.randf_range(-19, 19), 0, caso.randf_range(-19, 19))))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		add_child(mi)
