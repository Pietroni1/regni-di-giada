extends Node3D
## Vedi bestie.sh. Tutti i corpi insieme, ognuno con la sua fila di gesti: si guardano i tempi e quanto corrono le ossa da un fotogramma all'altro
## (in altezze della figura al secondo: un colpo ne fa 15-20 per un decimo di secondo, tutto il resto sta sotto le 10).
const TUTTE := ["lupo", "lupo_alfa", "sciacallo_dune", "cinghiale", "cinghiale_zanne_ferro", "orso_nero", "orso_ventre_giada", "tigre_spettrale", "leone_giada",
	"scimmia", "scimmia_urlatrice", "statua_muschio", "colosso_ardente", "lupo_anziano", "servo_senza_nome", "vegliardo_nevi", "spirito_lanterna", "ombra_cripta", "dama_luna",
	"lama_errante", "lancia_errante", "stendardo_caduti", "fungo_saltatore", "fungo_sporifero", "patriarca_micelio", "serpe_dune", "serpe_sputabraci", "cobra_eclissi"]
var orologio: Object = load("res://script/gesti.gd")
var dt := 1.0 / 60.0
var _dato := 1.0 / 60.0          # il dt passato all'ultimo `muovi` (con l'orologio vero può essere un altro da quello del fotogramma dopo)
var righe := {}
var falliti := 0
var restano := 0


func _process(d: float) -> void:
	dt = d
	if orologio.has_method("passa"):
		orologio.call("passa", d)


func _ready() -> void:
	if not orologio.has_method("passa"):
		Engine.max_fps = 60
	var chi: Array = TUTTE
	for a in OS.get_cmdline_user_args():
		if a == "--lista=ogni":
			chi = Dati.MOBS.keys().filter(_non_e_una_persona)
			print("figure: ", ", ".join(chi))
		elif a.begins_with("--lista="):
			chi = Array(a.trim_prefix("--lista=").split(","))
	restano = chi.size() + 2
	for i in range(chi.size()):
		_prova(chi[i], Vector3(i * 8.0, 0, 0))
	_insieme(["lupo", "lama_errante", "statua_muschio"])
	_uccisi(["lupo", "statua_muschio", "spirito_lanterna", "bandito"])
	chi = chi + ["insieme", "uccisi"]
	while restano > 0:
		await get_tree().process_frame
	for ty in chi:
		for r in righe[ty]:
			print(r)
	print("falliti: ", falliti)
	get_tree().quit(1 if falliti > 0 else 0)


func _non_e_una_persona(ty: String) -> bool:
	var c := Mostri.crea(ty, Dati.MOBS[ty])
	var si := c is Bestia or c is Mostri.Fluttuante
	if c != null:
		c.free()
	return si


func _dice(ty: String, ok: bool, che: String) -> void:
	falliti += 0 if ok else 1
	righe[ty].append(("  ok  " if ok else "  NO  ") + ty + ": " + che)


## Dove stanno le ossa adesso (delle figure mosse da codice: il punto che colpisce).
func _ossa(c: Personaggio) -> PackedVector3Array:
	var r := PackedVector3Array()
	if c.scheletro != null:
		var t := c.global_transform.affine_inverse() * c.scheletro.global_transform
		for i in range(c.scheletro.get_bone_count()):
			r.append(t * c.scheletro.get_bone_global_pose(i).origin)
	elif c is Mostri.Fluttuante:
		r.append((c as Mostri.Fluttuante).punta())
	return r


func _passo(c: Personaggio, v: float) -> void:
	_dato = dt
	c.muovi(v, _dato)
	await get_tree().process_frame


func _aspetta(c: Personaggio, s: float, v := 0.0) -> void:
	var t := 0.0
	while t < s:
		await _passo(c, v)
		t += dt


## Va avanti per `s` secondi e rende [la velocità più alta di un osso, quando]; `salta`: da quando a quando non guardare (il colpo).
func _corri(c: Personaggio, s: float, salta := Vector2.ZERO) -> Array:
	var h := c.altezza * c.scale.y
	var r := [0.0, 0.0]
	var prima := _ossa(c)
	var t := 0.0
	while t < s:
		await _passo(c, 0.0)
		t += dt
		var ora := _ossa(c)
		for o in range(ora.size()):
			var v := ora[o].distance_to(prima[o]) / maxf(maxf(dt, _dato), 0.004) / h
			if v > r[0] and (t < salta.x or t > salta.y):
				r = [v, t]
		prima = ora
	return r


func _dov_e(c: Personaggio) -> float:
	return c.player.current_animation_position if c is Bestia else float(c.get("g"))


func _che_fa(c: Personaggio) -> String:
	return String(c.player.current_animation) if c is Bestia else String(c.get("gesto"))


## Le bestie scolpite (tools/effetti/belve.py: si riconoscono dal colore dei vertici) hanno trentamila triangoli: da lontano devono calare, sennò un branco in
## fondo al prato pesa come uno addosso. I livelli li fa Godot all'importazione, e gli spigoli sdoppiati bastano a fermarlo al primo.
func _livelli(ty: String, c: Personaggio) -> void:
	for n in c.scheletro.get_children():
		var m: ArrayMesh = (n as MeshInstance3D).mesh as ArrayMesh if n is MeshInstance3D else null
		if m == null or m.surface_get_format(0) & Mesh.ARRAY_FORMAT_COLOR == 0:
			continue
		var l: Array = (m.get("_surfaces")[0] as Dictionary).get("lods", [])
		var ultimo := (l[-1] as PackedByteArray).size() / 6 if not l.is_empty() else m.surface_get_array_index_len(0) / 3
		var punti := m.surface_get_array_len(0)
		_dice(ty, l.size() >= 8 and ultimo < 1500 and punti < 65536, "scolpita: %d triangoli, %d vertici, da lontano cala in %d passi fino a %d" % [
				m.surface_get_array_index_len(0) / 3, punti, l.size() / 2, ultimo])


func _prova(ty: String, posto: Vector3) -> void:
	righe[ty] = []
	var d: Dictionary = Dati.MOBS.get(ty, {})
	var c: Personaggio = Mostri.crea(ty, d) if not d.is_empty() else null
	if c == null:
		_dice(ty, false, "non nasce")
		restano -= 1
		return
	add_child(c)
	c.position = posto
	if c is Bestia:
		_livelli(ty, c)
	await _aspetta(c, 0.4, 1.0)
	await _aspetta(c, 0.4)
	await _attacchi(ty, c, float(d.get("aspd", 1500)) / 1000.0)
	if c is Bestia:
		await _insegue(ty, c)
		await _colpita(ty, c)
	if float(c.get("durata_lancio")) > 0.0:
		await _lancio(ty, c, c.get("durata_lancio"))
	c.attacca()
	await _aspetta(c, 0.25)
	c.muori()
	var v: Array = await _corri(c, 2.2)
	_dice(ty, v[0] < 12.0, "morte a metà di un attacco: al più %.1f altezze al secondo (a %.2f)" % v)
	c.queue_free()
	restano -= 1


## Tre compagni che partono nello stesso istante, quattro volte: mai tutti lo stesso gesto, e due vicini mai (chi viene dopo guarda chi è partito prima).
func _insieme(chi: Array) -> void:
	righe["insieme"] = []
	for k in range(chi.size()):
		var branco: Array = []
		for i in range(3):
			var c := Mostri.crea(chi[k], Dati.MOBS[chi[k]])
			add_child(c)
			c.position = Vector3(-20.0 - k * 12.0 + i * 1.5, 0, 0)
			branco.append(c)
		await _aspetta(branco[0], 0.2)
		var fatti: Array = []
		for giro in range(4):
			var che: Array = branco.map(func(c: Personaggio) -> String:
				c.attacca()
				return _che_fa(c))
			fatti.append(che)
			for i in range(40):
				for c: Personaggio in branco:
					c.muovi(0.0, dt)
				await get_tree().process_frame
		_dice("insieme", fatti.all(func(x: Array) -> bool: return x[0] != x[1] and x[1] != x[2]), "%s: %s" % [chi[k], str(fatti)])
		for c: Personaggio in branco:
			c.queue_free()
	restano -= 1


## Un mostro ucciso cade e resta a terra, anche dopo l'aggiornamento che segue il colpo mortale: lì il server manda la vita a zero ma non il segno di
## morte (quello è di chi gioca), e una volta il mostro si rialzava. Con l'entità vera, come la muove gioco.gd.
func _uccisi(chi: Array) -> void:
	righe["uccisi"] = []
	var morti: Array = []
	for k in range(chi.size()):
		var e := Entita.da_info({"id": 900 + k, "k": "m", "ty": chi[k], "n": chi[k], "x": -60.0 - k * 4.0, "z": 0.0, "r": 0.0, "hp": 100.0, "mhp": 100.0, "lvl": 1})
		add_child(e)
		morti.append(e)
	await get_tree().create_timer(0.6).timeout
	var alte: Array = morti.map(_cima)
	for e: Entita in morti:
		e.morto = true
		e.cadi()
	await get_tree().process_frame
	for e: Entita in morti:
		e.aggiorna([e.id, e.x, e.z, 0.0, 0, 100, 1, 0])
	await get_tree().create_timer(2.4).timeout
	for k in range(chi.size()):
		var e: Entita = morti[k]
		var ora := _cima(e)
		_dice("uccisi", e.corpo.morto and ora < alte[k] * 0.6 and e.corpo.position.y < -0.05, "%s: in piedi la testa è a %.2f m, due secondi dopo il colpo mortale a %.2f, e il corpo affonda (%.2f)" % [chi[k], alte[k], ora, e.corpo.position.y])
		e.queue_free()
	restano -= 1


## Il punto più alto della figura (un osso, o il perno di quelle mosse da codice), dal suo suolo.
func _cima(e: Entita) -> float:
	if e.corpo is Mostri.Fluttuante:
		return (e.corpo as Mostri.Fluttuante).perno.position.y
	var r := 0.0
	for i in range(e.corpo.scheletro.get_bone_count()):
		r = maxf(r, (e.corpo.global_transform.affine_inverse() * e.corpo.scheletro.global_transform * e.corpo.scheletro.get_bone_global_pose(i).origin).y)
	return r


func _attacchi(ty: String, c: Personaggio, ritmo: float) -> void:
	c.ritmo = ritmo
	var visti := {}
	for k in range(2):
		var segno := c.attacca()
		visti[_che_fa(c)] = snappedf(segno, 0.001)
		var v: Array = await _corri(c, maxf(ritmo, 1.3), Vector2(segno - 0.2, segno + 0.2))
		_dice(ty, v[0] < 10.0, "%s: fuori dal colpo al più %.1f altezze al secondo (a %.2f)" % [visti.keys()[-1], v[0], v[1]])
	_dice(ty, visti.size() == 2, "due attacchi che si alternano: %s" % str(visti))
	# il colpo prende qualcuno: il gesto resta lì un istante, poi finisce
	await _aspetta(c, c.attacca() + 0.01)
	var da := _dov_e(c)
	c.call("ferma_sul_colpo", 0.06)
	await _aspetta(c, 0.05)
	var a := _dov_e(c) - da
	await _aspetta(c, 0.2)
	var b := _dov_e(c) - da
	_dice(ty, a < 0.025 and b > 0.12 and b < 0.25, "sosta sul colpo: in 0,05 s avanza di %.3f, in 0,25 di %.3f" % [a, b])
	await _aspetta(c, 1.0)


## Attacca mentre insegue. La posa vera, con le zampe che corrono sotto il gesto, si legge quando lo scheletro è finito di calcolare.
func _insegue(ty: String, c: Bestia) -> void:
	var h := c.altezza * c.scale.y
	var vera := {"p": PackedVector3Array()}
	var leggi := func() -> void: vera.p = _ossa(c)
	c.scheletro.skeleton_updated.connect(leggi)
	await _aspetta(c, 0.4, 4.0)
	var corsa := {"basso": 99.0, "da": 99.0, "a": -99.0}
	var gesto := {"basso": 99.0, "da": 99.0, "a": -99.0}
	var osso: int = c._zampe._ossa.dietro[2]                       # il piede (o la zampa di dietro) di sinistra
	var t := -0.8                                                  # da quando parte l'attacco
	var segno := 0.0
	var ripresa := -1.0
	while t < 1.2:
		if t >= 0.0 and segno == 0.0:
			segno = c.attacca()
		await _passo(c, 4.0)
		t += dt
		if segno > 0.0 and ripresa < 0.0 and String(c.player.current_animation) == "corsa":
			ripresa = t
		if segno > 0.0 and t > segno + 0.1:
			continue
		var r := corsa if segno == 0.0 else gesto
		for p: Vector3 in vera.p:
			r.basso = minf(r.basso, p.y / h)
		r.da = minf(r.da, vera.p[osso].z / h)
		r.a = maxf(r.a, vera.p[osso].z / h)
	c.scheletro.skeleton_updated.disconnect(leggi)
	_dice(ty, gesto.a - gesto.da > (corsa.a - corsa.da) * 0.5, "attacca mentre insegue: il piede fa %.2f altezze, correndo %.2f" % [gesto.a - gesto.da, corsa.a - corsa.da])
	_dice(ty, gesto.basso > corsa.basso - 0.04, "… e niente affonda: osso più basso %.3f, correndo %.3f" % [gesto.basso, corsa.basso])
	_dice(ty, ripresa > segno and ripresa < segno + 0.25, "… poi riprende a correre a %.2f; il colpo era a %.2f" % [ripresa, segno])


func _colpita(ty: String, c: Bestia) -> void:
	await _aspetta(c, 0.3, 5.0)
	c.colpito()
	await _aspetta(c, 0.03, 5.0)
	_dice(ty, c._scossa != null and c._scossa.active and String(c.player.current_animation) == "corsa", "colpita in corsa: corre ancora e cede la schiena")
	await _aspetta(c, 1.6)
	_dice(ty, not c._scossa.active, "… poi la schiena si ferma")
	c.colpito()
	await _passo(c, 0.0)
	_dice(ty, String(c.player.current_animation) == "colpito", "colpita da ferma: sobbalza tutta (%s)" % c.player.current_animation)
	await _aspetta(c, 0.8)


## Il lancio arriva a segno quando dice il server, e il suo colpo (che arriva dal gioco come un attacco) non fa partire un altro gesto.
func _lancio(ty: String, c: Personaggio, quanto: float) -> void:
	var dice := c.lancia()
	var v: Array = await _corri(c, quanto, Vector2(quanto - 0.25, 99.0))
	var pos := _dov_e(c)
	var manca := c.attacca()
	_dice(ty, absf(dice - quanto) < 0.02 and _che_fa(c) == "lancio" and manca < 0.05, "lancio di %.1f s: promette %.2f; alla fine sta facendo «%s» e manca %.3f" % [quanto, dice, _che_fa(c), manca])
	_dice(ty, v[0] < 9.0, "… mentre si carica al più %.1f altezze al secondo (a %.2f)" % v)
	if c is Bestia:
		_dice(ty, absf(pos - Gesti.segno("lancio", c.famiglia)) < 0.06, "… e il disegno è a %.3f (a segno: %.3f)" % [pos, Gesti.segno("lancio", c.famiglia)])
		await _aspetta(c, 0.3, 5.0)
		_dice(ty, String(c.player.current_animation) == "corsa", "… il bersaglio scappa: riprende a correre (%s)" % c.player.current_animation)
	await _aspetta(c, 1.2)
	c.lancia()
	await _aspetta(c, 1.0)
	c.smetti()
	await _aspetta(c, 0.7)
	_dice(ty, _che_fa(c) == "fermo" if c is Bestia else not c.get("in_gesto"), "lancio interrotto: torna ferma")
	c.lancia()
	await _aspetta(c, quanto - 0.6)
	manca = c.attacca()
	_dice(ty, manca > 0.03 and manca < 0.2, "colpo in anticipo sul lancio: scatta subito, fra %.3f s" % manca)
	await _aspetta(c, 1.2)
