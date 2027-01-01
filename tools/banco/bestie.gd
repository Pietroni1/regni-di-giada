extends Node3D
## Vedi bestie.sh. Tutti i corpi insieme, ognuno con la sua fila di gesti: si guardano i tempi e quanto corrono le ossa da un fotogramma all'altro
## (in altezze della figura al secondo: un colpo ne fa 15-20 per un decimo di secondo, tutto il resto sta sotto le 10).
const TUTTE := ["lupo", "lupo_alfa", "sciacallo_dune", "cinghiale", "cinghiale_zanne_ferro", "orso_nero", "orso_ventre_giada", "tigre_spettrale", "leone_giada",
	"scimmia", "scimmia_urlatrice", "statua_muschio", "colosso_ardente", "lupo_anziano", "servo_senza_nome", "vegliardo_nevi", "spirito_lanterna", "ombra_cripta", "dama_luna",
	"lama_errante", "lancia_errante", "stendardo_caduti", "fungo_saltatore", "fungo_sporifero", "patriarca_micelio", "serpe_dune", "serpe_sputabraci", "cobra_eclissi"]
var orologio: Object = load("res://script/gesti.gd")
var dt := 1.0 / 60.0
var _dato := 1.0 / 60.0          # il dt passato all'ultimo `muovi` (con l'orologio vero può essere un altro da quello del fotogramma dopo)
const ISTANTI := 120             # in quanti istanti si guarda una falcata
const GIRI := 6                  # quante volte ogni gesto si prova in corsa
var _viste := {}                 # le specie di cui si sono già guardati passo e corsa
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
	_uccisi(["lupo", "statua_muschio", "spirito_lanterna", "bandito", "volpe_lumi"])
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


## La mesh, se è di quelle scolpite (tools/effetti/belve.py: si riconoscono dal colore dei vertici).
func _scolpita(c: Personaggio) -> ArrayMesh:
	for n in c.scheletro.get_children():
		var m: ArrayMesh = (n as MeshInstance3D).mesh as ArrayMesh if n is MeshInstance3D else null
		if m != null and m.surface_get_format(0) & Mesh.ARRAY_FORMAT_COLOR != 0:
			return m
	return null


## Una bestia scolpita ha trentamila triangoli: da lontano devono calare, sennò un branco in fondo al prato pesa come uno addosso. I livelli li fa Godot
## all'importazione, e gli spigoli sdoppiati bastano a fermarlo al primo.
func _livelli(ty: String, c: Personaggio) -> void:
	var m := _scolpita(c)
	if m == null:
		return
	var l: Array = (m.get("_surfaces")[0] as Dictionary).get("lods", [])
	var ultimo := (l[-1] as PackedByteArray).size() / 6 if not l.is_empty() else m.surface_get_array_index_len(0) / 3
	var punti := m.surface_get_array_len(0)
	var uno := Mostri.GIGANTI.has(ty)                # un gigante è uno solo, e grande: di triangoli ne ha sessantamila e può tenerne di più
	_dice(ty, l.size() >= (4 if uno else 8) and ultimo < (14000 if uno else 1500) and punti < 65536, "scolpita: %d triangoli, %d vertici, da lontano cala in %d passi fino a %d" % [
			m.surface_get_array_index_len(0) / 3, punti, l.size() / 2, ultimo])


## Le figure mosse da codice (serpi, lanterne, funghi, lame, ombre): quanti triangoli e quanti pezzi. Di un branco se ne vedono cinque insieme, e ogni pezzo è un disegno, con la sua ombra.
## Si pretende solo da quelle nello stile nuovo (creatura_antica): le altre si contano e basta.
func _peso(ty: String, c: Personaggio, d: Dictionary) -> void:
	var triangoli := 0
	var pezzi := 0
	var nuova := false
	for n: MeshInstance3D in c.find_children("*", "MeshInstance3D", true, false):
		if n.mesh == null:
			continue
		pezzi += 1
		var m := n.material_override as ShaderMaterial
		nuova = nuova or (m != null and m.shader != null and m.shader.resource_path.contains("creatura_antica"))
		for i in range(n.mesh.get_surface_count()):
			var a := n.mesh.surface_get_arrays(i)
			triangoli += (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3 if a[Mesh.ARRAY_INDEX] != null else (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	var tetto: Array = [45000, 14] if d.get("boss", false) else ([16000, 9] if d.get("elite", false) or int(d.get("hp", 0)) >= 1000 else [9000, 7])
	_dice(ty, not nuova or (triangoli <= tetto[0] and pezzi <= tetto[1]), "pesa %d triangoli in %d pezzi (tetto %d e %d)" % [triangoli, pezzi, tetto[0], tetto[1]])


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
	if c is Mostri.Fluttuante:
		_peso(ty, c, d)
	if c is Bestia:
		_livelli(ty, c)
		if (c as Bestia).ingrandita > 0.0:
			_andature(ty, c, float(d.get("speed", 5.0)))
	await _aspetta(c, 0.4, 1.0)
	await _aspetta(c, 0.4)
	await _attacchi(ty, c, float(d.get("aspd", 1500)) / 1000.0)
	if c is Bestia:
		await _insegue(ty, c, float(d.get("speed", 5.0)))
		await _colpita(ty, c, float(d.get("speed", 5.0)))
	if float(c.get("durata_lancio")) > 0.0:
		await _lancio(ty, c, c.get("durata_lancio"), float(d.get("speed", 5.0)))
	c.attacca()
	await _aspetta(c, 0.25)
	c.muori()
	var v: Array = await _corri(c, 2.2)
	_dice(ty, v[0] < 12.0, "morte a metà di un attacco: al più %.1f altezze al secondo (a %.2f)" % v)
	if c.has_meta("fuoco"):
		_dice(ty, _spenta(c), "i fuochi che si porta dietro si spengono con lei")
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
		if e.corpo.has_meta("fuoco"):
			_dice("uccisi", _spenta(e.corpo), "%s: e i suoi fuochi sono spenti" % chi[k])
		e.queue_free()
	restano -= 1


## I fuochi di una volpe sono spenti (`vivo` in bestia.gdshaderinc).
func _spenta(c: Personaggio) -> bool:
	var nome := String(c.get_meta("fuoco")) if c.get_meta("fuoco") is String else "vivo"          # (come Bestia._vivi: la Madre delle Canne ha un parametro suo)
	return c.scheletro.get_children().all(func(n: Node) -> bool:
		var vivo: Variant = (n as MeshInstance3D).get_instance_shader_parameter(nome) if n is MeshInstance3D else 0.0
		return vivo != null and float(vivo) < 0.001)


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


## I punti della pelle che possono toccare terra, per ogni zampa (osso → [[osso, posto rispetto a lui, peso], …] di ogni punto): i più bassi comunque la si giri.
func _piante(c: Bestia) -> Dictionary:
	var mi: MeshInstance3D = c.scheletro.get_children().filter(func(n: Node) -> bool: return n is MeshInstance3D)[0]
	var dati := (mi.mesh as ArrayMesh).surface_get_arrays(0)
	var punti: PackedVector3Array = dati[Mesh.ARRAY_VERTEX]
	var ossa: PackedInt32Array = dati[Mesh.ARRAY_BONES]
	var pesi: PackedFloat32Array = dati[Mesh.ARRAY_WEIGHTS]
	var per := ossa.size() / punti.size()
	var lega: Array = range(mi.skin.get_bind_count()).map(func(i: int) -> int: return mi.skin.get_bind_bone(i) if mi.skin.get_bind_bone(i) >= 0 else c.scheletro.find_bone(mi.skin.get_bind_name(i)))
	var r := {}
	for nome: String in ["paw_fL", "paw_fR", "paw_bL", "paw_bR"]:
		var osso := Destrieri.osso(c.scheletro, nome)
		var suoi := PackedInt32Array()
		var locali := PackedVector3Array()
		for v in range(punti.size()):
			var capo := 0
			for k in range(1, per):
				capo = k if pesi[v * per + k] > pesi[v * per + capo] else capo
			if lega[ossa[v * per + capo]] == osso:
				suoi.append(v)
				locali.append(c.scheletro.get_bone_global_rest(osso).basis * (mi.skin.get_bind_pose(ossa[v * per + capo]) * punti[v]))
		var scelti := {}
		for su in range(-60, 121, 12):
			for lato in [-25.0, 0.0, 25.0]:
				var giu := (Basis(Vector3.BACK, deg_to_rad(lato)) * Basis(Vector3.RIGHT, deg_to_rad(su))).inverse() * Vector3.DOWN
				var primo := -INF
				var quale := 0
				for i in range(locali.size()):
					var quanto := locali[i].dot(giu)
					if quanto > primo:
						primo = quanto
						quale = suoi[i]
				scelti[quale] = true
		r[osso] = scelti.keys().map(func(v: int) -> Array: return range(per).filter(func(k: int) -> bool: return pesi[v * per + k] > 0.0).map(
				func(k: int) -> Array: return [lega[ossa[v * per + k]], mi.skin.get_bind_pose(ossa[v * per + k]) * punti[v], pesi[v * per + k]]))
	return r


## Dov'è adesso ogni punto di una zampa, nelle misure del disegno (terra = 0).
func _pelle(sk: Skeleton3D, punti: Array) -> PackedVector3Array:
	var r := PackedVector3Array()
	for p: Array in punti:
		var qui := Vector3.ZERO
		for o: Array in p:
			qui += (sk.get_bone_global_pose(o[0]) * (o[1] as Vector3)) * float(o[2])
		r.append(qui)
	return r


## Passo e corsa (tools/gesti/andature.py), sulla mesh che si vede e fra un quadro e l'altro: la zampa che poggia non affonda e non pattina sul terreno che le scorre
## sotto. Poi quello che ne fa il client alle velocità che dà il server, a spasso (speed × 0,4) e in caccia: con che andatura va, a che ritmo, e se le zampe tengono il passo.
func _andature(ty: String, c: Bestia, v: float) -> void:
	var sk := c.scheletro
	if not _viste.has(c.famiglia):
		_viste[c.famiglia] = true
		var piante := _piante(c)
		c.player.play("fermo", 0.0)
		c.player.seek(0.0, true)
		var terra := INF
		for osso: int in piante:
			for p in _pelle(sk, piante[osso]):
				terra = minf(terra, p.y)
		if _scolpita(c) != null:
			_dice(ty, absf(terra) < 0.012, "da ferma le zampe toccano terra a %.1f cm" % (terra * 100.0))
		for quale: String in ["passo", "corsa"]:
			var dura := c.player.get_animation(quale).length
			var va := float(Gesti.di(quale, c.famiglia).get("va", 0.0))
			var affonda := 0.0
			var pattina := 0.0
			var poggia := 1.0
			var falcata := SuoniCreature.Falcata.new()
			falcata.guarda(c)
			var passi := 0
			c.player.play(quale, 0.0)
			for osso: int in piante:
				var prima := PackedVector3Array()
				var fatto := Vector2.ZERO                     # da dove a dove è strisciata in quest'appoggio
				var striscia := 0.0
				var giu := 0
				for i in range(2 * ISTANTI + 1):              # due giri: un appoggio può stare a cavallo della fine
					c.player.seek(fposmod(float(i) / ISTANTI, 1.0) * dura, true)
					var ora := _pelle(sk, piante[osso])
					var k := 0
					for j in range(ora.size()):
						k = j if ora[j].y < ora[k].y else k
					affonda = maxf(affonda, terra - ora[k].y)
					if ora[k].y < terra + 0.006:
						giu += 1
						if not prima.is_empty():
							striscia += ora[k].z - prima[k].z + va * dura / ISTANTI
							fatto = Vector2(minf(fatto.x, striscia), maxf(fatto.y, striscia))
							pattina = maxf(pattina, fatto.y - fatto.x)
						prima = ora
					else:
						prima = PackedVector3Array()
						striscia = 0.0
						fatto = Vector2.ZERO
				poggia = minf(poggia, giu / (2.0 * ISTANTI))
			for i in range(3 * ISTANTI):
				c.player.seek(fposmod(float(i) / ISTANTI, 1.0) * dura, true)
				var posati := falcata.posati(0.0, dura / ISTANTI)
				passi += posati if i >= ISTANTI else 0            # (al primo giro prende le misure)
			_dice(ty, va > 0.0 and affonda < 0.02 and pattina < 0.06 and poggia > 0.12, "%s a %.1f m/s, falcata %.2f m: la zampa che poggia affonda di %.1f cm e pattina di %.1f; ognuna sta a terra almeno il %d%%" % [
					quale, va, va * dura, affonda * 100.0, pattina * 100.0, roundi(poggia * 100.0)])
			if c.ingrandita >= SuoniCreature.GIGANTE:
				_dice(ty, passi == 8, "… e i suoi passi si sentono: %d in due falcate" % passi)
	for come: Array in [["a spasso", v * 0.4], ["in caccia", v]]:
		var quale := c.andatura(come[1])
		var r := c.ritmo_di(quale, come[1])
		_dice(ty, r > 0.45 and r < 1.6 and absf(c._va(quale) * r / float(come[1]) - 1.0) < 0.02, "%s a %.1f m/s: %s a ritmo %.2f" % [come[0], come[1], quale, r])
	c.player.play("fermo", 0.0)


## Attacca mentre insegue, alla velocità vera, con ognuno dei suoi gesti. La posa, con le zampe che corrono sotto il gesto, si legge quando lo scheletro è finito
## di calcolare.
func _insegue(ty: String, c: Bestia, v: float) -> void:
	var h := c.altezza * c.scale.y
	var vera := {"p": PackedVector3Array()}
	var leggi := func() -> void: vera.p = _ossa(c)
	var corre := c.andatura(v)
	var osso: int = c._zampe._ossa.dietro[2]                       # il piede (o la zampa di dietro) di sinistra
	var bacino: int = c._zampe._ossa.bacino[0]
	var code := range(c.scheletro.get_bone_count()).filter(func(i: int) -> bool: return c.scheletro.get_bone_name(i).begins_with("tail"))
	c.scheletro.skeleton_updated.connect(leggi)
	await _aspetta(c, 0.4, v)
	var corsa := {"basso": 99.0, "strada": 0.0, "tempo": 0.0, "era": vera.p[osso].z - vera.p[bacino].z}
	var guarda := func(r: Dictionary) -> void:
		for i in range(vera.p.size()):
			if not i in code:                                      # (la coda può sfiorare l'erba)
				r.basso = minf(r.basso, vera.p[i].y / h)
		var ora: float = vera.p[osso].z - vera.p[bacino].z
		r.strada += absf(ora - r.era) / h
		r.tempo += dt
		r.era = ora
	var t := 0.0
	while t < 0.8:
		await _passo(c, v)
		t += dt
		guarda.call(corsa)
	var fatti := {}
	for k in range(c.attacchi.size() * GIRI):                       # ogni gesto più volte, cominciato con le zampe a un punto diverso della falcata
		var gesto := {"basso": 99.0, "strada": 0.0, "tempo": 0.0, "era": vera.p[osso].z - vera.p[bacino].z}
		var segno := c.attacca()
		var quale := _che_fa(c)
		var ripresa := -1.0
		t = 0.0
		while t < 1.1 + k * 0.047:
			await _passo(c, v)
			t += dt
			if ripresa < 0.0 and String(c.player.current_animation) == corre:
				ripresa = t
			if t <= segno + 0.1:
				guarda.call(gesto)
		var f: Dictionary = fatti.get_or_add(quale, {"piede": 99.0, "basso": 99.0, "dopo": [99.0, -99.0]})
		f.piede = minf(f.piede, gesto.strada / gesto.tempo)
		f.basso = minf(f.basso, gesto.basso)
		f.dopo = [minf(f.dopo[0], ripresa - segno), maxf(f.dopo[1], ripresa - segno)]
	for quale: String in fatti:
		var f: Dictionary = fatti[quale]
		_dice(ty, f.piede > corsa.strada / corsa.tempo * 0.6, "%s mentre insegue: il piede fa almeno %.1f altezze al secondo, correndo %.1f" % [quale, f.piede, corsa.strada / corsa.tempo])
		_dice(ty, f.basso > corsa.basso - 0.03, "… e niente affonda: osso più basso %.3f, correndo %.3f" % [f.basso, corsa.basso])
		_dice(ty, f.dopo[0] > 0.0 and f.dopo[1] < 0.25, "… poi riprende a correre fra %.2f e %.2f s dopo il colpo" % f.dopo)
	c.scheletro.skeleton_updated.disconnect(leggi)


func _colpita(ty: String, c: Bestia, v: float) -> void:
	await _aspetta(c, 0.3, v)
	c.colpito()
	await _aspetta(c, 0.03, v)
	_dice(ty, c._scossa != null and c._scossa.active and String(c.player.current_animation) == c.andatura(v), "colpita in corsa: corre ancora e cede la schiena")
	await _aspetta(c, 1.6)
	_dice(ty, not c._scossa.active, "… poi la schiena si ferma")
	c.colpito()
	await _passo(c, 0.0)
	_dice(ty, String(c.player.current_animation) == "colpito", "colpita da ferma: sobbalza tutta (%s)" % c.player.current_animation)
	await _aspetta(c, 0.8)


## Il lancio arriva a segno quando dice il server, e il suo colpo (che arriva dal gioco come un attacco) non fa partire un altro gesto.
func _lancio(ty: String, c: Personaggio, quanto: float, corre: float) -> void:
	var dice := c.lancia()
	var v: Array = await _corri(c, quanto, Vector2(quanto - 0.25, 99.0))
	var pos := _dov_e(c)
	var manca := c.attacca()
	_dice(ty, absf(dice - quanto) < 0.02 and _che_fa(c) == "lancio" and manca < 0.05, "lancio di %.1f s: promette %.2f; alla fine sta facendo «%s» e manca %.3f" % [quanto, dice, _che_fa(c), manca])
	_dice(ty, v[0] < 9.0, "… mentre si carica al più %.1f altezze al secondo (a %.2f)" % v)
	if c is Bestia:
		_dice(ty, absf(pos - Gesti.segno("lancio", c.famiglia)) < 0.06, "… e il disegno è a %.3f (a segno: %.3f)" % [pos, Gesti.segno("lancio", c.famiglia)])
		await _aspetta(c, 0.3, corre)
		_dice(ty, String(c.player.current_animation) == (c as Bestia).andatura(corre), "… il bersaglio scappa: riprende a correre (%s)" % c.player.current_animation)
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
