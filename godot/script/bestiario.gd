extends Node3D
## Bestiario: tutti i mostri di MOBS in fila, costruiti come nel gioco (Entita.da_info), senza server.
## Serve a guardare (e fotografare) le figure dei mostri: sagome, taglie, élite, animazioni.
##   godot --path godot res://scene/bestiario.tscn --fixed-fps 30 -- [--gruppo=lupi|bestie|spiriti|banditi|statue|capi|tutti]
##         [--lista=lupo,orso_nero,...] [--posa=fermo|passo|corsa|attacco|morte] [--colonne=6] [--yaw=0.5: anche una lista, un valore per figura] [--notte=1] [--su=0.33: altezza della visuale]
##         [--dopo=1.6] [--foto=cartella/nome.png] [--zoom=1] [--mira=1.0] [--nomi=0] [--pesa=1: disegni e triangoli] [--ferite=0.7: quanta vita ha perso]
## Gli obelischi hanno la loro figura (obelischi.gd) e qui si vedono solo con --lista. Per loro --ferite può essere una lista, un valore per figura (0,0.25,0.45,0.65,0.85: i quattro tempi
## della rottura); --ferite_da=0.6 aspetta tanto prima di ferire (sennò nascono già rotti e il volo non si vede); --canta=1: a quel secondo chiamano i loro.
##
## La striscia di un gesto (note/gesti.md, «Bestie»): tante copie della stessa figura, ferme a istanti diversi, in una foto sola. Più fitte
## attorno al colpo; una pallina rossa segna la bocca, la zampa, il pugno o la lama nell'istante in cui arriva a segno.
##         --striscia=attacco,attacco_2|lancio|colpito|morte|passo… [--istanti=12] [--colonne=6] [--viste=lato,dietro,davanti]
##                    [--corsa=4: le bestie attaccano mentre inseguono, a 4 m/s] [--largo=1: quanto stanno larghe]
## Nel registro scrive quando il punto che colpisce va più veloce e quando è più avanti, misurati sulla figura vera.

const GRUPPI := {
	"lupi": ["lupo", "lupo_branco", "lupo_canne", "sciacallo_dune", "lupo_alfa", "lupo_anziano"],
	"bestie": ["cinghiale", "cinghiale_zanne_ferro", "orso_nero", "orso_ventre_giada", "tigre_spettrale", "tigre_smeraldo", "tigre_sole_rovente", "scimmia", "scimmia_urlatrice"],
	"spiriti": ["spirito_lanterna", "lanterna_cripta", "lanterna_instabile", "eco_spirito", "spirito_canna", "ombra_cripta", "anima_miraggio"],
	"banditi": ["bandito", "arciere_bandito", "predone", "razziatore_gola", "brigante_selva", "cerbottaniere_selva", "predone_dune", "arciere_simun"],
	"statue": ["soldato_terracotta", "terracotta", "soldato_brace", "fabbro_cenere", "lanciere_bronzo", "sentinella_cripta", "martellatore_bronzo", "guerriero_arenaria", "campione_arenaria", "guardiano_cripta", "avaro_cripta", "scoria_vivente"],
	"capi": ["generale", "custode_insonne", "yan_fornace", "dama_luna", "colosso_ardente", "madre_canne", "re_miraggio", "giurato_caduto", "colui_che_sedeva", "dormiente_lago"],
	"nuovi": ["lama_errante", "lancia_errante", "stendardo_caduti", "fungo_saltatore", "fungo_sporifero", "patriarca_micelio", "serpe_dune", "serpe_sputabraci", "cobra_eclissi"],
	"armi": ["lama_errante", "lancia_errante", "stendardo_caduti", "lama_errante"],
	"funghi": ["fungo_saltatore", "fungo_sporifero", "patriarca_micelio", "fungo_saltatore"],
	"serpi": ["serpe_dune", "serpe_sputabraci", "cobra_eclissi", "serpe_dune"],
	"vestigia": ["segugio_cenere", "servo_senza_nome", "pellegrino_cenere", "armigero_trono", "sicario_velato", "officiante_cieco", "cavaliere_giuramento", "guardiano_porte"],
	"lago": ["volpe_lumi", "novizio_sommerso", "guardia_portali", "serpe_lago", "campana_errante", "sacerdote_loto", "leone_giada", "serpente_sacro"],
}

var _arg := {}
var _entita: Array = []
var _t := 0.0
var _colpo := 0.0
var _morti := false
var _sole: DirectionalLight3D


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and a.contains("="):
			var kv := a.substr(2).split("=", true, 1)
			_arg[kv[0]] = kv[1]
	var lista: Array = []
	if _arg.has("lista"):
		lista = Array(String(_arg.lista).split(","))
	else:
		var g := String(_arg.get("gruppo", "tutti"))
		if GRUPPI.has(g):
			lista = GRUPPI[g]
		else:
			for k in ["lupi", "bestie", "spiriti", "banditi", "statue", "capi"]:
				lista.append_array(GRUPPI[k])
	_ambiente()
	if _arg.has("striscia"):
		_striscia(lista, String(_arg.striscia).split(","))
		return
	var colonne := int(_arg.get("colonne", str(mini(lista.size(), 6))))
	var girate := String(_arg.get("yaw", "0.5")).split(",")
	var mostra_nomi := String(_arg.get("nomi", "1")) != "0"
	# file di figure affiancate: ognuna occupa la sua larghezza (taglia del modello × scala di MOBS)
	var righe: Array = []
	for i in range(lista.size()):
		if i % colonne == 0:
			righe.append([])
		righe[righe.size() - 1].append(String(lista[i]))
	var largo := 0.0
	var alto := 0.0
	var z := 0.0
	var n := 0
	for riga: Array in righe:
		var larghezze: Array = []
		var tot := 0.0
		var prof := 0.0
		for ty: String in riga:
			var w := _larghezza(ty)
			larghezze.append(w)
			tot += w
			prof = maxf(prof, w)
		largo = maxf(largo, tot)
		var x := -tot * 0.5
		for j in range(riga.size()):
			var ty: String = riga[j]
			var w: float = larghezze[j]
			x += w * 0.5
			n += 1
			if ty.begins_with("@"):
				# «@creatura_golem»: il modello nudo di una creatura importata, alla sua altezza
				var ec := Entita.new()
				ec.corpo = Personaggio.creatura(ty.substr(1))
				if ec.corpo != null:
					ec.add_child(ec.corpo)
					add_child(ec)
					ec.set_process(false)
					ec.position = Vector3(x, 0, z)
					ec.rotation.y = float(girate[(n - 1) % girate.size()])
					_entita.append(ec)
					alto = maxf(alto, ec.alta())
				x += w * 0.5
				continue
			if not Dati.MOBS.has(ty):
				push_warning("bestiario: mostro sconosciuto " + ty)
				x += w * 0.5
				continue
			var d: Dictionary = Dati.MOBS[ty]
			alto = maxf(alto, 2.1 * float(d.get("scale", 1.0)) * (1.1 if String(d.get("model", "")) in ["general", "custode", "terracotta", "bandit", "bandit_archer", "shade", "lantern"] else 0.75))
			var info := {"id": n, "k": "m", "ty": ty, "n": String(d.get("name", ty)), "x": 0.0, "z": 0.0, "r": 0.0,
					"hp": float(d.get("hp", 100)), "mhp": float(d.get("hp", 100)), "lvl": int(d.get("lvl", 1))}
			var e := Entita.da_info(info)
			add_child(e)
			e.set_process(false)          # niente terreno né interpolazione: la posizione la decide il bestiario
			e.position = Vector3(x, 0, z)
			e.rotation.y = float(girate[(n - 1) % girate.size()])
			_entita.append(e)
			if mostra_nomi:
				var l := Label3D.new()
				l.text = "%s\n%s · %d" % [String(d.get("name", ty)), ty, int(d.get("hp", 0))]
				l.font_size = 36
				l.pixel_size = 0.005
				l.outline_size = 10
				l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
				l.position = Vector3(x, 0.12, z + minf(w * 0.45, 1.2))
				add_child(l)
			x += w * 0.5
		z -= prof + 1.0
	var cam := Camera3D.new()
	cam.fov = 30.0
	var dist := maxf(maxf(4.0, alto * 3.2), largo * 1.2 / (2.0 * tan(deg_to_rad(cam.fov * 0.5)) * 1.78) + 2.0)
	var zoom := float(_arg.get("zoom", "1"))
	var mira := float(_arg.get("mira", str(maxf(0.8, alto * 0.5))))
	var cz := z * 0.35
	cam.position = Vector3(0, mira + dist * float(_arg.get("su", "0.33")) / zoom, cz + dist / zoom)
	add_child(cam)
	cam.look_at(Vector3(0, mira, cz))
	cam.current = true


# ------------------------------------------------------------------ la striscia di un gesto
const VISTE := {"lato": PI * 0.5, "dietro": PI - 0.65, "davanti": 0.65}

func _striscia(lista: Array, azioni: PackedStringArray) -> void:
	var viste := String(_arg.get("viste", "lato,dietro")).split(",")
	var colonne := int(_arg.get("colonne", "6"))
	var quanti := int(_arg.get("istanti", "12"))
	var su := deg_to_rad(16.0)                       # la visuale guarda un po' dall'alto: si vede dove poggiano le zampe
	# le file, dall'alto in basso: per ogni figura e ogni gesto una vista dopo l'altra, `colonne` istanti per fila
	var file: Array = []
	var largo := 0.0
	var cima := 0.0
	for ty: String in lista:
		for azione in azioni:
			var prova := _figura(ty)
			if prova == null or prova.corpo == null:
				push_warning("bestiario: mostro sconosciuto " + ty)
				continue
			var alta := prova.corpo.altezza * prova.corpo.scale.y
			var lunga := _lunga(prova.corpo, ty)              # [da, a] lungo la figura: la coda e il muso
			var passo := maxf((lunga.y - lunga.x) * 1.12, alta * 0.95) * float(_arg.get("largo", "1"))
			var m := _misura(prova, azione)
			prova.queue_free()
			if m.is_empty():
				push_warning("bestiario: %s non ha «%s»" % [ty, azione])
				continue
			print("%s:%s dura %.3f, a segno %.3f · misurato: avanza più in fretta a %.3f (%.1f m/s), più avanti a %.3f (%.2f m davanti a sé)" % [ty, azione, m.dura, m.segno, m.veloce, m.quanto, m.avanti, m.dove])
			largo = maxf(largo, passo * colonne)
			cima = maxf(cima, alta)
			var tempi := _istanti(float(m.dura), float(m.segno), quanti)
			for vista in viste:
				for i in range(0, tempi.size(), colonne):
					file.append({"ty": ty, "azione": azione, "vista": vista, "tempi": tempi.slice(i, i + colonne), "segno": float(m.segno), "alta": alta, "lunga": lunga, "passo": passo})
	file.reverse()                                    # la più bassa è la più vicina: si posa per prima
	var z := 0.0
	for fila: Dictionary in file:
		var alta: float = fila.alta
		for i in range((fila.tempi as Array).size()):
			var quando: float = fila.tempi[i]
			var x: float = (i - (colonne - 1) * 0.5) * float(fila.passo)
			var e := _figura(fila.ty)
			e.rotation.y = float(VISTE.get(fila.vista, 0.0))
			e.position = Vector3(x, 0, z) - e.basis.z * ((fila.lunga as Vector2).x + (fila.lunga as Vector2).y) * 0.5
			_ferma_a(e, fila.azione, quando)
			var colpo: bool = fila.segno >= 0.0 and absf(quando - float(fila.segno)) < 0.001
			var l := Label3D.new()
			l.text = ("%s · %s  " % [fila.ty, fila.azione] if quando == 0.0 else "") + ("%.2f" % quando) + (" ◄" if colpo else "")
			l.font_size = 40
			l.pixel_size = alta * 0.0021
			l.outline_size = 12
			l.modulate = Color(1.0, 0.45, 0.35) if colpo else Color.WHITE
			l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			l.no_depth_test = true
			l.position = Vector3(x, -alta * 0.02, z + alta * 0.62)
			add_child(l)
			if colpo and not _arg.has("corsa"):               # (in corsa la posa la cambiano le zampe, dopo: il punto non starebbe sul muso)
				_segna(e.corpo.global_transform * _punta(e.corpo, fila.azione), alta * 0.035)
		z -= alta * 1.28 / tan(su) + float(fila.passo) * 0.5      # quanto stare indietro perché una fila non copra l'altra
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	# in piedi, di profondità z, sullo schermo una cosa sta a (altezza · cos − z · sin): il quadro prende dalla prima fila all'ultima
	var basso := -cima * 0.35
	var alto := cima * 1.45 * cos(su) + (-z) * sin(su) - cima * 1.28 * cos(su)
	var forma := get_viewport().get_visible_rect().size
	cam.size = maxf(alto - basso, largo * forma.y / forma.x) / float(_arg.get("zoom", "1"))
	var lontana := -z * 0.6 + cima * 4.0
	cam.far = lontana * 3.0
	var meta := Vector3(0, cos(su), -sin(su)) * (alto + basso) * 0.5
	cam.position = meta + Vector3(0, sin(su), cos(su)) * lontana
	cam.rotation.x = -su
	add_child(cam)
	cam.current = true
	_sole.directional_shadow_max_distance = lontana * 2.0
	_sole.rotation_degrees = Vector3(-62, 25, 0)


## Da dove a dove arriva una figura lungo il suo asse (metri): serve a non farle accavallare.
func _lunga(c: Personaggio, ty: String) -> Vector2:
	if c.scheletro == null:
		return Vector2(-0.5, 0.5) * _larghezza(ty) * 1.5
	var r := Vector2(99.0, -99.0)
	for i in range(c.scheletro.get_bone_count()):
		var q := c.global_transform.affine_inverse() * c.scheletro.global_transform * c.scheletro.get_bone_global_pose(i).origin
		r = Vector2(minf(r.x, q.z), maxf(r.y, q.z))
	var bordo := c.altezza * c.scale.y * 0.22
	return Vector2(r.x - bordo, r.y + bordo * 2.0)


## Una copia della figura, sempre uguale: stesso caso (il respiro, la fase, l'arma), stessi secondi già passati.
func _figura(ty: String) -> Entita:
	seed(11)
	var e: Entita = null
	if ty.begins_with("@"):
		e = Entita.new()
		e.corpo = Personaggio.quadrupede("animali", ty.substr(1), null) if not ty.begins_with("@creatura") else Personaggio.creatura(ty.substr(1))
		if e.corpo == null:
			return null
		e.add_child(e.corpo)
	elif Dati.MOBS.has(ty):
		e = Entita.da_info({"id": 1, "k": "m", "ty": ty, "n": ty, "x": 0.0, "z": 0.0, "r": 0.0, "hp": 100.0, "mhp": 100.0, "lvl": 1})
	if e == null:
		return null
	add_child(e)
	e.set_process(false)
	if e.corpo is Mostri.Fluttuante:
		for i in range(150):                          # si desta e si assesta
			e.corpo.muovi(1.0 if i < 60 else 0.0, 1.0 / 60.0)
	return e


## Ferma la figura a `quando` secondi dall'inizio di un gesto (o della morte, o del passo). `--corsa=4`: lo fa mentre insegue a 4 m/s.
func _ferma_a(e: Entita, azione: String, quando: float) -> void:
	var c := e.corpo
	if c is Mostri.Fluttuante:
		var f := c as Mostri.Fluttuante
		match azione:
			"morte": f.muori()
			"colpito": f.colpito()
			"lancio": f.lancia()
			_:
				f.attacchi = [azione]
				f.attacca()
		var passi := int(round(quando * 240.0))
		for i in range(passi):
			f.muovi(0.0, 1.0 / 240.0)
		return
	if c.player == null or not c.player.has_animation(azione):
		return
	if c._albero != null:                             # le persone le muove l'albero delle animazioni: qui il gesto si vuole nudo, all'istante giusto
		c._albero.active = false
		c.player.active = true
	var corre := float(_arg.get("corsa", "0"))
	if corre > 0.0 and c is Bestia:
		# attacca mentre insegue: il gesto vero, fotogramma per fotogramma, con le zampe che corrono sotto
		c.player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		for i in range(48):
			c.muovi(corre, 1.0 / 60.0)
			c.player.advance(1.0 / 60.0)
		c.fai(azione)
		for i in range(int(round(quando * 120.0))):
			c.muovi(corre, 1.0 / 120.0)
			c.player.advance(1.0 / 120.0)
		return
	c.player.play(azione, 0.0)
	c.player.seek(quando, true)
	c.player.pause()


## Il punto che colpisce, nello spazio della figura: dalle misure (osso e punta) o, per le figure da codice, dalla figura stessa.
func _punta(c: Personaggio, azione: String) -> Vector3:
	if c is Mostri.Fluttuante:
		return (c as Mostri.Fluttuante).punta()
	var m := Gesti.di(azione, c.famiglia)
	var p: Array = m.get("punta", [])
	if c.scheletro == null or p.size() != 3:
		return Vector3.ZERO
	var i := c.scheletro.find_bone(String(m.osso))
	if i < 0:
		i = Destrieri.osso(c.scheletro, String(m.osso))
	return c.global_transform.affine_inverse() * c.scheletro.global_transform * c.scheletro.get_bone_global_pose(i) * (Vector3(p[0], p[1], p[2]) * (0.01 if c.has_meta("metri") else 1.0))


## Quanto dura un gesto, quando arriva a segno secondo le misure e quando ci arriva davvero: il punto che colpisce si segue ogni 1/240 di secondo.
func _misura(e: Entita, azione: String) -> Dictionary:
	var c := e.corpo
	var r := {"dura": 0.0, "segno": -1.0, "veloce": 0.0, "quanto": 0.0, "avanti": 0.0, "dove": -99.0}
	if c is Mostri.Fluttuante:
		var f := c as Mostri.Fluttuante
		_ferma_a(e, azione, 0.0)
		r.dura = f.g_dura if f.in_gesto else (1.2 if azione == "morte" else 0.5)
		r.segno = f.g_segno if f.in_gesto else -1.0
	elif c.player != null and c.player.has_animation(azione):
		r.dura = c.player.get_animation(azione).length
		r.segno = Gesti.segno(azione, c.famiglia)
	else:
		return {}
	if _arg.has("corsa"):
		return r
	var prima := Vector3.ZERO
	for i in range(int(float(r.dura) * 240.0)):
		if c is Mostri.Fluttuante:
			c.muovi(0.0, 1.0 / 240.0)
		else:
			_ferma_a(e, azione, (i + 1) / 240.0)
		var q := _punta(c, azione)
		if i > 0:
			var v := (q.z - prima.z) * 240.0
			if v > float(r.quanto):
				r.quanto = v
				r.veloce = (i + 1) / 240.0
			if q.z > float(r.dove):
				r.dove = q.z
				r.avanti = (i + 1) / 240.0
		prima = q
	return r


## Gli istanti della striscia: quattro stretti attorno al colpo, gli altri divisi fra la carica e il ritorno.
func _istanti(dura: float, segno: float, quanti: int) -> Array:
	var r: Array = []
	if segno < 0.0:
		for i in range(quanti):
			r.append(dura * i / float(quanti - 1))
		return r
	var prima := (quanti - 4) / 2
	var dopo := quanti - 4 - prima
	for i in range(prima):
		r.append((segno - 0.11) * i / float(maxi(1, prima - 1)))
	for d in [-0.066, -0.033, 0.0, 0.05]:
		r.append(segno + d)
	for i in range(dopo):
		r.append(lerpf(segno + 0.05, dura, (i + 1) / float(dopo)))
	return r


func _segna(dove: Vector3, raggio: float) -> void:
	var mi := MeshInstance3D.new()
	var sf := SphereMesh.new()
	sf.radius = raggio
	sf.height = raggio * 2.0
	mi.mesh = sf
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.08, 0.05)
	m.no_depth_test = true
	m.render_priority = 10
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_position = dove


## Spazio occupato da una figura nella fila (metri).
func _larghezza(ty: String) -> float:
	if ty.begins_with("@"):
		return 3.4
	var d: Dictionary = Dati.MOBS.get(ty, {})
	var taglia: float = {"wolf": 1.5, "boar": 1.5, "bear": 2.1, "tiger": 2.2, "monkey": 1.8, "lantern": 1.3, "shade": 1.4,
			"general": 1.7, "custode": 1.7, "obelisk": 3.2}.get(String(d.get("model", "")), 1.35)
	return taglia * float(d.get("scale", 1.0)) + 0.25


func _ambiente() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	var cielo := Sky.new()
	var mat := ProceduralSkyMaterial.new()
	var notte := float(_arg.get("notte", "0"))
	RenderingServer.global_shader_parameter_set("notte", notte)
	Tenebra.buio = notte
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
	sole.directional_shadow_max_distance = 80.0
	add_child(sole)
	_sole = sole
	var terra := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(2000, 2000)
	terra.mesh = pm
	var tm := StandardMaterial3D.new()
	tm.albedo_color = Color(0.3, 0.33, 0.22).lerp(Color(0.12, 0.17, 0.24), notte)
	tm.roughness = 1.0
	terra.material_override = tm
	add_child(terra)


func _process(dt: float) -> void:
	_t += dt
	var posa := String(_arg.get("posa", "fermo"))
	var vel: float = {"passo": 1.8, "corsa": 6.5}.get(posa, 0.0)
	for e: Entita in _entita:
		if e.corpo != null:
			e.corpo.muovi(vel, dt)
	if posa == "attacco":
		_colpo -= dt
		if _colpo <= 0.0:
			_colpo = 1.2
			for e: Entita in _entita:
				if e.corpo != null:
					e.corpo.attacca()
	elif posa == "lancio":
		# il lancio (spore, sputo, affondo caricato): ogni due secondi
		_colpo -= dt
		if _colpo <= 0.0:
			_colpo = 2.0
			for e: Entita in _entita:
				if e.corpo != null:
					e.corpo.lancia()
	if _arg.has("ferite") and _t > float(_arg.get("ferite_da", "0.15")):      # quanta vita ha perso: le crepe dei guerrieri vuoti, i pezzi degli obelischi
		var quante := String(_arg.ferite).split(",")
		for i in range(_entita.size()):
			var c: Personaggio = _entita[i].corpo
			if c != null and c.has_method("stato"):
				c.call("stato", 1.0 - float(quante[i % quante.size()]))
	if _arg.has("canta") and _t > float(_arg.canta):      # gli obelischi chiamano i loro
		_arg.erase("canta")
		for e: Entita in _entita:
			if e.corpo != null and e.corpo.has_method("ondata"):
				e.corpo.call("ondata")
	if posa == "morte" and not _morti and _t > 0.3:
		_morti = true
		for e: Entita in _entita:
			if e.corpo != null:
				e.corpo.muori()
	var quando := float(_arg.get("dopo", "0.3" if _arg.has("striscia") else "1.6"))
	if _t >= quando and _arg.has("foto"):
		get_viewport().get_texture().get_image().save_png(String(_arg.foto))
		print("foto: ", _arg.foto)
		if _arg.has("pesa"):                              # quanto costa quello che si vede: disegni, triangoli, memoria video
			var ri := RenderingServer.viewport_get_render_info
			var v := get_viewport().get_viewport_rid()
			var riga := "peso:"
			for tipo in [[RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, "vista"], [RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, "ombra"]]:
				riga += "  %s %d disegni %d triangoli" % [tipo[1], ri.call(v, tipo[0], RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME), ri.call(v, tipo[0], RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)]
			print(riga, "  memoria %d MB" % (RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576))
		_arg.erase("foto")
		get_tree().quit()
