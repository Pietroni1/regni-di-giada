extends Node3D
## Banco di prova degli effetti delle tecniche, senza server: un personaggio della classe, uno o più fantocci, e le
## tecniche chieste lanciate una dopo l'altra; di ognuna si scattano le foto agli istanti dati.
##   godot --path godot res://scene/prova_fx.tscn --fixed-fps 30 -- --classe=lama --lista=squarcio,lama_tuono
##         --t=0.12,0.3,0.6 --cartella=/percorso [--l=20] [--ris=1] [--pot=1] [--bersagli=5] [--dist=6] [--sesso=f]
##         [--notte=1] [--yaw=0.6] [--zoom=1] [--su=0.25] [--grado=4] [--film=1] [--io=1 --lontano=7] [--dura=3]
## `--antico=1|2 --x=4000 --z=4032`: nella Cripta nello stile antico (antico.gd), al posto del prato; le coordinate devono cadere dove il terreno è a zero.
## `--mondo=13` (o 22): il terreno, il cielo e la passata finale del gioco a quell'ora: è così che si giudicano i colori di una tecnica. `--gioca=1` la visuale di chi gioca, da dietro e da lontano.
## `--nebbia=0.03`: la nebbia del gioco, più fitta. Uno shader di luce a cui manca `fog_disabled` la somma anche dov'è trasparente: qui si vede il riquadro attorno all'effetto.
## `--segni=statica:1` (o frecce:4, filo:1, maturo:1) mette ai bersagli i segni delle Vie, `--pietre=5` le pietre a chi gioca.
## `unico@sipario` (o prestito, riso, pianto, rintocco, campana_muta, pennello, schizzo, registro, mai_scritto): il potere di un pezzo unico; `--elmo=volto_omote` il copricapo di chi gioca.
## `id@via` forza la Via (per i temi); `--l` è il livello dell'abilità (1, 5, 10, 15, 20 = i cinque gradi);
## `--film=1` con `--write-movie` non scatta foto: lancia e aspetta. Le foto si chiamano <id>_<millisecondi>.png.
## `talismani@raggio`, `onda@raggio`, `livello`: un mattone solo, attorno a chi gioca.
## `bottino@spada_45.3.2+ginseng_g.0`: oggetti a terra (id.rarità.potenziamento), in file da `--colonne` a `--passo` metri. Con `--salta=1` balzano fuori dal bersaglio, con `--presi=2.5` dopo quei
## secondi li raccoglie chi gioca; senza, restano soli sull'erba e le figure si tolgono.
## `segreto@id` un Segreto della Via, con la tecnica che cambia. `anima@id` il potere di un'arma leggendaria · `scoppio@statica|marchio|sangue` chi cade carico · `ali@via` e `parte@via` il lampo di una Via, `lume@classe` le braci di chi cade (con --io=1).
## `--aure=maschere,fogli:gelo` al posto della lista: le auree di AuraVia una per una, col colore che si vuole (TINTE), su terreno, cielo e passata finale veri (vuole `--mondo=13`), alle ore di `--ore=13,19,22` e nelle
## viste di `--viste=dietro,davanti,lato,corsa,lotta,vampa,spegne`. L'inquadratura è il pezzo di mezzo dello schermo di chi gioca, alla stessa misura che ha a 1080 righe: la finestra si vuole quadrata (RIS=560x560); `--lontano=7.5`
## si avvicina, `--istante=3` in che punto del giro sono.
## `avviso@raggio:millisecondi:tipo` nella lista è un avviso a terra (avviso_terra.gd; tipo 0 pericolo, 1 riparo, 2 pozza): si apre sul bersaglio e il colpo arriva quando deve.

const ARMI := {"lama": ["spada_ferro", "sciabola_bronzo", "spada_giada", "spada_gru"], "ombra": ["pugnali_osso", "pugnali_acciaio", "pugnali_serpe", "pugnali_eclissi"],
		"mietitore": ["falce_fienaia", "falce_becchino", "falce_corvo", "falce_eclissi"], "negromante": ["bastone_salice", "bastone_pruno", "bastone_cielo", "bastone_nubi"]}

const Banco := preload("res://script/prova_mappa.gd")
const TINTE := {"brace": Color(1.0, 0.44, 0.10), "sangue": Color(1.0, 0.10, 0.05), "oro": Color(1.0, 0.72, 0.22), "verde": Color(0.30, 0.66, 0.22), "giada": Color(0.16, 0.72, 0.50), "viola": Color(0.52, 0.22, 0.66),
		"gelo": Color(0.35, 0.62, 0.95), "luna": Color(0.80, 0.86, 1.0)}

## Il terreno dei regni e basta: niente piante né case, che qui pesano e coprono.
class Prato extends Mondo:
	func _passi() -> Array:
		return super().filter(func(p: Array) -> bool: return p[0] in ["terreno", "acqua"])

var _regno: Banco.Segnaposto           # quello che il cielo chiede al gioco (--mondo)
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
	var x0 := float(_arg.get("x", "-200" if _arg.has("mondo") else "-228"))
	var z0 := float(_arg.get("z", "-168" if _arg.has("mondo") else "-228"))
	_centro = Vector3(x0, Dati.altezza(x0, z0), z0)
	if _arg.has("mondo"):
		await _mondo_vero()
	elif _arg.has("antico"):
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
	if _regno != null:
		_regno.me = _io
		for b: Entita in _bersagli:
			_regno.ents[b.id] = b
	if _cam == null:
		_cam = Camera3D.new()
		add_child(_cam)
	_cam.fov = 38.0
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
	if _arg.has("gioca"):                      # come Gioco._visuale
		mira = Vector3(_io.x, Dati.altezza(_io.x, _io.z) + 1.7, _io.z)
		_cam.fov = 60.0
		_cam.position = mira + Vector3(0.0, sin(0.42), -cos(0.42)) * 13.0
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
	if _arg.has("aure"):
		await _aure(cartella)
		get_tree().quit()
		return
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
		if id == "anima":
			await _anima(voce, tempi, cartella)
			continue
		if id == "segreto":
			await _segreto(voce, tempi, cartella)
			continue
		if id in ["scoppio", "ali", "parte", "lume"]:
			await _mano(voce, id, voce.get_slice("@", 1), tempi, cartella)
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


## Le auree, una alla volta (`--aure`): ogni vista riparte dallo stesso istante, così due foto prima e dopo un ritocco si confrontano punto per punto.
func _aure(cartella: String) -> void:
	for b: Entita in _bersagli:
		b.visible = false
	var posto := Vector2(_io.x, _io.z)
	_cam.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(30.0)) * DisplayServer.window_get_size().y / 1080.0))
	for ora_ in String(_arg.get("ore", _arg.get("mondo", "13"))).split(","):
		if _regno != null:
			_regno.cielo._su_cielo({"h": float(ora_), "g": 0.0, "m": {"piana": "sereno", "borgo": "sereno", "altopiano": "sereno"}})
			for i in range(12):
				await RenderingServer.frame_post_draw
		for voce in String(_arg.aure).split(","):
			var q := voce.split(":")
			for vista in String(_arg.get("viste", "dietro")).split(","):
				_io.x = posto.x
				_io.z = posto.y
				_io.velocita = 0.0
				var a := AuraVia.crea(q[0], TINTE[q[1]]) if q.size() > 1 else AuraVia.crea(q[0])
				if a == null:
					print("aura sconosciuta: ", voce)
					break
				a._t = float(_arg.get("istante", "3")) - (0.7 if vista in ["corsa", "lotta"] else 0.0)
				a.chi = _io.corpo
				_io.corpo.add_child(a)
				a.accendi(false)
				if vista == "vampa":
					a.accendi(true)
					a.divampa()
				elif vista == "spegne":
					a.spegni()
				RenderingServer.render_loop_enabled = false
				var t := 0.0
				var fino := 0.9 if vista in ["corsa", "lotta"] else (0.26 if vista == "vampa" else (0.16 if vista == "spegne" else 0.06))
				if vista == "lotta":
					_io.corpo.tecnica("squarcio", true)
				while t < fino:
					await get_tree().process_frame
					var dt := get_process_delta_time()
					t += dt
					if vista == "corsa":
						_io.z += 7.0 * dt
						_io.velocita = 7.0
					elif vista == "lotta":
						_io.corpo._tecnica_fino = Gesti.ora() + 500
				_inquadra(vista)
				RenderingServer.render_loop_enabled = true
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("%s/%s_%s_%s.png" % [cartella, voce.replace(":", "-"), ora_, vista])
				a.queue_free()
	print("prova finita")


## La visuale di chi gioca attorno a lui (Gioco._visuale): da dietro, o girata davanti o di lato.
func _inquadra(vista: String) -> void:
	var mira := Vector3(_io.x, Dati.altezza(_io.x, _io.z) + 1.7, _io.z)
	var su := float(_arg.get("su", "0.42"))
	_cam.position = mira + Vector3(0.0, sin(su), -cos(su)).rotated(Vector3.UP, {"davanti": PI - 0.35, "lato": PI * 0.5}.get(vista, 0.0)) * float(_arg.get("lontano", "13"))
	_cam.look_at(mira)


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


## `anima@id`: il potere di un'arma leggendaria, coi messaggi che manderebbe il server (server/anime.js). Con un terzo pezzo (`anima@luna@1.2+2.9`) gli istanti delle foto sono i suoi.
func _anima(voce: String, tempi: Array, cartella: String) -> void:
	var id := voce.get_slice("@", 1)
	var A: Dictionary = Dati.gioco.ANIME.get(id, {})
	if A.is_empty():
		print("anima sconosciuta: ", id)
		return
	var su: Entita = _bersagli[0]
	var altri: Array = _bersagli.slice(1)
	var qui := Vector2(_io.x, _io.z)
	var li := Vector2(su.x, su.z)
	var verso := (li - qui).normalized()
	var manda := func(quando: float, m: Dictionary) -> void:
		m["s"] = _io.id
		m["a"] = id
		get_tree().create_timer(maxf(0.001, quando)).timeout.connect(func() -> void: Anime.succede(fx, m))
	var tec := func(quando: float, sk: String, di_piu := {}) -> void:          # il gesto e l'effetto della tecnica che lo fa partire
		get_tree().create_timer(maxf(0.001, quando)).timeout.connect(func() -> void:
			var q: Dictionary = (Dati.SKILLS[sk] as Dictionary).duplicate()
			_io.guarda(su)
			_io.corpo.tecnica(sk, true)
			var a_segno := SuoniLotta.arrivo_nudo(sk, _io)
			var aspetta: float = _io.corpo.ritardo(sk, a_segno)
			_io.colpo_fra = aspetta
			_io.colpo_quando = Gesti.ora()
			var m: Dictionary = {"sk": sk, "l": int(_arg.get("l", "10")), "x": li.x, "z": li.y}.merged(di_piu)
			if String(q.get("type", "")) == "aoe_self":
				m["x"] = _io.x
				m["z"] = _io.z
			get_tree().create_timer(maxf(0.001, aspetta)).timeout.connect(_lancia.bind(q, su, m, 0)))
	var salta := func(tx: float, tz: float, sk: String, tp := false) -> void:          # uno scatto: la figura è già all'arrivo, la corsa la fa vedere Effetti
		var m := {"fx": _io.x, "fz": _io.z, "tx": tx, "tz": tz}
		if tp:
			m["tp"] = 1
		_io.x = tx
		_io.z = tz
		fx.scatto(_io, Dati.SKILLS[sk], m, 0.0)
	var in_fila := func(quali: Array, prima: float, passo: float) -> Array:          # [id, ms] di chi si raggiunge uno dopo l'altro, a `passo` metri al secondo
		var esce: Array = []
		var da := su
		var ms := prima
		for e: Entita in quali:
			ms += maxf(110.0, Vector2(e.x - da.x, e.z - da.z).length() / passo * 1000.0)
			esce.append([e.id, int(ms)])
			da = e
		return esce
	var ids := func(l: Array) -> Array: return l.map(func(e: Entita) -> int: return e.id)
	var uno := {"d": su.id, "x": li.x, "z": li.y}
	match id:
		"passatuono":
			var a := li + verso * 4.0
			salta.call(a.x, a.y, "carica")
			manda.call(0.0, {"x": qui.x, "z": qui.y, "x2": a.x, "z2": a.y, "su": ids.call(_bersagli), "ms": A.fra})
		"chiodo":
			tec.call(0.0, "lama_tuono")
			manda.call(0.0, uno.merged({"f": "pianta", "ms": 7000}))
			for i in range(5):
				tec.call(1.4 + i, "folgorata")
				manda.call(1.4 + i, {"f": "saetta", "x": li.x, "z": li.y, "su": ids.call(_bersagli.slice(0, 3)), "ms": 340})
		"frana":
			tec.call(0.0, "frana", {"n": 5})
			manda.call(0.0, uno.merged({"r": A.raggio, "ms": A.fra}))
		"monte":
			tec.call(0.0, "radici_monte")
			manda.call(0.1, {"f": "cammina", "ms": 8000})
			for i in range(5):
				manda.call(0.9 + 0.55 * i, {"f": "passo", "x": qui.x, "z": qui.y, "r": A.raggio})
		"mezzanotte":
			var a := li + verso * (su.raggio + 1.1)
			salta.call(a.x, a.y, "passo_ombra", true)
			manda.call(0.0, {"f": "resta", "x": qui.x, "z": qui.y, "d": su.id, "ms": 6000})
			for i in range(5):
				tec.call(0.7 + i, "colpo_rapido")
				manda.call(0.7 + i, {"f": "colpo", "d": su.id, "sk": "colpo_rapido", "ms": A.fra + 260})
		"serpi":
			tec.call(0.0, "taglio_finale")
			manda.call(0.0, {"x": li.x, "z": li.y, "su": (altri.slice(0, 3) if not altri.is_empty() else [su, su]).map(func(e: Entita) -> Array: return [e.id, 580 + 90 * (e.id % 3) + int(Vector2(e.x, e.z).distance_to(li) * 100.0)])})
		"airone":
			var f := li + verso * 5.0
			tec.call(0.0, "richiamo")
			var giro: Array = in_fila.call(altri.slice(0, 4) if not altri.is_empty() else [su], float(A.fra), float(A.passo))
			manda.call(0.0, {"x": f.x, "z": f.y, "su": giro, "fra": A.fra, "ms": int(giro[-1][1]) + 420})
		"autunno":
			tec.call(0.0, "pioggia_frecce")
			var q: Array = []
			for i in range(8):
				var g := i * 2.39996 + 0.7
				var r := 3.6 * sqrt((i + 0.5) / 8.0)
				q.append([900 + i, li.x + cos(g) * r, li.y + sin(g) * r, 1])
			ViaArco.a_terra(fx, _io.id, {"q": q, "fra": 900, "ms": 14000})
			manda.call(0.02, {"f": "restano", "q": q, "fra": 900, "ms": 14000})
			for i in range(8):
				var c: Entita = _bersagli[i % _bersagli.size()]
				manda.call(2.4 + 0.7 * i, {"f": "salta", "id": 900 + i, "x": q[i][1], "z": q[i][2], "d": c.id, "ms": A.fra + int(Vector2(c.x, c.z).distance_to(Vector2(q[i][1], q[i][2])) * 16.0)})
		"testa":
			tec.call(0.0, "decapitazione", {"a": [su.id]})
			var teste: Array = [su] + altri.slice(2, 4)
			var a_chi: Array = altri if not altri.is_empty() else [su]
			var l: Array = []
			for i in range(teste.size()):
				var e: Entita = a_chi[i % a_chi.size()]
				l.append([teste[i].x, teste[i].z, e.id, int(A.fra) + 110 * i + int(Vector2(e.x - teste[i].x, e.z - teste[i].z).length() / float(A.passo) * 1000.0)])
			manda.call(0.0, {"su": l})
		"covone":
			tec.call(0.0, "sudario")
			manda.call(0.0, {"f": "lega", "su": ids.call(_bersagli.slice(0, 6)), "ms": 8000})
			for i in range(4):
				tec.call(2.0 + i, "primo_taglio")
				manda.call(2.35 + i, {"f": "tira", "d": su.id, "su": ids.call(altri)})
		"corvi":
			var a := li - verso * (su.raggio + 1.3)
			salta.call(a.x, a.y, "balzo_corvo")
			manda.call(0.0, {"f": "stormo", "d": su.id, "ms": 6000})
			for i in range(9):
				manda.call(0.9 + 0.52 * i, {"f": "becca", "d": su.id, "ms": 200})
				if i % 4 == 3:
					manda.call(1.1 + 0.52 * i, {"f": "porta", "d": su.id})
		"luna":
			for i in range(3):
				tec.call(1.6 * i, "luna_sangue")
				manda.call(1.6 * i, {"f": "sorge", "d": su.id, "fase": i + 1, "ms": 7000})
			for i in range(6):
				manda.call(1.1 + 1.1 * i, {"f": "luce", "x": li.x, "z": li.y, "r": A.raggio})
		"gelo":
			tec.call(0.0, "patto_sangue")
			manda.call(0.45, {"f": "chiude", "d": _io.id})
			manda.call(2.6, {"f": "rompe", "d": _io.id, "x": qui.x, "z": qui.y, "r": A.raggio, "ms": 140})
		"fame":
			tec.call(0.0, "fauci_tomba")
			manda.call(0.0, uno.merged({"f": "apre", "r": A.raggio, "ms": 6000}))
			for i in range(5):
				manda.call(1.1 + i, {"f": "morde", "x": li.x, "z": li.y, "n": _bersagli.size()})
			manda.call(2.4, {"f": "sputa", "x": li.x, "z": li.y})
		"dado":
			tec.call(0.0, "punta_osso")
			var giro: Array = []
			var ms := 430.0
			var da := su
			for e: Entita in altri.slice(0, 4) if not altri.is_empty() else [su]:
				ms += float(A.ogni) + Vector2(e.x - da.x, e.z - da.z).length() * 12.0
				giro.append([e.id, int(ms), [6, 3, 5, 2][giro.size()]])
				da = e
			manda.call(0.0, {"d": su.id, "su": giro})
		"ciliegio":
			manda.call(0.0, {"f": "fiorisce", "d": _io.id, "ms": 7000})
			for i in range(4):
				manda.call(1.4 + 0.6 * i, {"f": "petalo", "d": (_bersagli[i % _bersagli.size()] as Entita).id, "da": _io.id})
		"osso":
			tec.call(0.0, "gabbia_ossa")
			manda.call(0.35, {"f": "chiude", "d": _io.id})
			manda.call(2.6, {"f": "rompe", "d": _io.id, "x": qui.x, "z": qui.y, "r": A.raggio, "ms": 140})
	await _scatti("anima-" + id, _tempi_di(voce, tempi), cartella)
	Anime.spegni(_io.id)
	await get_tree().create_timer(1.6).timeout
	_io.x = qui.x
	_io.z = qui.y


## `segreto@id`: un Segreto della Via, con la tecnica che cambia e il messaggio che manderebbe il server (server/segreti.js). Anche qui gli istanti possono essere suoi (`segreto@nodo@0.5+3`).
func _segreto(voce: String, tempi: Array, cartella: String) -> void:
	var id := voce.get_slice("@", 1)
	var S: Dictionary = Segreti.tutti().get(id, {})
	if S.is_empty():
		print("Segreto sconosciuto: ", id)
		return
	var su: Entita = _bersagli[0]
	var altri: Array = _bersagli.slice(1).map(func(e: Entita) -> int: return e.id)
	var sid := Segreti.icona(S, "")
	var v := Vector2(su.x - _io.x, su.z - _io.z).normalized()
	var m: Dictionary = {"s": _io.id, "g": id, "d": su.id, "x": su.x, "z": su.z}
	match id:
		"chi_tocca": m["ms"] = 160
		"punto_debole": m["n"] = 5
		"fino_osso": m.merge({"su": [su.id], "n": 5})
		"seconda_pelle", "non_cero", "posto_tuo": m.merge({"x": _io.x, "z": _io.z, "ms": 1500}, true)
		"punta_lunga": m.merge({"x2": su.x + v.x * 7.0, "z2": su.z + v.y * 7.0, "su": altri})
		"nodo", "covone_grande": m.merge({"su": [su.id], "ms": 8000})
		"tre_punte": m["su"] = altri.slice(0, 2).map(func(q: int) -> Array: return [q, ents[q].x, ents[q].z])
		"gabbia_spine": m["da"] = _io.id
		"due_gabbie": m["d"] = altri[0] if not altri.is_empty() else _io.id
		"tuono_rotola": m["su"] = [su.id] + altri
		"fulmine_resta": m["ms"] = 4000
		"valanga": m["su"] = [su.id] + altri
		"altro_giro": m["ms"] = 900
		"rombo", "ultima_anima", "avanza": m["d"] = _io.id
		"sparire_due": m["ms"] = 1500
		"una_resta", "teste_parlano": m["su"] = [su.id]
		"mezzaluna": m["ms"] = 900
		"mani_piene", "morsi_contati", "lapidi": m["n"] = 5
		_: m["su"] = altri.slice(0, 2)
	var sk := Segreti.fondi(Dati.SKILLS[sid], (S.get("sk", {}) as Dictionary).get(sid, {}))
	var fermo := id in ["chi_tocca", "seconda_pelle", "non_cero", "posto_tuo", "gabbia_spine", "tributo"]          # questi non li fa partire una tecnica
	_io.guarda(su)
	var aspetta := 0.0
	if not fermo:
		_io.corpo.tecnica(sid, true)
		aspetta = _io.corpo.ritardo(sid, SuoniLotta.arrivo_nudo(sid, _io))
		_io.colpo_fra = aspetta
		_io.colpo_quando = Gesti.ora()
		var intorno: bool = String(sk.get("type", "")) in ["aoe_self", "covone", "bevi"]
		get_tree().create_timer(maxf(0.001, aspetta)).timeout.connect(_lancia.bind(sk, _io if String(sk.get("type", "")) == "shield" else su, {"sk": sid, "l": 10, "x": _io.x if intorno else su.x, "z": _io.z if intorno else su.z}, 0))
	if id in ["tuono_rotola", "valanga"]:     # questi arrivano dopo
		get_tree().create_timer(aspetta + (0.9 if id == "tuono_rotola" else 1.5)).timeout.connect(Segreti.succede.bind(fx, m))
	else:
		Segreti.succede(fx, m)
	if id == "fulmine_resta":
		for k in range(1, 5):
			get_tree().create_timer(aspetta + k).timeout.connect(Segreti.succede.bind(fx, m.merged({"k": k})))
	await _scatti("segreto-" + id, _tempi_di(voce, tempi), cartella)
	await get_tree().create_timer(1.6 if id != "nodo" else 6.0).timeout


## `scoppio@statica|marchio|sangue`: il primo bersaglio cade carico e scoppia · `ali@via`: il lampo della Via acceso · `parte@via`: e quando si preme il tasto · `lume@classe`: le braci (per tutti: --io=1).
func _mano(voce: String, che: String, quale: String, tempi: Array, cartella: String) -> void:
	var su: Entita = _bersagli[0]
	if che == "scoppio":
		for i in range(mini(3, _bersagli.size()) if _arg.has("fila") else 1):
			var b: Entita = _bersagli[i]
			fx._dopo(0.001 + 0.3 * i, func() -> void:
				Scoppi.morto(fx, quale, b.global_position, b.alta(), 5 - i, float(Dati.gioco.MANO.scoppio[{"statica": "fulmine", "marchio": "pugnali", "sangue": "salasso"}[quale]].m), _io))
	elif che == "lume":
		for i in range(6):
			var b := Scoppi.brace(LumiCaduti.tinta(i % 2 == 0, quale))
			add_child(b)
			b.global_position = _io.global_position + Vector3(sin(i * 1.1 - 1.4) * 2.4, 0.8, cos(i * 1.1 - 1.4) * 2.4)
			fx._dopo(1.6, func() -> void:
				if i < 3:
					Scoppi.torna(fx, b.global_position, i * 2.0, _io, LumiCaduti.tinta(i % 2 == 0, quale), 0.42, 0.10)
				b.queue_free())
	else:
		var ali := AliLampo.new()
		ali.gioco = _finto()
		add_child(ali)
		ali.accendi(true, quale)
		if che == "parte":
			await get_tree().create_timer(1.0).timeout
			ali.accendi(false, quale)
			AliLampo.parte(fx, _io, su, quale, 0.32)
		_da_buttare = ali
	await _scatti("%s-%s" % [che, quale], _tempi_di(voce, tempi), cartella)
	if is_instance_valid(_da_buttare):
		_da_buttare.queue_free()
	await get_tree().create_timer(1.2).timeout


var _da_buttare: Node


## Quello che le ali chiedono a Gioco.
class Finto:
	extends Node
	var me: Entita
	var cam: Camera3D
	var fx: Effetti


func _finto() -> Finto:
	var f := Finto.new()
	f.me = _io
	f.cam = _cam
	f.fx = fx
	add_child(f)
	return f


## Gli istanti di una voce sola, se li dice lei: `anima@luna@1.2+2.9+4.5`.
func _tempi_di(voce: String, tempi: Array) -> Array:
	return Array(voce.get_slice("@", 2).split("+")).map(func(t: String) -> float: return float(t)) if voce.count("@") > 1 else tempi


## Le foto agli istanti dati, in secondi da adesso.
func _scatti(nome: String, tempi: Array, cartella: String) -> void:
	if _arg.has("film"):
		await get_tree().create_timer(float(_arg.get("film", "2.5"))).timeout
		return
	var prima := 0.0
	for t: float in tempi:
		if t < 0.0:
			continue
		await _attendi(maxf(0.001, t - prima))
		prima = t
		get_viewport().get_texture().get_image().save_png("%s/%s_%04d.png" % [cartella, nome, int(round(t * 1000.0))])
		print("foto: %s_%04d" % [nome, int(round(t * 1000.0))])
		if _arg.has("elenco"):          # che cosa c'è in scena, per capire di chi è una cosa che non si riconosce
			for q in fx.get_children() + get_children():
				if q is Node3D:
					print("   %s %s %s" % [q.name, q.get_class(), (q as Node3D).global_position.snapped(Vector3.ONE * 0.1)])
	RenderingServer.render_loop_enabled = false          # chi chiama aspetta che finisca tutto: non serve disegnarlo
	await get_tree().create_timer(2.0).timeout
	RenderingServer.render_loop_enabled = true


## Aspetta senza disegnare, e riaccende il disegno per gli ultimi fotogrammi: senza scheda video disegnare è quasi tutto il tempo che ci si mette.
## Vale solo con --fixed-fps, e finché le particelle sono quelle calcolate dal processore (CPUParticles3D).
func _attendi(sec: float) -> void:
	var ultimi := 5.0 / Engine.get_frames_per_second() if Engine.get_frames_per_second() > 1.0 else 0.17
	ultimi = clampf(ultimi, 0.05, 0.17)
	if sec > ultimi + 0.05:
		RenderingServer.render_loop_enabled = false
		await get_tree().create_timer(sec - ultimi).timeout
		RenderingServer.render_loop_enabled = true
		sec = ultimi
	await get_tree().create_timer(sec).timeout
	await RenderingServer.frame_post_draw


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


func _mondo_vero() -> void:
	Cielo.subito = true
	Impostazioni.qualita = 2
	Antico.modo = 1
	Antico.traduci_tutti(true)
	Banco.accendi(self)
	_regno = Banco.Segnaposto.new()
	add_child(_regno)
	_cam = Camera3D.new()
	_cam.far = 620.0
	_regno.add_child(_cam)
	_cam.current = true
	_regno.cam = _cam
	var qui := Entita.new()                     # dove si sta, finché non c'è chi gioca
	_regno.add_child(qui)
	qui.set_process(false)
	qui.x = _centro.x
	qui.z = _centro.z
	qui.global_position = _centro
	_regno.me = qui
	_regno.mondo = Node3D.new()
	_regno.add_child(_regno.mondo)
	_regno.cielo = Cielo.new()
	_regno.cielo.gioco = _regno
	_regno.add_child(_regno.cielo)
	var ten := Tenebra.new()
	ten.gioco = _regno
	_regno.add_child(ten)
	var m := Prato.new()
	add_child(m)
	await m.costruisci()
	var we: WorldEnvironment = $Ambiente
	ten.zona("", false, "", we, we.environment)
	_regno.regni = true
	var tempo := String(_arg.get("tempo", "sereno"))
	_regno.cielo._su_cielo({"h": float(_arg.mondo), "g": 0.0, "m": {"piana": tempo, "borgo": tempo, "altopiano": tempo}})
	for i in range(12):                          # la nebbia si assesta
		await RenderingServer.frame_post_draw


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
	if _arg.has("nebbia"):
		env.fog_enabled = true
		env.fog_light_color = Color(0.36, 0.40, 0.46)
		env.fog_density = float(_arg.nebbia)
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
