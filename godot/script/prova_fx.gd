extends Node3D
## Banco di prova degli effetti delle tecniche, senza server: un personaggio della classe, uno o più fantocci, e le
## tecniche chieste lanciate una dopo l'altra; di ognuna si scattano le foto agli istanti dati.
##   godot --path godot res://scene/prova_fx.tscn --fixed-fps 30 -- --classe=lama --lista=squarcio,lama_tuono
##         --t=0.12,0.3,0.6 --cartella=/percorso [--l=20] [--ris=1] [--pot=1] [--bersagli=5] [--dist=6] [--sesso=f]
##         [--notte=1] [--yaw=0.6] [--zoom=1] [--su=0.25] [--grado=4] [--film=1] [--io=1 --lontano=7] [--dura=3]
## `--antico=1|2 --x=4000 --z=4032`: nella Cripta nello stile antico (antico.gd), al posto del prato; le coordinate devono cadere dove il terreno è a zero.
## `--segni=statica:1` (o frecce:4, filo:1, maturo:1) mette ai bersagli i segni delle Vie, `--pietre=5` le pietre a chi gioca.
## `unico@sipario` (o prestito, riso, pianto, rintocco, campana_muta, pennello, schizzo, registro, mai_scritto): il potere di un pezzo unico; `--elmo=volto_omote` il copricapo di chi gioca.
## `id@via` forza la Via (per i temi); `--l` è il livello dell'abilità (1, 5, 10, 15, 20 = i cinque gradi);
## `--film=1` con `--write-movie` non scatta foto: lancia e aspetta. Le foto si chiamano <id>_<millisecondi>.png.
## `talismani@raggio`, `onda@raggio`, `livello`: un mattone solo, attorno a chi gioca.
## `bottino@spada_45.3.2+ginseng_g.0`: oggetti a terra (id.rarità.potenziamento), in file da `--colonne` a `--passo` metri. Con `--salta=1` balzano fuori dal bersaglio, con `--presi=2.5` dopo quei
## secondi li raccoglie chi gioca; senza, restano soli sull'erba e le figure si tolgono.
## `avviso@raggio:millisecondi:tipo` nella lista è un avviso a terra (avviso_terra.gd; tipo 0 pericolo, 1 riparo, 2 pozza): si apre sul bersaglio e il colpo arriva quando deve.

const ARMI := {"lama": ["spada_ferro", "sciabola_bronzo", "spada_giada", "spada_gru"], "ombra": ["pugnali_osso", "pugnali_acciaio", "pugnali_serpe", "pugnali_eclissi"],
		"mietitore": ["falce_fienaia", "falce_becchino", "falce_corvo", "falce_eclissi"], "negromante": ["bastone_salice", "bastone_pruno", "bastone_cielo", "bastone_nubi"]}

var ents := {}              # come in Gioco: gli effetti cercano qui i nemici vicini
var fx: Effetti
var _arg := {}
var _io: Entita
var _bersagli: Array = []
var _centro := Vector3.ZERO
var _cam: Camera3D
var _segno: SegnoBersaglio             # --segno=1 (o `lontano`): le zampe attorno a chi si è scelto


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and a.contains("="):
			var kv := a.substr(2).split("=", true, 1)
			_arg[kv[0]] = kv[1]
	var classe := String(_arg.get("classe", "lama"))
	var x0 := float(_arg.get("x", "-228"))
	var z0 := float(_arg.get("z", "-228"))
	_centro = Vector3(x0, Dati.altezza(x0, z0), z0)
	if _arg.has("antico"):
		Antico.modo = int(_arg.antico)
		Antico.traduci_tutti(Antico.modo > 0)
		var aria := WorldEnvironment.new()
		aria.environment = Cripta.ambiente("cripta")
		add_child(aria)
		add_child(Cripta.crea(x0, z0 - 32.0, "cripta", {}))      # il centro della Rotonda
		var strato := CanvasLayer.new()
		strato.layer = -1
		add_child(strato)
		var velo := ColorRect.new()
		velo.set_anchors_preset(Control.PRESET_FULL_RECT)
		var mp := ShaderMaterial.new()
		Antico.passata(mp, Antico.modo > 0)
		velo.material = mp
		strato.add_child(velo)
	else:
		_ambiente()
		_terreno()
	fx = Effetti.new()
	add_child(fx)
	var dist := float(_arg.get("dist", "6"))
	var grado := clampi(int(_arg.get("grado", "4")), 1, 4)
	var arma := ""
	for id in ARMI.get(classe, []):
		if Dati.ITEMS.has(id):
			arma = id
	var armi: Array = []
	for id in Dati.ITEMS:
		var v: Dictionary = Dati.ITEMS[id]
		if String(v.get("type", "")) == "weapon" and String(v.get("wt", "")) == String(Dati.CLASSES.get(classe, {}).get("weapon", "")) and int(v.get("tier", 0)) == grado:
			armi.append(id)
	if arma == "" and not armi.is_empty():
		arma = armi[0]
	if _arg.has("arma"):
		arma = String(_arg.arma)
	_io = Entita.da_info({"id": 1, "k": "p", "n": "", "x": x0, "z": z0 - dist * 0.5, "r": 0.0, "cls": classe, "sx": String(_arg.get("sesso", "m")),
			"kd": "fenice", "lvl": 40, "hp": 100, "mhp": 100, "w": arma, "b": "armatura_nubi" if grado >= 4 else "corazza_lamelle", "h": _arg.get("elmo")}, true)
	add_child(_io)
	if _arg.has("sella"):
		_io.in_sella(int(_arg.sella))             # --sella=20: le tecniche a cavallo, sul destriero di quel livello
	ents[1] = _io
	var quanti := int(_arg.get("bersagli", "1"))
	for i in range(quanti):
		var off := Vector3.ZERO
		if i > 0:
			var a := TAU * (i - 1) / maxf(1.0, quanti - 1.0) + 0.4
			off = Vector3(cos(a), 0, sin(a)) * 3.0
		var b := Entita.da_info({"id": 10 + i, "k": "m", "ty": _mostro(i), "n": "", "x": x0 + off.x, "z": z0 + dist * 0.5 + off.z, "r": PI, "lvl": 30, "hp": 100, "mhp": 100})
		add_child(b)
		ents[10 + i] = b
		_bersagli.append(b)
	_cam = Camera3D.new()
	_cam.fov = 38.0
	add_child(_cam)
	var yaw := float(_arg.get("yaw", "0.95"))
	var zoom := float(_arg.get("zoom", "1"))
	var lontano := (dist * 1.25 + 9.0) / zoom
	var su := float(_arg.get("su", "0.3"))
	var mira := _centro + Vector3(0, float(_arg.get("mira", "2.2")), 0)
	if _arg.has("io"):
		# --io=1: inquadra chi lancia (auree, Risvegli) invece di metà strada; --yaw=1.57 lo guarda da dietro, come in gioco
		mira = Vector3(_io.x, Dati.altezza(_io.x, _io.z) + float(_arg.get("mira", "1.7")), _io.z)
		lontano = float(_arg.get("lontano", "7"))
	_cam.position = mira + Vector3(sin(yaw) * cos(su), sin(su), -cos(yaw) * cos(su)).rotated(Vector3.UP, PI * 0.5) * lontano
	_cam.look_at(mira)
	_cam.current = true
	if _arg.has("segno"):
		_segno = SegnoBersaglio.new()
		add_child(_segno)
	_regia.call_deferred()


## --mostro=lanterna_cripta,sentinella_cripta: uno per bersaglio, l'ultimo per tutti gli altri.
func _mostro(i: int) -> String:
	var l := String(_arg.get("mostro", "fantoccio")).split(",")
	return l[mini(i, l.size() - 1)]


## Quello che Legame chiede al gioco (qui il gioco non c'è).
var lanci_nemici := {}
func ora() -> float:
	return float(Time.get_ticks_msec())


func _regia() -> void:
	await get_tree().create_timer(0.7).timeout
	if _arg.has("legame"):                     # --legame=velo|mantice|riaccende: il primo bersaglio tiene insieme gli altri (legame.gd)
		Legame.metti(self, _bersagli[0], String(_arg.legame), _bersagli.slice(1), 1e9)
		await get_tree().create_timer(0.8).timeout
	if _arg.has("segni"):
		for b: Entita in _bersagli:                # quello che le Vie lasciano addosso: --segni=statica:1 | frecce:4 | filo:1 | maturo:1
			if String(_arg.segni).begins_with("maturo"):
				b.hp = 20.0
				SegniVia.maturi(ents, _io, 30.0)
			else:
				SegniVia.metti(fx, _io, b, String(_arg.segni).get_slice(":", 0), int(String(_arg.segni).get_slice(":", 1)), 60000.0)
	if _arg.has("servi"):                      # --servi=5: l'esercito dell'Ossario; le Fauci lo fanno scoppiare
		Servi.messaggio(fx, _io, {"su": range(1, int(_arg.servi) + 1)})
		await get_tree().create_timer(1.6).timeout
	if _arg.has("pietre"):
		ViaLama.Pietre.di_quante(_io, int(_arg.pietre))
	var cartella := String(_arg.get("cartella", "user://"))
	var tempi: Array = []
	for t in String(_arg.get("t", "0.15,0.4")).split(","):
		tempi.append(float(t))
	tempi.sort()
	for voce in String(_arg.get("lista", "squarcio")).split(","):
		var id := voce.get_slice("@", 0)
		if id == "avviso":
			await _avviso(voce, tempi, cartella)
			continue
		if id == "bottino":
			await _bottino(voce, tempi, cartella)
			continue
		if id == "unico":
			await _unico(voce.get_slice("@", 1), tempi, cartella)
			continue
		if id in ["talismani", "onda", "livello"]:
			await _mattone(id, float(voce.get_slice("@", 1)) if voce.contains("@") else 2.4, tempi, cartella)
			continue
		var sk: Dictionary = (Dati.SKILLS.get(id, {}) as Dictionary).duplicate()
		if sk.is_empty():
			print("tecnica sconosciuta: ", id)
			continue
		if voce.contains("@"):
			sk["via"] = voce.get_slice("@", 1)
		var su: Entita = _bersagli[0] if not _bersagli.is_empty() else null
		var tipo := String(sk.get("type", ""))
		var m := {"sk": id, "l": int(_arg.get("l", "1"))}
		if _arg.has("ris"):
			m["ris"] = 1
		if _arg.has("pot"):
			m["pot"] = 1
		if tipo == "aoe_target" and su != null:
			m["x"] = su.x
			m["z"] = su.z
		if tipo in ["buff", "aura", "hot_self", "shield", "aoe_self"] or tipo.begins_with("heal"):
			su = _io if tipo != "aoe_self" else null
		if su != null and su != _io:
			_io.guarda(su)
		if _io.corpo != null:
			_io.corpo.tecnica(id, String(sk.get("fx", "")) in ["slash", "spin", "dash", "quake", "arrow", "rain"])
		# come fa il gioco quando arrivano i messaggi `aura` e `risveglio`
		if tipo == "aura" and _io.corpo != null:
			_io.corpo.metti_aura(id)
		if sk.get("risveglio", false):
			fx.risveglio(_io, id, float(_arg.get("dura", "3")) * 1000.0)
		var onde := int(sk.get("waves", 1)) if not sk.get("sup", false) and not sk.get("mount", false) else 1      # Supreme e tecniche in sella distendono da sé le ondate
		var partenza := Vector2(_io.x, _io.z)
		# come nel gioco: la regia aspetta che il gesto arrivi a segno (i tempi delle foto contano da quando parte lei)
		var aspetta := 0.0
		if _io.corpo != null:
			var arriva := SuoniLotta._voce_arrivo(id, _io)          # con l'arco in mano vale ARRIVO_ARCO, come nel gioco
			aspetta = _io.corpo.ritardo(id, float(arriva[0]) if not arriva.is_empty() else SuoniLotta.SENZA_ARRIVO)
		if String(sk.get("fx", "")) == "dash":
			_corri(sk, su, m, aspetta)
		if aspetta > 0.02 and not _arg.has("subito"):          # --subito=1: le foto contano dall'inizio del gesto (per vedere la corsa)
			await get_tree().create_timer(aspetta).timeout
		for w in range(onde):
			get_tree().create_timer(maxf(0.001, w * float(sk.get("waveGap", 0.3)) + (aspetta if _arg.has("subito") else 0.0))).timeout.connect(_lancia.bind(sk, su, m, w))
		if _arg.has("film"):
			await get_tree().create_timer(float(_arg.get("film", "2.5"))).timeout
			continue
		var prima := 0.0
		for t: float in tempi:
			await get_tree().create_timer(maxf(0.001, t - prima)).timeout
			prima = t
			await RenderingServer.frame_post_draw
			var nome := "%s/%s_%04d.png" % [cartella, voce.replace("@", "-"), int(round(t * 1000.0))]
			get_viewport().get_texture().get_image().save_png(nome)
			print("foto: ", nome)
		await get_tree().create_timer(2.2).timeout
		_io.x = partenza.x
		_io.z = partenza.y
	print("prova finita")
	get_tree().quit()


## Un mattone solo degli effetti, attorno a chi gioca: per guardarlo da vicino.
func _mattone(id: String, raggio: float, tempi: Array, cartella: String) -> void:
	var tinta := Color(String(_arg.get("tinta", "ffd070")))
	match id:
		"talismani": fx.rune(_io.global_position, tinta, raggio, 1.4)
		"onda": fx.anello(_io.global_position, tinta, raggio, 0.6)
		"livello": fx.salita_livello(_io)
	var passato := 0.0
	for t: float in tempi:
		await get_tree().create_timer(maxf(0.01, t - passato)).timeout
		passato = t
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s_%04d.png" % [cartella, id, int(round(t * 1000.0))])
	await get_tree().create_timer(1.2).timeout


## Il potere di un pezzo unico, col messaggio che manderebbe il server.
func _unico(u: String, tempi: Array, cartella: String) -> void:
	var b: Entita = _bersagli[0]
	var addosso := u in ["rintocco", "campana_muta", "mai_scritto"]
	var m := {"u": u, "x": _io.x if addosso else b.x, "z": _io.z if addosso else b.z, "m": 6.0 if addosso else 5.0, "ms": 9000, "n": int(_arg.get("n", "1"))}
	if u in ["riso", "pianto"]:
		m["u"] = "due_facce"
		m["a"] = u
	UniciFx.potere(fx, m, _io, b)
	var prima := 0.0
	for t: float in tempi:
		await get_tree().create_timer(maxf(0.001, t - prima)).timeout
		prima = t
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s_%04d.png" % [cartella, u, int(round(t * 1000.0))])
	await get_tree().create_timer(1.6).timeout


func _bottino(voce: String, tempi: Array, cartella: String) -> void:
	var voci := voce.get_slice("@", 1).split("+")
	var colonne := int(_arg.get("colonne", "8"))
	var passo := float(_arg.get("passo", "0.8"))
	var salta := _arg.has("salta")
	var presi := float(_arg.get("presi", "-1"))
	var destra := (_cam.global_basis.x * Vector3(1, 0, 1)).normalized()
	var avanti := (-_cam.global_basis.z * Vector3(1, 0, 1)).normalized()
	var qui := _centro if not salta else Vector3(_bersagli[0].x, 0, _bersagli[0].z) - avanti * 1.2
	if not salta:
		_io.visible = false
		for b: Entita in _bersagli:
			b.visible = false
	var messi: Array[Entita] = []
	for i in voci.size():
		var q := voci[i].split(".")
		var fila := i / colonne
		var in_fila := mini(colonne, voci.size() - fila * colonne)
		var p := qui + destra * (i % colonne - (in_fila - 1) * 0.5) * passo + avanti * fila * passo * float(_arg.get("file", "1.5"))
		var e := Entita.da_info({"id": 900 + i, "k": "d", "it": q[0], "r": int(q[1]) if q.size() > 1 else 0, "up": int(q[2]) if q.size() > 2 else 0, "n": 1, "x": p.x, "z": p.z})
		add_child(e)
		e.desta()
		messi.append(e)
		if salta:
			e.oggetto.salta(_bersagli[0].petto(), 0.1 + 0.08 * i)
	if salta:
		_bersagli[0].corpo.muori()
	if presi > 0.0:
		get_tree().create_timer(presi).timeout.connect(func() -> void:
			for e in messi:
				e.oggetto.preso(_io, fx)
				e.queue_free())
	var prima := 0.0
	for t: float in tempi:
		await get_tree().create_timer(maxf(0.001, t - prima)).timeout
		prima = t
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s_%04d.png" % [cartella, voci[0].get_slice(".", 0), int(round(t * 1000.0))])
	if presi <= 0.0:
		for e in messi:
			e.queue_free()


func _avviso(voce: String, tempi: Array, cartella: String) -> void:
	var q := voce.get_slice("@", 1).split(":")
	var largo := float(q[0])
	var ms := float(q[1]) if q.size() > 1 else 2300.0
	var che := int(q[2]) if q.size() > 2 else 0
	var su: Entita = _bersagli[0] if not _bersagli.is_empty() else _io
	var dove := Dati.suolo(su.x, su.z)
	AvvisoTerra.apri(fx, dove, largo, ms, che)
	if che != AvvisoTerra.POZZA:
		get_tree().create_timer(ms / 1000.0).timeout.connect(func() -> void: AvvisoTerra.colpo(fx, dove, largo, largo if che == AvvisoTerra.RIPARO else 0.0))
	var prima := 0.0
	for t: float in tempi:
		await get_tree().create_timer(maxf(0.001, t - prima)).timeout
		prima = t
		await RenderingServer.frame_post_draw
		var nome := "%s/avviso_%s_%04d.png" % [cartella, voce.get_slice("@", 1).replace(":", "-"), int(round(t * 1000.0))]
		get_viewport().get_texture().get_image().save_png(nome)
		print("foto: ", nome)
	await get_tree().create_timer(maxf(1.6, ms / 1000.0 - prima + 1.6)).timeout


## Uno scatto come lo manda il server: chi scatta arriva davanti al bersaglio (alle spalle, se ci si infila l'Ombra), o dieci metri più avanti.
func _corri(sk: Dictionary, su: Entita, m: Dictionary, aspetta: float) -> void:
	var qui := Vector2(_io.x, _io.z)
	var verso := (Vector2(su.x, su.z) - qui).normalized() if su != null and su != _io else Vector2(sin(_io.r), cos(_io.r))
	var a := qui + verso * 10.0
	var alle_spalle: bool = sk.get("behindDash", false)
	if su != null and su != _io:
		a = Vector2(su.x, su.z) + verso * (su.raggio + 1.1) * (1.0 if alle_spalle else -1.0)
	m.merge({"fx": qui.x, "fz": qui.y, "tx": a.x, "tz": a.y})
	if alle_spalle or String(sk.get("type", "")) == "blink":
		m["tp"] = 1
	_io.x = a.x
	_io.z = a.y
	fx.scatto(_io, sk, m, aspetta)


func _lancia(sk: Dictionary, su: Entita, m: Dictionary, onda: int) -> void:
	if onda == 0:
		fx.tecnica(sk, _io, su, m)
		if _arg.has("servi") and String(sk.id) == "fauci_tomba":
			Servi.messaggio(fx, _io, {"giu": range(1, int(_arg.servi) + 1)}, su)
	else:
		var m2 := m.duplicate()
		m2["w"] = onda
		fx.tecnica(sk, _io, su, m2)


func _process(dt: float) -> void:
	if _segno != null and not _bersagli.is_empty():
		_segno.segui(_bersagli[0], not _arg.has("amico"), String(_arg.segno) != "lontano", dt)
	# la scossa dei colpi, come la visuale del gioco
	if fx != null and fx.tremore > 0.0:
		_cam.h_offset = randf_range(-1, 1) * fx.tremore * 0.06
		_cam.v_offset = randf_range(-1, 1) * fx.tremore * 0.06
	else:
		_cam.h_offset = 0.0
		_cam.v_offset = 0.0


func _ambiente() -> void:
	var notte := _arg.has("notte")
	var we := WorldEnvironment.new()
	var env := Environment.new()
	var cielo := Sky.new()
	var mat := ProceduralSkyMaterial.new()
	mat.sky_top_color = Color(0.03, 0.04, 0.1) if notte else Color(0.3, 0.46, 0.72)
	mat.sky_horizon_color = Color(0.1, 0.11, 0.2) if notte else Color(0.7, 0.75, 0.8)
	mat.ground_horizon_color = Color(0.06, 0.07, 0.12) if notte else Color(0.45, 0.48, 0.46)
	mat.ground_bottom_color = mat.ground_horizon_color
	cielo.sky_material = mat
	env.background_mode = Environment.BG_SKY
	env.sky = cielo
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 1.6 if notte else 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_intensity = 0.8
	env.glow_hdr_threshold = 1.0
	we.environment = env
	add_child(we)
	var sole := DirectionalLight3D.new()
	sole.rotation_degrees = Vector3(-48, 30, 0)
	sole.light_energy = 0.22 if notte else 1.25
	sole.light_color = Color(0.6, 0.7, 1.0) if notte else Color(1, 0.97, 0.9)
	sole.shadow_enabled = true
	add_child(sole)


## Un quadrato del terreno vero attorno al punto (le tecniche posano le cose con Dati.suolo).
func _terreno() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 40
	var passo := 2.0
	for iz in range(n):
		for ix in range(n):
			var q: Array = []
			for d: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
				var x: float = _centro.x + (ix + d.x - n * 0.5) * passo
				var z: float = _centro.z + (iz + d.y - n * 0.5) * passo
				q.append(Vector3(x, Dati.altezza(x, z), z))
			for k in [0, 1, 3, 1, 2, 3]:                 # tagliato come il terreno del gioco
				st.add_vertex(q[k])
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var tm := StandardMaterial3D.new()
	tm.albedo_color = Color(0.2, 0.26, 0.17) if not _arg.has("notte") else Color(0.16, 0.2, 0.22)
	tm.roughness = 1.0
	mi.material_override = tm
	add_child(mi)
