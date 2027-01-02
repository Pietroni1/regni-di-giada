extends Node3D
## Banco di prova dell'interfaccia di gioco, senza server e senza mondo: l'interfaccia vera, con una partita finta, sopra una
## foto del gioco. Una prova costa pochi secondi.
##   godot --path godot res://scene/prova_hud.tscn --fixed-fps 30 -- --foto=x.png [--sfondo=foto.png] [--classe=lama|ombra|
##     mietitore|negromante] [--sesso=m|f] [--stato=scontro,gruppo] [--mostra=inventario,personaggio] [--dopo=1.2]
##     [--serie="pace:;lupi:scontro;borsa:pace:inventario,personaggio" --cartella=DIR]     più foto in un colpo solo: nome:stati:finestre
##     [--icone=tecniche|oggetti|emblemi]   la tavola di tutte le icone disegnate da codice, col loro nome
##     [--tempi=1]     quanto costa l'interfaccia a ogni fotogramma (µs, media su 120 fotogrammi, scontro col gruppo)
## Stati (si sommano): pace scontro pronto lancio boss furia gruppo prova arena morto livello zona invito avviso sella chat vuoto piazza
## muto · lampo catena (dopo «scontro»: il lampo della Via acceso; il totale di chi cade a catena). Finestre: inventario personaggio abilita negozio fabbro dialogo prove scuderia menu impostazioni aiuto · viaggi ·
## imprese onori · diario missione · amici scambio deposito tasti quantita · mappa.
## `--anima=chiodo`: l'arma impugnata è leggendaria, con quell'anima (e la Via che ci vuole); finestre in più: arma tecnica (le loro schede, aperte) nome (l'annuncio) travaso.
## `--segreti=un_ago,crepa` quelli già scelti (`--lvl=32` il livello: chi è sotto un gradino lo vede chiuso); finestre in più: segreti (la loro pagina), segreto (la scheda del primo), scelto (l'annuncio),
## tecnica_segreta (la scheda di una tecnica che il primo cambia).
## `--rit=sempre_corsa` quello ritrovato (dal livello 60).
## In fondo a ogni prova: il copione può aggiungere `--topo=x,y` (il puntatore sopra un punto: descrizioni e tasti accesi).

class GiocoFinto:
	extends Gioco
	var mandati: Array = []

	func _ready() -> void:
		pass

	func _exit_tree() -> void:
		pass

	func _process(_dt: float) -> void:
		pass

	func _unhandled_input(_ev: InputEvent) -> void:
		pass


var _arg := {}
var g: GiocoFinto
var _sfondo: TextureRect
var _passi: Array = []
var _t := 0.0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and a.contains("="):
			var kv := a.substr(2).split("=", true, 1)
			_arg[kv[0]] = kv[1]
	var strato := CanvasLayer.new()
	strato.layer = -5
	add_child(strato)
	_sfondo = TextureRect.new()
	_sfondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sfondo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sfondo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	strato.add_child(_sfondo)
	_metti_sfondo(String(_arg.get("sfondo", "")))
	if _arg.has("scala"):
		Impostazioni.set("scala", float(_arg.scala))
		Impostazioni.scala_interfaccia(true)
	if _arg.has("icone"):
		await _tavola_icone(String(_arg.icone))
		get_tree().quit()
		return
	if _arg.has("tempi"):
		await _misura()
		get_tree().quit()
		return
	if _arg.has("serie"):
		for v in String(_arg.serie).split(";", false):
			var p: PackedStringArray = v.strip_edges().split(":")
			_passi.append({"nome": p[0], "stato": p[1] if p.size() > 1 else "pace", "mostra": p[2] if p.size() > 2 else "", "sfondo": p[3] if p.size() > 3 else ""})
	else:
		_passi.append({"nome": "", "stato": String(_arg.get("stato", "pace")), "mostra": String(_arg.get("mostra", "")), "sfondo": ""})
	for p in _passi:
		if p.sfondo != "":
			_metti_sfondo(p.sfondo)
		await _monta(String(p.stato), String(p.mostra))
		await _aspetta(float(_arg.get("dopo", "1.2")))
		await RenderingServer.frame_post_draw
		var dove := String(_arg.get("foto", "")) if p.nome == "" else String(_arg.get("cartella", ".")).path_join(p.nome + ".png")
		if dove != "":
			DirAccess.make_dir_recursive_absolute(dove.get_base_dir())
			get_viewport().get_texture().get_image().save_png(dove)
			print("foto: ", dove)
	get_tree().quit()


func _metti_sfondo(f: String) -> void:
	if f == "":
		var gr := Gradient.new()
		gr.set_color(0, Color(0.36, 0.5, 0.72))
		gr.set_color(1, Color(0.42, 0.5, 0.3))
		var t := GradientTexture2D.new()
		t.gradient = gr
		t.fill_from = Vector2(0, 0)
		t.fill_to = Vector2(0, 1)
		_sfondo.texture = t
		return
	var im := Image.load_from_file(f)
	if im != null:
		_sfondo.texture = ImageTexture.create_from_image(im)


func _aspetta(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout if not _arg.has("fermo") else get_tree().process_frame


# ------------------------------------------------------------------ la partita finta
func _monta(stati: String, mostra: String) -> void:
	Rete.muto = 0.0
	if g != null:
		g.queue_free()
		Rete.togli_gestori()
		await get_tree().process_frame
	g = GiocoFinto.new()
	add_child(g)
	g.classe = String(_arg.get("classe", "lama"))
	g.regno = String(_arg.get("regno", "fenice"))
	g.mio_id = 1
	g.cam = Camera3D.new()
	g.cam.fov = 60.0
	g.add_child(g.cam)
	g.hud = Hud.new()
	g.hud.gioco = g
	g.add_child(g.hud)
	g._fai_pannelli()
	var donna := String(_arg.get("sesso", "m")) == "f"
	var v: Dictionary = Dati.KINGDOMS[g.regno].village
	var x0 := float(v.x) + 4.0
	var z0 := float(v.z) + 62.0
	g.me = _figura({"id": 1, "k": "p", "n": {"lama": "Kaede", "ombra": "Ombrina", "mietitore": "Falco", "negromante": "Ossana"}[g.classe], "cls": g.classe, "kd": g.regno, "sx": "f" if donna else "m",
			"asp": Aspetto.di_classe(g.classe, donna), "lvl": 48, "hp": 2890, "mhp": 3445}, x0, z0, true)
	g.mano = Mano.new()                  # (fuori dall'albero: qui serve solo a dire quanto è pronto il finale, e se il lampo è acceso)
	g.mano.gioco = g
	g.cam.position = g.me.position + Vector3(0, 4.2, 9.5)
	g.cam.look_at(g.me.position + Vector3(0, 1.4, 0))
	g.io = _io()
	Segreti.aggiorna(g.io, g.classe)
	g.inv = _borsa()
	g.hud.presenta()

	Rete._gestori.get("mis", [func(_m: Dictionary) -> void: pass])[0].call(_missioni())
	Rete._gestori.get("boss_mondo", [func(_m: Dictionary) -> void: pass])[0].call({"l": _boss_mondo()})
	for s in stati.split(",", false):
		_stato(s.strip_edges())
	g.hud.aggiorna_io(g.io, g.me.nome)
	for riga in [["Benvenuto nei Regni di Giada. WASD per muoverti, tasto destro per girare la visuale.", Hud.ORO], ["Yumi: qualcuno viene alle Prove stasera?", Color(0.95, 0.95, 0.9)],
			["[Gruppo] Ren: arrivo, prendo due pozioni", Color(0.5, 0.8, 1.0)], ["Hai ottenuto 214 tael.", Color(1.0, 0.85, 0.4)], ["Il Colosso Ardente si è destato nella Valle delle Braci!", Hud.ORO]]:
		g.hud.riga_chat(riga[0], riga[1])
	g.hud.riga_chat_oggetto("Hai raccolto: Corazza della Gru +3 (Epico)", IconeOggetti.colore_rarita(3), "corazza_45", 3, 3)
	await get_tree().process_frame
	for f in mostra.split(",", false):
		_apri(f.strip_edges())
	if _arg.has("topo"):
		var p := String(_arg.topo).split(",")
		get_viewport().warp_mouse(Vector2(float(p[0]), float(p[1])))
		var ev := InputEventMouseMotion.new()
		ev.position = Vector2(float(p[0]), float(p[1]))
		ev.global_position = ev.position
		Input.parse_input_event(ev)


func _figura(info: Dictionary, x: float, z: float, mio := false) -> Entita:
	var e := Entita.new()
	info["x"] = x
	info["z"] = z
	e.id = int(info.id)
	e.info = info
	e.tipo = String(info.k)
	e.nome = str(info.n)
	e.io = mio
	e.x = x
	e.z = z
	e.r = PI
	e.hp = float(info.get("hp", 100))
	e.mhp = float(info.get("mhp", 100))
	e.lvl = int(info.get("lvl", 1))
	e.postura = int(info.get("po", -1))
	e.position = Vector3(x, Dati.altezza(x, z), z)
	g.add_child(e)
	e.set_process(false)                  # dopo: entrando nella scena Godot lo riaccende
	if not mio:
		g.ents[e.id] = e
	return e


func _io() -> Dictionary:
	var via: String = String(_anima().get("via", {"lama": "fulmine", "ombra": "pugnali", "mietitore": "messe", "negromante": "ossario"}[g.classe]))
	var sg := Array(String(_arg.get("segreti", "")).split(",", false))
	if not sg.is_empty() and Segreti.tutti()[sg[0]].has("via"):
		via = String(Segreti.tutti()[sg[0]].via)
	var rt: String = {"lama": "ira", "ombra": "energia", "mietitore": "chi", "negromante": "mana"}[g.classe]
	var tecniche := {}
	var qb: Array = []
	var lista: Array = []
	for sid in Dati.SKILLS:
		var sk: Dictionary = Dati.SKILLS[sid]
		if String(sk.get("cls", "")) != g.classe or sk.get("mount", false) or (sk.has("via") and String(sk.via) != via) or sk.get("sup", false) or sk.get("finoVia", false):
			continue
		lista.append(sid)
	lista.sort_custom(func(a: String, b: String) -> bool: return int(Dati.SKILLS[a].get("lvl", 1)) < int(Dati.SKILLS[b].get("lvl", 1)))
	for sid in lista:
		tecniche[sid] = 12
		if qb.size() < 8:
			qb.append({"k": "s", "id": sid})
	while qb.size() < 8:
		qb.append(null)
	qb.append({"k": "i", "id": "ginseng_g"})
	qb.append({"k": "i", "id": "loto_g"} if g.classe == "negromante" else null)
	var ora := g.ora()
	return {"sg": sg, "rit": String(_arg.get("rit", "")), "lvl": int(_arg.get("lvl", 48)), "exp": 341250, "need": 912400, "hp": 2890, "mhp": 3445, "res": 62 if rt != "mana" else 1240, "rmax": 100 if rt != "mana" else 1900, "rt": rt, "pts": 3, "sl": 4, "su": 60,
			"sums": 9000, "_su_t": ora, "_se_t": ora, "_t": ora, "se": 0, "shield": 0, "atk": 812, "matk": 94, "def": 368, "crit": 18.4, "ev": 6.2, "haste": 12, "dmgPct": 14, "spd": 6.4, "range": 2.6,
			"sp": 3, "kp": 2, "st": {"vit": 38, "str": 96, "dex": 21, "int": 6}, "via": via, "sk": tecniche, "tael": 128450, "qb": qb,
			"buffs": [{"b": {"lama": "grido_guerra", "ombra": "velo_ombra", "mietitore": "ali_corvo", "negromante": "aura_anime"}[g.classe], "ms": 1e11}, {"b": "ben_riposato", "ms": 754000}, {"b": "favore_santuario", "ms": 1310000}],
			"dead": 0, "mounted": 0, "horse": {"lvl": 14, "exp": 320, "need": 900}}


func _borsa() -> Dictionary:
	var l: Array = []
	for v in [["spada_45", 1, 12, 4], ["corazza_45", 1, 3, 3], ["elmo_40", 1, 0, 2], ["bastone_35", 1, 0, 1], ["arco_45", 1, 7, 2], ["ginseng_g", 42], ["ginseng_m", 18], ["loto_g", 7], ["falce_40", 1, 0, 0],
			["gemma_rubino_1", 3], ["gemma_giada_1", 1], ["gemma_onice_1", 2], ["pietra_affinamento", 4], ["pergamena_ritorno", 5], ["sigillo_fabbro", 2], ["zanna_lupo", 23], ["minerale_ferro", 31], ["frammento_obelisco", 4], ["essenza_celeste", 6], ["calzari_45", 1, 2, 2], ["tomo_tecnica", 1], ["sigillo_prova", 1], ["spada_35", 1, 9, 2]]:
		if Dati.ITEMS.has(v[0]):
			var d := {"id": v[0]}
			if int(v[1]) > 1:
				d["n"] = v[1]
			if v.size() > 2:
				d["up"] = v[2]
				d["r"] = v[3]
				d["b"] = [["str", 12], ["crit", 2.5]] if int(v[3]) > 2 else []
				d["s"] = [[], [], [null], ["gemma_rubino_1", null], ["gemma_rubino_1", "gemma_onice_1", null]][int(v[3])]
			l.append(d)
	for id in Dati.ITEMS:                 # un po' di tutto, finché ci sono caselle da riempire
		if l.size() >= 31:
			break
		if String(Dati.ITEMS[id].get("type", "")) in ["material", "gem", "scroll", "mod", "seal", "key", "book"] and not l.any(func(q) -> bool: return q.id == id):
			l.append({"id": id, "n": 1 + l.size() % 7})
	while l.size() < int(Dati.costanti.INV_SIZE):
		l.append(null)
	l[24] = null
	l[27] = null
	var arma: String = {"lama": "spada_45", "ombra": "pugnali_45", "mietitore": "falce_45", "negromante": "bastone_45"}[g.classe]
	var eq := {}
	for c in [["weapon", arma, 12, 4], ["body", "corazza_45", 9, 3], ["head", "elmo_45", 3, 2], ["feet", "calzari_45", 0, 1]]:
		if Dati.ITEMS.has(c[1]):
			eq[c[0]] = {"id": c[1], "up": c[2], "r": c[3], "b": [["str", 10], ["vit", 8]]}
	if not _anima().is_empty():
		eq.weapon["an"] = String(_arg.anima)
		var altre: Array = Dati.gioco.ANIME.keys().filter(func(k: String) -> bool: return k != _arg.anima and Dati.gioco.ANIME[k].wt == _anima().wt)
		l[0] = {"id": arma, "up": 12, "r": 4, "b": [["str", 12], ["crit", 2.5]], "s": ["gemma_rubino_1", null, null], "an": altre[0]}
		l[24] = {"id": arma.replace("45", "40"), "up": 0, "r": 4, "b": [["vit", 9]], "s": [null, null, null], "an": String(_arg.anima)}
	return {"inv": l, "eq": eq}


func _anima() -> Dictionary:
	return Dati.gioco.ANIME.get(String(_arg.get("anima", "")), {})


## Una scheda aperta in mezzo allo schermo, come se ci si passasse sopra col puntatore.
func _aperta(c: Control, x: float) -> void:
	var p := PanelContainer.new()
	p.theme_type_variation = "TooltipPanel"
	p.add_child(c)
	g.hud.radice.add_child(p)
	p.position = Vector2(x, 150)


func _missioni() -> Dictionary:
	return {"cat": 37, "tot": 46, "a": [
		{"id": "c38", "g": 0, "liv": 48, "ti": "Un re che non risponde", "d": "Oltre la Porta dei Giuramenti c'è una città che nessuno abita più. Raggiungila e guarda se il trono è davvero vuoto.", "a": "Viandante Lu", "ok": 0,
			"ob": [{"t": "Raggiungi le Vestigia del Trono Vuoto", "p": 1, "n": 1}, {"t": "Abbatti i Servi Senza Nome", "p": 3, "n": 8}], "pr": "", "prd": [{"k": "exp", "n": 124000}, {"k": "tael", "n": 4200}, {"k": "ogg", "v": {"id": "corazza_45", "r": 2, "b": [["vit", 14]], "s": [null]}}, {"k": "ogg", "v": {"id": "ginseng_g", "n": 10}}], "dove": {"x": 60, "z": -60, "n": "Vestigia del Trono Vuoto"}},
		{"id": "g_lame", "g": 1, "liv": 45, "ti": "Lame che non dormono", "d": "Le spade dell'Altopiano si sono rialzate da sole.", "a": "Scrivana Mei", "ok": 0, "ob": [{"t": "Schegge di lama", "p": 5, "n": 6}], "pr": "", "prd": [{"k": "exp", "n": 31000}, {"k": "tael", "n": 900}, {"k": "scrigno"}], "dove": {"x": 20, "z": 30, "n": "Lama Errante"}},
		{"id": "g_serpi", "g": 1, "liv": 45, "ti": "La sabbia si muove", "d": "", "a": "Scrivana Mei", "ok": 1, "ob": [{"t": "Serpi delle Dune", "p": 10, "n": 10}], "pr": "", "prd": [{"k": "exp", "n": 31000}, {"k": "tael", "n": 850}], "dove": {"x": -170, "z": 172, "n": "Scrivana Mei"}}],
		"png": {"guida": "?", "scrivano": "?"}, "gg": {"fatte": 1, "tot": 4, "libere": 1}, "pross": {"ti": "La litania nella polvere", "liv": 51, "da": "Viandante Lu", "ok": 0}}


func _boss_mondo() -> Array:
	var out: Array = []
	for id: String in Dati.gioco.BOSS_MONDO:
		var d: Dictionary = Dati.gioco.BOSS_MONDO[id]
		var c := Vector2.ZERO
		if String(d.luogo) != "mondo":
			c = Vector2(float(Mappe.definizioni()[d.luogo].cx), float(Mappe.definizioni()[d.luogo].cz))
		var desto := out.is_empty()
		out.append({"id": id, "n": String(Dati.gioco.MOBS[id].name), "liv": int(d.liv), "zona": d.zona, "x": c.x + float(d.x), "z": c.y + float(d.z), "vivo": 1 if desto else 0, "hp": 64 if desto else 0, "tra": 0 if desto else 1260000 * out.size() - 700000 * (out.size() / 2)})
	return out


# ------------------------------------------------------------------ gli stati
func _stato(s: String) -> void:
	var m := g.me
	var ora := g.ora()
	match s:
		"lampo":                               # dopo «scontro»: il lampo della Via acceso
			g.mano.lampo = String(Dati.gioco.LAMPI[String(g.io.via)].buff)
			g.io.buffs.append({"b": g.mano.lampo, "ms": 8000})
		"catena":                              # dopo «scontro»: il totale di chi cade a catena, sopra il branco; e i tael dei caduti, in una riga sola
			for v in [224, 207, 1195]:
				g.hud.riga_tael(v)
			g.hud.somma(g.bersaglio.cima() + Vector3(0, 1.25, 0), 12480, 9, Mano.tinta(g.io.via).lerp(Color(1.0, 0.96, 0.82), 0.42))
		"scontro", "pronto", "lancio":
			var q: Array = []
			for i in range(5):
				var a := -0.9 + 0.45 * i
				q.append(_figura({"id": 100 + i, "k": "m", "ty": "lupo", "n": "Lupo del Branco" if i != 2 else "Lupo Anziano", "lvl": 44 + i % 3, "hp": 300 + 120 * i, "mhp": 820 if i != 2 else 2400, "po": 64 if i == 2 else -1},
						m.x + sin(a) * (4.0 + i % 2), m.z - cos(a) * (3.4 + i % 2)))
			g.bersaglio = q[2]
			g.io.se = 7
			g.io.sems = 5200
			g.io.sl = 5
			g.io.pts = 5 if s == "pronto" else 3
			g.marchi_miei[102] = {"n": 5 if s == "pronto" else 3, "resto": 11.0}
			g.effetti_bersagli[102] = {"veleno": ora + 6400.0, "__stordito": ora + 1700.0}
			var i := 0
			for t in g.io.qb:
				if t is Dictionary and t.k == "s" and i in [3, 5, 6]:
					g.ricariche[t.id] = {"fine": ora + 3300.0 + 4100.0 * i, "durata": 9000.0 + 6000.0 * i}
				i += 1
			for n in [[100, "214", Color(1.0, 0.95, 0.8), 1.0], [101, "1.482!", Color(1.0, 0.8, 0.25), 1.35], [103, "198", Color(1.0, 0.95, 0.8), 1.0]]:
				g.hud.numero(g.ents[n[0]].testa(), n[1], n[2], n[3])
			if s == "pronto":
				g.io.sums = 0
				g.io.buffs.append({"b": "risonanza", "ms": 7000})
				g.io.buffs.append({"b": {"lama": "risveglio_drago", "ombra": "eclissi", "mietitore": "luna_rossa", "negromante": "ora_morti"}[g.classe], "ms": 9400})
				g.ricariche.clear()
			if s == "lancio":
				g.lanci_nemici[102] = {"nome": "Ululato del Branco", "fine": ora + 9000.0, "durata": 14000.0}
				g.lancio = {"nome": "Sfera Celeste", "fine": ora + 7000.0, "durata": 11000.0}
			if g.contatore != null:
				for k in range(26):
					g.contatore.colpo(m, 320 + 37 * (k % 7), ["squarcio", "fendente", "lama_tuono", "auto"][k % 4])
		"boss", "furia":
			var b := _figura({"id": 200, "k": "m", "ty": "colui_che_sedeva", "n": "Colui che Sedeva", "lvl": 56, "hp": 251000, "mhp": 430000, "po": 38}, m.x - 0.5, m.z - 7.0)
			g.bersaglio = b
			Rete._gestori["boss"][0].call({"id": 200, "ty": "colui_che_sedeva", "n": "Colui che Sedeva", "hp": 251000, "mhp": 430000, "f": 1, "sc": 0 if s == "boss" else 2, "fu": 0 if s == "boss" else 1, "fuS": 143})
			g.lanci_nemici[200] = {"nome": "Editto del Trono Vuoto", "fine": ora + 9000.0, "durata": 14000.0}
			g.effetti_bersagli[200] = {"veleno": ora + 6400.0}
			g.io.sums = 0
		"gruppo":
			var mm: Array = [{"id": 1, "n": m.nome, "cls": g.classe, "lvl": 48, "hp": 2890, "mhp": 3445, "res": 62, "rmax": 100, "rt": "ira", "dead": 0}]
			var i := 0
			for c in [["Ren", "mietitore", 47, 0.86, "chi"], ["Yumi", "negromante", 48, 0.41, "mana"], ["Shiro", "ombra", 45, 0.0, "energia"]]:
				mm.append({"id": 10 + i, "n": c[0], "cls": c[1], "lvl": c[2], "hp": int(3000 * c[3]), "mhp": 3000, "res": 70, "rmax": 100, "rt": c[4], "dead": 1 if c[3] == 0.0 else 0})
				_figura({"id": 10 + i, "k": "p", "n": c[0], "cls": c[1], "kd": g.regno, "sx": "m", "lvl": c[2], "hp": 3000 * c[3], "mhp": 3000}, m.x - 3.0 + 2.6 * i, m.z + 1.4)
				i += 1
			g.gruppo = {"id": 1, "leader": 10, "members": mm, "off": [{"n": "Hana", "cls": "lama", "lvl": 44}]}
		"compagno":
			if g.ents.has(11):
				g.bersaglio = g.ents[11]
		"png":
			g.bersaglio = _figura({"id": 300, "k": "n", "role": "guida", "n": "Viandante Lu", "kd": g.regno}, m.x + 2.6, m.z - 2.0)
			_figura({"id": 301, "k": "n", "role": "fabbro", "n": "Mastro Goro", "kd": g.regno}, m.x - 3.4, m.z - 3.0)
		"piazza":          # PNG e amici uno dietro l'altro: i nomi devono trovare posto da sé
			var i := 0
			for q in [["scrivano", "Scrivana Mei", 3.2, -1.0], ["banco", "Banditrice Nao", 3.0, -3.4], ["forestiero", "Il Cieco delle Lame", 3.7, -4.8], ["guida", "Viandante Lu", -2.6, -3.0], ["fabbro", "Mastro Goro", -2.9, -5.2]]:
				_figura({"id": 310 + i, "k": "n", "role": q[0], "n": q[1], "kd": g.regno}, m.x + float(q[2]), m.z + float(q[3]))
				i += 1
			for q in [["Ren", 0.7, -6.0], ["Yuki", 0.2, -7.0], ["Hana", 1.0, -7.6]]:
				_figura({"id": 320 + i, "k": "p", "n": q[0], "cls": "lama", "kd": g.regno, "sx": "f", "lvl": 40, "hp": 3000, "mhp": 3000, "ti": Dati.gioco.TITOLI.keys()[i] if i == 6 else null}, m.x + float(q[1]), m.z + float(q[2]))
				i += 1
			g.missioni.stato["png"] = {"scrivano": "!", "fabbro": "?"}
		"prova":
			g.prova = {"kl": 7, "elapsed": 312000, "limit": 900000, "penalty": 15000, "forces": 61, "need": 100, "boss": 100, "bossName": "Shen, il Custode Insonne", "bossDead": 0, "deaths": 1, "rit": "sigilli", "tes": 1, "done": 0, "affixes": Dati.gioco.AFFIXES.keys().slice(0, 2), "ricevuto": ora}
		"bottino":
			var i := 0
			for q in [["spada_45", 3, 2], ["ginseng_g", 0, 0], ["gemma_rubino_1", 0, 0], ["zanna_lupo", 0, 0], ["corazza_45", 1, 0], ["elmo_40", 2, 0], ["minerale_ferro", 0, 0], ["calzari_45", 4, 0]]:
				var o := _figura({"id": 700 + i, "k": "d", "it": q[0], "n": 1 + (i * 3) % 5, "r": q[1], "up": q[2]}, m.x - 1.2 + 0.34 * i, m.z - 3.0 + 0.5 * (i % 3))
				o.rarita = q[1]
				o.nome = Oggetti.nome({"id": q[0], "up": q[2]})
				o.colore_nome = IconeOggetti.colore_rarita(q[1])
				i += 1
			for n in [420, 420, 510]:
				g.hud.targhette.esperienza(m.testa() + Vector3(0, 0.6, 0), n)
		"cripta", "forgia", "giardino":
			# dentro una Prova: solo la pianta, senza costruire le stanze
			g.cripta = Cripta.solo_pianta(800.0, 0.0, s, {"v": 1})
			g.cripta.ritorno = String((g.cripta.composta.ritorni as Array)[0].id) if not (g.cripta.composta.ritorni as Array).is_empty() else ""
			g._dentro = true
			var s_p: Array = g.cripta.composta.spawn
			m.x = 800.0 + float(s_p[0])
			m.z = float(s_p[1]) + 14.0
			g.cripta.compagni = [[2, float(s_p[0]) + 2.0, float(s_p[1]) + 9.0, 0], [3, float(s_p[0]) - 3.0, float(s_p[1]) + 5.0, 1]]
		"arena":
			Rete._gestori["arena"][0].call({"n": 5, "io": {"u": 7, "m": 2, "s": 4, "b": 5}, "cl": [{"n": m.nome, "kd": "fenice", "u": 7, "m": 2, "s": 4}, {"n": "Shiro", "kd": "tigre", "u": 5, "m": 3, "s": 0}, {"n": "Aiko", "kd": "drago", "u": 2, "m": 6, "s": 0}]})
			m.x = 8000.0
			m.z = 10.0
		"morto":
			g.io.dead = 1
			g.io.hp = 0
			g.morto_da = ora - 9000.0
			g.falo_morte = "Bivacco dei Senza Strada"
		"livello":
			Rete._gestori["sblocchi"][0].call({"lvl": 12, "m": ["Nuova tecnica: Risveglio del Drago", "Puoi indossare l'equipaggiamento del livello 12", "Nuova zona: Terre di Confine"]})
		"zona":
			if g.hud.has_method("momento_zona"):
				g.hud.call("momento_zona", "Borgo delle Braci")
		"invito":
			g.hud.invito("Yumi")
		"scambio?":
			Rete._gestori["scambio"][0].call({"a": "richiesta", "n": "Ren"})
		"annuncio":                             # uno corto, poi uno lungo: il secondo deve stare al centro, su due righe
			g.hud.avvisa("Risonanza")
			g.hud.avvisa("Colui che Sedeva è comparso: Terrazza del Tempio (Vestigia del Trono Vuoto)! Serve un gruppo del livello 56 o più.")
		"avviso":
			g.hud.avvisa("Il Colosso Ardente si desterà fra 5 minuti")
		"errore":
			g.hud.avvisa("Tecnica in ricarica", true)
		"sella":
			g.io.mounted = 1
		"chat":
			g.hud.apri_chat()
			g.hud.scrivi.text = "/s Yumi ci vediamo al bivacco"
		"bassa":
			g.io.hp = 510
			g.io.shield = 400
		"vuoto":
			g.ents.clear()
		"muto":
			Rete.muto = 12.0


## I mestieri: impararli (`mestieri_impara`), lavorare (`mestieri`: un Erborista; `mestieri_gemme`: un Intagliatore che sceglie la gemma; `mestieri_arma`: un'arma su misura appena fatta).
func _mestieri_finti(f: String) -> void:
	var c := g.raccolta
	c.set_process(false)
	c.finestra.set_process(false)
	for q in [["erba_brace", 34], ["orchidea_nebbia", 9], ["radice_luna", 14], ["cristallo_vuoto", 23], ["ametista_velata", 8], ["quarzo_fonte", 12], ["ferro_stella", 27], ["frammento_obelisco", 5], ["argento_rugiada", 7]]:
		var libera: int = (g.inv.inv as Array).find(null)
		g.inv.inv[libera] = {"id": q[0], "n": q[1]}
	var e := Entita.new()          # un maestro finto lì accanto: senza, i pulsanti sono spenti
	e.tipo = "n"
	e.info = {"role": {"mestieri_gemme": "scrivano", "mestieri_arma": "fabbro"}.get(f, "erbe")}
	e.x = g.me.x
	e.z = g.me.z
	g.ents[99999] = e
	match f:
		"mestieri_impara":
			c._su_stato({"io": {"battiferro": 12}, "nodi": {}, "g": 1})
			c.finestra.di("erborista")
		"mestieri":
			c._su_stato({"io": {"erborista": 131, "battiferro": 12}, "nodi": {}, "g": 1})
			c.finestra.di("erborista")
			c.finestra.scegli("decotto_tigre")
		"mestieri_gemme":
			c._su_stato({"io": {"intagliatore": 260, "conciatore": 40}, "nodi": {}, "g": 1})
			c.finestra.di("intagliatore")
			c.finestra.scegli("gemma_perfetta", "giada")
		"mestieri_arma":
			c._su_stato({"io": {"battiferro": 402}, "nodi": {}, "g": 1})
			c.finestra.di("battiferro")
			c.finestra.scegli("arma_stella", "sword")
			c.finestra.fatto({"id": "arma_stella", "q": 1, "c": "Spada delle Dune Cantanti", "s": {"id": "spada_45", "r": 4, "n": 1, "mk": "Kaede"}})


## Il mercato: i banchi (`mercato`), i forestieri (`mercato_forestieri`, `mercato_sacchetto`: Tre Monete che ne ha appena aperto uno), le proprie cose (`mercato_tue`).
func _mercato_finto(f: String) -> void:
	var c := g.mercato
	c.set_process(false)          # qui i banchi non ci sono: non si chiuda da sé
	var ora := Time.get_unix_time_from_system() * 1000.0
	var FO: Dictionary = Dati.gioco.FORESTIERI
	var foresti := (["moneta", "kin", "vedova"] if f == "mercato_sacchetto" else ["cieco", "sesamo", "bottone"]).map(func(id: String) -> Dictionary:
		var F: Dictionary = FO[id]
		var i := -1
		var vende := (F.vende as Array).map(func(v: Array) -> Dictionary:
			i += 1
			return {"i": i, "it": {"id": v[0], "n": v[1]}, "p": v[2], "r": v[3]})
		if id == "cieco":
			vende = [["spada_35", 5, 16500], ["arco_45", 3, 24800], ["falce_55", 6, 58200], ["pugnali_15", 4, 7100]].map(func(v: Array) -> Dictionary: return {"i": 100, "it": {"id": v[0], "r": 3, "up": v[1], "n": 1}, "p": v[2], "r": 1})
		if id == "moneta":
			vende.append({"i": 200, "it": {"id": "sacchetto_chiuso", "n": 1}, "p": 12880, "r": 9})
		return {"id": id, "n": F.nome, "d": F.detto, "vende": vende, "cerca": (F.cerca as Array).slice(0, 2).map(func(v: Array) -> Dictionary: return {"i": 0, "id": v[0], "p": v[1], "q": v[2]})})
	var v: Array = [[1, "Yumi", {"id": "arco_45", "r": 3, "up": 5, "n": 1, "b": [["crit", 3.1], ["agi", 12]]}, 62000], [2, "Yumi", {"id": "gemma_giada_1", "n": 2}, 3100], [3, "Ren", {"id": "falce_50", "r": 4, "up": 2, "n": 1}, 148000], [4, "Ren", {"id": "minerale_ferro", "n": 60}, 280],
			[5, "Aiko", {"id": "sigillo_fabbro", "n": 3}, 14800], [6, "Aiko", {"id": "ginseng_g", "n": 80}, 290], [7, "Ren", {"id": "corazza_45", "r": 3, "up": 4, "n": 1}, 71000], [8, g.me.nome, {"id": "essenza_celeste", "n": 6}, 6900], [9, g.me.nome, {"id": "elmo_drago", "r": 2, "up": 3, "n": 1}, 14500]].map(func(q: Array) -> Dictionary:
		return {"id": q[0], "n": q[1], "it": q[2], "p": q[3]}.merged({"mio": 1, "da": ora - 9.1e7} if q[1] == g.me.nome else {}))
	c.mostra({"npc": 9, "chi": "" if f == "mercato" else (g.me.nome if f == "mercato_tue" else foresti[0].id), "gab": 5, "posti": 8, "prezzi": {"minerale_ferro": 280, "ginseng_g": 290}, "v": v, "foresti": foresti,
			"io": {"tael": 23180, "ogg": [{"id": "vello_nevi", "n": 12}], "note": [{"t": ora - 9e7, "k": "torna", "c": "Vello delle Nevi", "q": 12}, {"t": ora - 7e6, "k": "venduto", "c": "Zucca di Ginseng", "q": 40, "p": 11780, "a": "Yumi"}, {"t": ora - 4e5, "k": "venduto", "c": "Minerale di Ferro Grezzo", "q": 40, "p": 11400, "a": "Ren"}]}})
	if f == "mercato_tue":
		for i in (g.inv.inv as Array).size():
			if g.inv.inv[i] is Dictionary and String(g.inv.inv[i].id) == "minerale_ferro":
				c.scegli(i)
	if f == "mercato_sacchetto":
		c._fatto({"k": "sacchetto", "c": "Spada", "q": 1, "p": 1, "s": {"id": "spada_45", "r": 4, "up": 0, "n": 1}})


## La casata: fondarla da Ume (`casata_nuova`), la gente (`casata`), impegni e gradi (`casata_gradi`), il forziere (`casata_forziere`), rifare lo stemma (`casata_stemma`).
func _casata_finta(f: String) -> void:
	var c := g.casata
	c.set_process(false)          # qui Ume non c'è: non si chiuda da sé
	if f == "casata_nuova":
		c._su_casata({"c": null, "npc": 7})
		c.finestra.scegli([13, 5, 0, 3], "Tre Lanterne")
		return
	var ora := Time.get_unix_time_from_system() * 1000.0
	var m: Array = [[g.me.nome, "capo", "lama", 48, 1, 812, "Borgo delle Braci"], ["Yumi", "anziano", "ombra", 51, 1, 764, "Selva dei Mille Steli"], ["Ren", "anziano", "mietitore", 47, 1, 690, "In una Prova"], ["Aiko", "membro", "negromante", 44, 0, 401, ora - 86400000.0 * 1.2],
			["Taro", "membro", "lama", 33, 0, 96, ora - 86400000.0 * 4.0]].map(func(v: Array) -> Dictionary: return {"n": v[0], "r": v[1], "cls": v[2], "lvl": v[3], "on": v[4], "o": v[5]}.merged({"z": v[6]} if v[4] == 1 else {"v": v[6]}))
	c._su_casata({"npc": 7, "c": {"id": 1, "n": "Tre Lanterne", "s": [7, 5, 7, 4], "kd": g.regno, "da": ora, "r": "capo", "g": 4, "on": 1130, "b": "Sabato alle nove, Forgia +8. Portate le zucche.", "tes": 48200, "pr": "tutti", "m": m,
			"imp": {"l": [{"k": "prove", "n": 5, "v": 3}, {"k": "obelischi", "n": 13, "v": 13}, {"k": "sigillo", "n": 8, "v": 6}], "tutti": 0, "fine": 3.2 * 86400000.0}, "ad": 0}})
	match f:
		"casata_gradi": c.finestra.vai_a(1)
		"casata_stemma":
			c.finestra._ridisegna = true
			c.finestra._firma = ""
			c.finestra.aggiorna()
		"casata_forziere":
			c.finestra.chiudi()
			var l: Array = [{"id": "minerale_ferro", "n": 46}, {"id": "essenza_celeste", "n": 9}, g.inv.inv[0], {"id": "frammento_obelisco", "n": 12}, {"id": "sigillo_fabbro", "n": 3}, {"id": "gemma_giada_1", "n": 2}, {"id": "ginseng_g", "n": 60}]
			l.resize(24)
			c.forziere.mostra({"slots": l, "tes": 48200, "puo": 1, "att": 0, "npc": 7, "reg": [{"t": ora - 9e7, "n": "Aiko", "a": "+", "c": "Zucca di Ginseng", "q": 60}, {"t": ora - 4e6, "n": "Vecchia Ume", "a": "+", "c": "Essenza Celeste", "q": 4},
					{"t": ora - 3e6, "n": "Yumi", "a": "-", "c": "Minerale di Ferro Grezzo", "q": 12}, {"t": ora - 6e5, "n": "Ren", "a": "+", "c": "Spada delle Dune Cantanti", "q": 1, "u": 5}, {"t": ora - 2e5, "n": "Yumi", "a": "+", "c": "tael", "q": 12000}]})


## Il Guardaroba di chi è al 40: il suo completo e quello di un'altra classe, qualche tinta, due completi salvati.
func _guardaroba_finto(quale: int) -> void:
	var c: FinestraGuardaroba = g.hud.finestre.guardaroba
	var k: Array = []
	for cls: String in [g.classe, "mietitore"]:
		for n in range(1, 5 if cls == g.classe else 3):
			k.append_array(["c:%s%d" % [cls, n], "e:%s%d" % [cls, n]])
	for wt in Dati.gioco.GUARDAROBA.armi[g.classe]:
		for n in range(1, 5):
			k.append("a:%s%d" % [wt, n])
	k.append_array(["t:lacca", "t:giada", "t:notte", "u:volto_omote", "n:corvi", "n:maschere", "g:sangue", "g:brace"] + (["n:guerra", "g:fulmine"] if g.classe == "lama" else ["n:ombra", "g:ombra"]))
	var uno := {"z": {"s": "mietitore2", "m": "-"}, "t": {"dr": "giada"}}
	c._su_gua({"ap": uno, "ho": k, "compl": [{"n": "Da battaglia", "ap": uno}, {"n": "Carnevale", "ap": {"z": {"e": "volto_omote", "p": "ombra3", "g": "mietitore4"}, "t": {"st": "lacca", "dr": "notte"}}}]})
	c._su_nuovo({"k": ["c:mietitore2", "t:notte"]})
	c.apri()
	c.vai_a(quale)
	if _arg.has("prova"):
		c.prova = JSON.parse_string(String(_arg.prova))
		c._posto = String(_arg.get("posto", c._posto))
		c._guarda_posto()
		c._mostra()


## I primi passi, tutti insieme: in gioco se ne vede uno alla volta, qui si leggono i testi, i tasti e gli emblemi di tutti; l'ultimo con la spunta.
func _primi_passi() -> void:
	for i in PrimiPassi.PASSI.size() + 1:
		var p := PrimiPassi.new()
		p.gioco = g
		g.hud.radice.add_child(p)
		p._di(mini(i, 3) if i == PrimiPassi.PASSI.size() else i)
		p.modulate.a = 1.0
		p.visible = true
		if i == PrimiPassi.PASSI.size():
			p._spunta = 0.5
		get_tree().create_timer(0.3).timeout.connect(func() -> void:
			p.reset_size()
			p.position = Vector2(330.0 if i < 5 else 850.0, 130.0 + 92.0 * float(i % 5)) if g.hud.radice.size.x > 1500.0 else Vector2(60.0 if i < 5 else 640.0, 150.0 + 84.0 * float(i % 5)))


## I tre cofani di Yun: a metà settimana (`cofani`), da aprire (`cofani_pronti`), mentre se ne apre uno (`cofano_giada`, `cofano_ferro`).
func _cofani_finti(f: String) -> Dictionary:
	if f == "prove" or f == "cofani":
		return {"k": [8, 6, 5, 4], "p": null, "fine": 4.2 * 86400000.0, "dentro": null}
	var arma := {"id": g.inv.eq.weapon.id, "n": 1, "up": 4, "r": 4, "b": [["crit", 6], ["hp", 420]], "s": [null, null, null], "fs": 0, "an": String(_arg.get("anima", "passatuono"))}
	return {"k": [], "p": [8, 8, 7, 6, 6, 5], "fine": 6.4 * 86400000.0, "dentro": {
			"ferro": {"oggetti": [["essenza_celeste", 12], ["frammento_obelisco", 7], ["sigillo_fabbro", 3], ["sigillo_ascensione", 2]], "tael": 80000},
			"lacca": {"id": "corazza_45", "n": 1, "up": 5, "r": 3, "b": [["hp", 380], ["def", 12], ["crit", 3]], "s": [null, null], "fs": 0}, "giada": arma}}


# ------------------------------------------------------------------ le finestre
func _apri(f: String) -> void:
	var fin := g.hud.finestre
	var tratta := func(t: String, m: Dictionary) -> void:
		for q in Rete._gestori.get(t, []):
			q.call(m)
	if f == "cofani":
		get_tree().create_timer(0.1).timeout.connect(func() -> void: fin.prove.vai_a(1))
	if f.begins_with("cofano_"):          # --dopo=… dice a che punto dell'apertura si scatta
		var quale := f.trim_prefix("cofano_")
		get_tree().create_timer(0.4).timeout.connect(func() -> void:
			var m := {"q": quale, "got": []}
			if quale != "ferro":
				m["s"] = _cofani_finti(f).dentro[quale]
			fin.prove._cofani.apri(m))
	match f:
		"inventario", "personaggio", "abilita", "menu", "impostazioni", "aiuto":
			fin.apri_chiudi(f)
		_ when f.begins_with("provatutto"):          # provatutto0 … provatutto9: il capitolo
			g.gm = true
			fin.provatutto.apri()
			fin.provatutto._mostra(int(f.trim_prefix("provatutto")))
		"negozio": tratta.call("shop", {"npc": 0, "items": ["ginseng_p", "ginseng_m", "ginseng_g", "loto_p", "loto_m", "loto_g", "spada_15", "corazza_15", "elmo_15", "calzari_15"]})
		"arma": _aperta(Oggetti.scheda(g.inv.eq.weapon, "Clic destro: togli"), 330)
		"arma_muta": _aperta(Oggetti.scheda(g.inv.inv[0], "Clic destro: indossa"), 860)
		"tecnica": _aperta(LibroTecniche.scheda(String(_anima().tec), 12, g, "4"), 860)
		"nome": g._annuncia_arma(_anima())
		"segreti":
			fin.apri_chiudi("abilita")
			fin.abilita.vai_a(2)
		"passi": _primi_passi()
		"mestieri", "mestieri_impara", "mestieri_gemme", "mestieri_arma": _mestieri_finti(f)
		"mercato", "mercato_forestieri", "mercato_tue", "mercato_sacchetto": _mercato_finto(f)
		"casata_nuova", "casata", "casata_gradi", "casata_forziere", "casata_stemma": _casata_finta(f)
		_ when f.begins_with("guardaroba"):          # guardaroba0 … guardaroba4: la scheda; --prova='{…}' quello che si sta provando
			_guardaroba_finto(int(f.trim_prefix("guardaroba")))
		"segreto": _aperta(PaginaSegreti.scheda(Segreti.tutti()[g.io.sg[0]], g, true), 860)
		"scelto": g._su_segreto({"id": g.io.sg[0]})
		"tecnica_segreta": _aperta(LibroTecniche.scheda(String(Segreti.tutti()[g.io.sg[0]].tec), 12, g, "1"), 860)
		"travaso":
			tratta.call("smith", {"npc": 0})
			fin.scelta = 0
			fin.fabbro._altra_i = 24
			fin.aggiorna()
		"fabbro":
			tratta.call("smith", {"npc": 0})
			fin.scelta = 0
			fin.aggiorna()
		"dialogo": tratta.call("dialog", {"n": "Vecchio Han", "m": "Ai Mille Steli ci andai una volta sola. Le canne cantavano, e una delle voci era la mia. Se ci vai, tappati un orecchio: l'altro ti serve per sentire da che parte si torna."})
		"prove", "cofani", "cofani_pronti", "cofano_giada", "cofano_ferro", "cofano_lacca": tratta.call("trial", {"npc": 0, "key": 7, "party": 3, "leader": true, "week": Dati.gioco.AFFIXES.keys().slice(0, 2), "cof": _cofani_finti(f), "prove": [
				{"id": "cripta", "n": "Cripta delle Mille Lanterne", "min": 20, "tl": 900, "best": 6, "desc": "Una tomba piena di luci che nessuno ha acceso. Tre sentieri, un custode che non dorme.", "albo": {"kl": 9, "t": 391, "n": ["Shiro", "Yumi"]}, "pianta": {"nome": "Galleria franata", "nota": "La strada a est è chiusa da una frana."}},
				{"id": "forgia", "n": "Forgia del Drago Addormentato", "min": 35, "tl": 1080, "best": 0, "desc": "Il crogiolo batte ancora, da solo.", "pianta": {"nome": "Ponte emerso", "nota": "Il ponte sul lago è già fuori dalla lava."}},
				{"id": "giardino", "n": "Giardino della Luna Sommersa", "min": 50, "tl": 1200, "best": 0, "desc": "Una notte che non passa."}]})
		"scuderia": tratta.call("stable", {"npc": 0})
		"viaggi": tratta.call("viaggio", {"npc": 0, "qui": "", "n": {"selva": 2, "arena": 4}})
		"imprese", "imprese_1", "imprese_2":
			var l: Array = []
			var titoli: Array = []
			for q: Dictionary in Dati.gioco.IMPRESE:
				var n := l.size()
				var fatta := n in [0, 6, 8]
				if fatta and String(q.get("titolo", "")) != "":
					titoli.append(String(q.titolo))
				l.append({"id": q.id, "n": q.nome, "desc": q.desc, "v": q.n if fatta else int(float(q.n) * 0.37), "max": q.n, "fatto": 1 if fatta else 0, "ti": q.get("titolo", "")})
			tratta.call("imprese", {"l": l, "titoli": titoli, "tit": titoli[0], "boss": {"colosso_ardente": 3, "madre_canne": 1}})
			g.altolivello.apri_imprese()
			if f != "imprese":
				var voce := g.altolivello.libro._voci.get_child(int(f.right(1))) as Button
				voce.button_pressed = true
				voce.pressed.emit()
		"onori": tratta.call("onori", {"npc": 0, "onore": 340, "sett": 12, "fine": 260000000, "io": {"pos": 2, "p": 84, "u": 9, "m": 4, "b": 5}, "cl": [{"n": "Shiro", "kd": "tigre", "p": 120, "u": 13, "m": 6}, {"n": g.me.nome, "kd": g.regno, "p": 84, "u": 9, "m": 4}, {"n": "Yumi", "kd": "drago", "p": 61, "u": 7, "m": 5}, {"n": "Ren", "kd": g.regno, "p": 22, "u": 3, "m": 9}],
				"campioni": ["Aiko"], "negozio": [{"i": 0, "titolo": "sfidante", "costo": 300, "ha": 1}, {"i": 1, "titolo": "lama_cremisi", "costo": 1500}, {"i": 2, "id": "essenza_celeste", "n": 1, "costo": 120}, {"i": 3, "id": "gemma_rubino_2", "n": 1, "costo": 450},
						{"i": 4, "id": "gemma_zaffiro_2", "n": 1, "costo": 450}, {"i": 5, "id": "sigillo_ascensione", "n": 1, "costo": 700}, {"i": 6, "tael": 25000, "costo": 100}]})
		"diario": g.missioni.apri_chiudi()
		"offerta": tratta.call("mis_png", {"npc": 0, "n": "Guardia Bo — Guardia della porta", "offerte": [{"id": "c02", "g": 0, "ti": "Lupi alle porte", "d": "«Di notte i lupi grigi ululano sotto le mura. Esci dalla porta e sfoltisci il branco, poi riferisci alla guardia.»",
				"ob": [{"t": "Lupi abbattuti", "n": 6}], "prd": [{"k": "exp", "n": 90}, {"k": "tael", "n": 50}, {"k": "ogg", "v": {"id": "ginseng_p", "n": 5}}, {"k": "destriero"}]}], "consegne": []})
		"consegna": tratta.call("mis_png", {"npc": 0, "n": "Maestro Han — Maestro delle armi", "offerte": [], "consegne": [{"id": "c04", "g": 0, "ti": "Il polso del cacciatore", "d": "", "ok": 1, "ob": [{"t": "Cinghiali abbattuti", "n": 8, "p": 8}],
				"f": "«È giovane e testardo, come te. Premi il tasto della cavalcatura per salire in sella: cresce con te, mostro dopo mostro.»", "prd": [{"k": "exp", "n": 900}, {"k": "tael", "n": 240}, {"k": "destriero"}]}]})
		"missione": tratta.call("mis_png", {"npc": 0, "n": "Viandante Lu", "offerte": [{"id": "c39", "g": 0, "ti": "La guardia della Via Regia", "d": "Lungo la via stanno otto re di pietra e davanti a loro marcia ancora chi giurò di difenderli. Non sanno che la guerra è finita. Diglielo tu, nell'unico modo che capiscono.",
				"ob": [{"t": "Abbatti gli Armigeri del Trono Vuoto", "n": 10}, {"t": "Abbatti i Segugi di Cenere", "n": 6}], "pr": "", "prd": [{"k": "exp", "n": 140000}, {"k": "tael", "n": 4800}, {"k": "ogg", "v": {"id": "elmo_45", "r": 2}, "forse": 1}]}, {"id": "g_corte", "g": 1, "ti": "La corte caduta", "d": "", "ob": [{"t": "Mostri delle Vestigia", "n": 20}], "prd": [{"k": "exp", "n": 31000}, {"k": "scrigno"}]}], "consegne": [{"id": "g_serpi", "g": 1, "ti": "La sabbia si muove", "prd": [{"k": "exp", "n": 31000}, {"k": "tael", "n": 850}, {"k": "scrigno"}]}]})
		"amici":
			tratta.call("amici", {"list": [{"n": "Yumi", "on": 1, "lvl": 48, "cls": "negromante", "z": "Borgo delle Braci"}, {"n": "Ren", "on": 1, "lvl": 47, "cls": "mietitore", "z": "Altopiano delle Spade Spezzate"}, {"n": "Hana", "on": 0, "lvl": 44, "cls": "lama"}, {"n": "Tetsu", "on": 0, "lvl": 12, "cls": "ombra"}]})
			g.sociale.apri_chiudi("amici")
		"scambio": tratta.call("scambio", {"a": "stato", "con": "Yumi", "v": 3, "mio": {"o": [{"id": "gemma_rubino_1", "n": 2}, {"id": "arco_45", "up": 7, "r": 2}], "tael": 1500, "ok": 1}, "suo": {"o": [{"id": "bastone_45", "up": 3, "r": 3}], "tael": 0, "ok": 0}})
		"deposito":
			var dep: Array = g.inv.inv.slice(5, 22)
			while dep.size() < 48:
				dep.append(null)
			tratta.call("dep", {"a": "stato", "npc": 0, "slots": dep})
		"tasti": g.sociale.apri_chiudi("tasti")
		"quantita": g.sociale._chiedi_quantita("Quanti ne depositi?", 42, func(_n: int) -> void: pass)
		"mappa": g.mappa.apri_chiudi()
		"mappa_selva", "mappa_distesa", "mappa_vestigia", "mappa_lago", "mappa_arena":
			g.mappa.apri()
			g.mappa.scegli(f.substr(6))
		"mappa_vicino":
			g.mappa.segno = Vector2(38, -120)
			g.mappa.mostra(Vector2(float(Dati.KINGDOMS[g.regno].village.x), float(Dati.KINGDOMS[g.regno].village.z)))
			g.mappa.veduta.guarda(Vector2(float(Dati.KINGDOMS[g.regno].village.x), float(Dati.KINGDOMS[g.regno].village.z)), 4.0)


# ------------------------------------------------------------------ la tavola delle icone
func _tavola_icone(quali: String) -> void:
	var tela := ColorRect.new()
	tela.color = Color(0.10, 0.12, 0.20)
	tela.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(tela)
	var voci: Array = []
	match quali:
		"emblemi": voci = ["lama", "ombra", "mietitore", "negromante", "fenice", "tigre", "drago", "regno", "classe", "volto", "capelli", "pelle", "segni", "dado", "indietro", "avanti", "piu", "cestino", "ingranaggio", "colpo", "esci", "gira", "uomo", "donna",
				"borsa", "diario", "mappa", "amici", "coppa", "moneta", "incudine", "cavallo", "sigillo", "bussola", "baratto", "forziere", "tastiera", "voce", "aiuto", "fuoco", "pietra", "tiranno", "furia", "eco", "scrigno", "villaggio", "ponte", "giardino", "torre", "cimitero", "neve", "tempio", "santuario", "obelisco"]
		"oggetti": voci = Dati.ITEMS.keys()
		_: voci = Icone.MAPPA.keys()
	var lato := 72.0 if quali == "emblemi" else 56.0
	var passo := Vector2(lato + 44.0, lato + 26.0)
	var colonne := int((get_viewport().get_visible_rect().size.x - 20.0) / passo.x)
	for i in range(voci.size()):
		var q := Control.new()
		var id := String(voci[i])
		q.position = Vector2(20, 14) + Vector2(i % colonne, i / colonne) * passo
		q.size = Vector2(lato, lato)
		q.draw.connect(func() -> void:
			var r := Rect2(Vector2.ZERO, q.size)
			match quali:
				"emblemi": Emblemi.disegna(q, id, r)
				"oggetti": IconeOggetti.disegna(q, id, r)
				_: Icone.disegna(q, id, r)
			Pezzi.scrivi(q, Vector2(lato * 0.5, lato + 16.0), id.left(15), 13, Color(0.9, 0.92, 1.0), 0))
		tela.add_child(q)
	await _aspetta(0.6)
	await RenderingServer.frame_post_draw
	var dove := String(_arg.get("cartella", ".")).path_join("icone_%s.png" % quali)
	DirAccess.make_dir_recursive_absolute(dove.get_base_dir())
	get_viewport().get_texture().get_image().save_png(dove)
	print("foto: ", dove)


# ------------------------------------------------------------------ i tempi
## Quanto lavora l'interfaccia in uno scontro col gruppo: il tempo dei `_process` e dei `_draw` (non quello della scheda video).
func _misura() -> void:
	var quanti := 120
	await _monta("scontro,gruppo", "")
	await _aspetta(1.0)
	var somma := 0.0
	for i in range(quanti):
		g.io.hp = 2400 + (i * 37) % 900
		g.io.res = (i * 7) % 100
		if i % 4 == 0:
			g.hud.aggiorna_io(g.io, g.me.nome)
		await get_tree().process_frame
		somma += Performance.get_monitor(Performance.TIME_PROCESS)
	print("TEMPI interfaccia: %d µs a fotogramma (processo e disegno), %d disegni 2D, %d nodi" % [int(somma / quanti * 1e6), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), _conta(g.hud)])


func _conta(n: Node) -> int:
	var q := 1
	for c in n.get_children():
		q += _conta(c)
	return q
