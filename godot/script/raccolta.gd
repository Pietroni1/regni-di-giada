class_name Raccolta
extends Node3D
## I mestieri nel mondo (server/mestieri.js, note/mestieri.md): le piante, le vene e i cristalli da raccogliere (dati/nodi.json, scritti da shared/nodi.js), il gesto, quello che ne esce, e la lucciola
## che porta al prossimo. Tiene anche lo stato dei propri mestieri; la finestra è finestra_mestieri.gd. Qui non si decide niente: si chiede e si mostra.
##   gioco.raccolta.stato      { io { mestiere: punti }, nodi { indice: ms che mancano }, g giorno, sella }
##   gioco.raccolta.vicino()   l'indice del nodo che si può prendere adesso, o -1

const MISURA := 3.0
const VISTA := 74.0
## Che forma ha ogni nodo (tools/effetti/mestieri.py), per tipo e per fascia, e di che colore sono la sua luce e la sua lucciola.
const FORME := [["cespo_brace", "orchidea_nebbia", "radice_luna"], ["vena_ferro", "vena_argento", "sasso_stella"], ["quarzo_fonte", "ametista_velata", "cristallo_vuoto"]]
const LUCI := [[Color(1.0, 0.50, 0.22), Color(0.74, 0.56, 1.0), Color(0.66, 0.80, 1.0)], [Color(1.0, 0.66, 0.42), Color(0.86, 0.94, 1.0), Color(0.42, 0.70, 1.0)], [Color(0.70, 0.94, 1.0), Color(0.66, 0.40, 1.0), Color(0.80, 0.74, 1.0)]]
const COLORE := Color(0.98, 0.86, 0.56)          # le righe in chat e i nomi

var gioco
var stato := {"io": {}, "nodi": {}, "g": 0}
var finestra: FinestraMestieri
var nodi: Array = []
var maestro := 0                                 # il maestro con cui si è parlato per ultimo
var _torna := {}                                 # indice → quando torna (sul nostro `_orologio`)
var _vivi := {}                                  # indice → { n Node3D, y }
var _fra := 0.0
var _orologio := 0.0                             # millisecondi di gioco da quando si è entrati (non quelli veri: nei filmati a passo il gioco va più piano)
var _faccio := {}                                # { i, da, ms }: si sta raccogliendo
var _lucciola: Lucciola = null


## Dopo che il gioco ha creato l'interfaccia.
func aggancia() -> void:
	nodi = JSON.parse_string(FileAccess.get_file_as_string("res://dati/nodi.json"))
	finestra = FinestraMestieri.new()
	finestra.raccolta = self
	gioco.hud.finestre.aggiungi(finestra)
	Rete.su("mest", _su_stato)
	Rete.su("racc", _su_comincia)
	Rete.su("racno", func(_m: Dictionary) -> void: _faccio = {})
	Rete.su("raccolto", _su_raccolto)
	Rete.su("mestfatto", _su_fatto)
	Rete.su("tinto", func(m: Dictionary) -> void:
		if gioco.me != null:
			gioco.me.info["tn"] = m.get("tn")
			gioco.me.info["gu"] = m.get("gu")
			gioco.me._costruisci()
			gioco.fx.stelle(gioco.me.petto(), Dati.colore(int(Dati.gioco.MESTIERI.tinte[String(m.tn)][1])) if m.get("tn") != null else COLORE, 18, 2.4, 0.9))


# ------------------------------------------------------------------ che cosa so fare
func rango(mestiere: String) -> int:
	if not (stato.io as Dictionary).has(mestiere):
		return 0
	return rango_di(int(stato.io[mestiere]))


static func rango_di(punti: int) -> int:
	var R: Array = Dati.gioco.MESTIERI.ranghi
	var r := 0
	while r + 1 < R.size() and punti >= int(R[r + 1][1]):
		r += 1
	return r + 1


## Il mestiere che raccoglie questo tipo di nodo.
static func mestiere_di(tipo: int) -> String:
	var che := String(Dati.gioco.MESTIERI.tipi[tipo])
	for k: String in Dati.gioco.MESTIERI.mestieri:
		if String(Dati.gioco.MESTIERI.mestieri[k].raccoglie) == che:
			return k
	return ""


func rigoglioso(i: int) -> bool:          # uguale a shared/nodi.js
	return (((i * 7919 + (int(stato.g) % 4096) * 104729 + 13) & 0xFFFFFFFF) >> 3) % int(Dati.gioco.MESTIERI.rigoglio) == 0


## Il nodo c'è (per me), e lo so prendere?
func pronto(i: int) -> bool:
	return not (_torna.has(i) and float(_torna[i]) > _orologio) and rango(mestiere_di(int(nodi[i][0]))) > int(nodi[i][1])


## Il più vicino che si può prendere, entro `quanto` metri; -1 se non ce n'è.
func vicino(quanto := -1.0) -> int:
	var d := float(Dati.gioco.MESTIERI.raggio) - 0.3 if quanto < 0.0 else quanto
	var meglio := -1
	for i in _vivi:
		var q := Vector2(float(nodi[i][2]) - gioco.me.x, float(nodi[i][3]) - gioco.me.z).length()
		if q < d and pronto(i):
			d = q
			meglio = i
	return meglio


## Il tasto per raccogliere: vero se c'era un nodo a portata (o abbastanza vicino da andarci).
func prendi() -> bool:
	if not _faccio.is_empty():
		return true
	var i := vicino()
	if i >= 0:
		chiedi(i)
		return true
	i = vicino(22.0)
	if i >= 0:
		gioco.intento = {"tipo": "nodo", "i": i, "x": float(nodi[i][2]), "z": float(nodi[i][3])}
		return true
	return false


func chiedi(i: int) -> void:
	gioco.me.r = atan2(float(nodi[i][2]) - gioco.me.x, float(nodi[i][3]) - gioco.me.z)
	Rete.manda({"t": "mest", "a": "raccogli", "i": i})


## Un clic su un nodo: il punto dello schermo più vicino, entro 46 punti. Vero se se n'è occupato.
func clic(p: Vector2, cam: Camera3D) -> bool:
	var d := 46.0
	var chi := -1
	for i in _vivi:
		var c: Vector3 = (_vivi[i].n as Node3D).global_position + Vector3(0, 0.35, 0)
		if cam.is_position_behind(c) or c.distance_to(gioco.me.global_position) > 40.0 or (_torna.has(i) and float(_torna[i]) > _orologio):
			continue
		var q := cam.unproject_position(c).distance_to(p)
		if q < d:
			d = q
			chi = i
	if chi < 0:
		return false
	gioco.intento = {"tipo": "nodo", "i": chi, "x": float(nodi[chi][2]), "z": float(nodi[chi][3])}
	return true


# ------------------------------------------------------------------ dal server
func _su_stato(m: Dictionary) -> void:
	stato = m
	_torna.clear()
	for k in m.get("nodi", {}):
		_torna[int(k)] = _orologio + float(m.nodi[k])
	if m.has("npc"):
		maestro = int(m.npc)
		var e = gioco.ents.get(maestro)
		var chi := _insegna(e)
		if chi != "" and String(e.info.role) == "scrivano":          # gli altri maestri hanno una finestra loro, col pulsante del mestiere
			gioco.hud.finestre.servizio(m, "Il mestiere: %s" % String(Dati.gioco.MESTIERI.mestieri[chi].nome), finestra, func() -> void: finestra.di(chi))
	_fra = 0.0
	finestra.aggiorna()


## Il mestiere che insegna un'entità ("" se nessuno).
static func _insegna(e) -> String:
	if e == null:
		return ""
	for k: String in Dati.gioco.MESTIERI.mestieri:
		if String(Dati.gioco.MESTIERI.mestieri[k].maestro) == String(e.info.get("role", "")):
			return k
	return ""


## Il maestro di un mestiere, se è abbastanza vicino da lavorarci accanto.
func maestro_vicino(k: String) -> bool:
	var ruolo := String(Dati.gioco.MESTIERI.mestieri[k].maestro)
	for e: Entita in gioco.ents.values():
		if e.tipo == "n" and String(e.info.get("role", "")) == ruolo and Vector2(e.x - gioco.me.x, e.z - gioco.me.z).length() <= float(Dati.gioco.MESTIERI.vicino):
			return true
	return false


func _su_comincia(m: Dictionary) -> void:
	var i := int(m.i)
	_faccio = {"i": i, "da": _orologio, "ms": int(m.ms)}
	gesto(gioco.me, i, float(m.ms) / 1000.0)


## Chi raccoglie, io o un altro: le erbe in ginocchio, vene e cristalli a colpi, con l'arma che si ha in mano.
func gesto(chi: Entita, i: int, dura: float) -> void:
	if chi == null or chi.corpo == null or i < 0 or i >= nodi.size():
		return
	var tipo := int(nodi[i][0])
	var dove := _punto(i)
	if tipo == 0:
		chi.corpo.cogli()
		Suoni.qui("ventaglio", dove, -14.0, 1.5, 1, 0.35)
		return
	var c: Color = LUCI[tipo][int(nodi[i][1])]
	for k in 2:
		get_tree().create_timer(0.02 + k * dura * 0.48, true, false, true).timeout.connect(func() -> void:
			if not is_instance_valid(chi) or chi.corpo == null or (chi == gioco.me and _faccio.is_empty()):
				return
			chi.corpo.attacca() if not chi.corpo.con_arco() else chi.corpo.cogli()
			get_tree().create_timer(0.26, true, false, true).timeout.connect(func() -> void:
				Suoni.qui("su_pietra" if tipo == 1 else "su_metallo", dove, -4.0, 1.0 if tipo == 1 else 1.5)
				gioco.fx.scintille(dove + Vector3(0, 0.45, 0), c, 12, 4.2, 0.45)
				gioco.fx.schegge(dove + Vector3(0, 0.3, 0), 5, 3.6)
				_scuoti(i)))


func _scuoti(i: int) -> void:
	if not _vivi.has(i):
		return
	var n: Node3D = _vivi[i].n
	var t := n.create_tween()
	t.tween_property(n, "rotation:z", 0.05, 0.05)
	t.tween_property(n, "rotation:z", 0.0, 0.28).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## Fatto: il nodo se ne va, la cosa vola in mano, e se ce n'è un altro la lucciola parte.
func _su_raccolto(m: Dictionary) -> void:
	_faccio = {}
	var i := int(m.i)
	var io: Dictionary = stato.io
	var k := String(m.m)
	var era := rango(k)
	if m.get("tot") != null:
		io[k] = int(m.tot)
	var pezzi: PackedStringArray = []
	for o: Array in m.l:
		pezzi.append("%s ×%d" % [Dati.ITEMS[String(o[0])].name, int(o[1])])
		_vola(String(o[0]), _punto(i) + Vector3(0, 0.4, 0) if i >= 0 else gioco.me.global_position + Vector3(0, 0.6, 0))
	gioco.hud.chat.append_text("[color=#%s]%s%s[/color]\n" % [COLORE.to_html(false), "Rigoglioso! " if int(m.get("ricco", 0)) == 1 else "", ", ".join(pezzi)])
	if i >= 0:
		_torna[i] = _orologio + float(m.get("ms", 540000))
		_via(i)
		Suoni.qui("raccoglie", _punto(i), -3.0)
		var c: Color = LUCI[int(nodi[i][0])][int(nodi[i][1])]
		gioco.fx.stelle(_punto(i) + Vector3(0, 0.5, 0), c, 26 if int(m.get("ricco", 0)) == 1 else 12, 2.6, 0.9)
		_accendi_lucciola(i)
	if era == rango(k):
		finestra.aggiorna()


func _vola(id: String, da: Vector3) -> void:
	var o := OggettoTerra.crea({"it": id, "n": 1})
	add_child(o)
	o.global_position = da
	o.preso(gioco.me, self)
	o.queue_free()


func _su_fatto(m: Dictionary) -> void:
	match String(m.k):
		"imparato":
			(stato.io as Dictionary).get_or_add(String(m.m), 0)          # lo stato arriva un attimo dopo l'annuncio: senza, la finestra non lo trovava fra i propri
			var d: Dictionary = Dati.gioco.MESTIERI.mestieri[String(m.m)]
			gioco.hud.momenti.zona(String(d.nome), "Il mestiere ce l'hai. Per la mano ci vorrà un po'.")
			Suoni.momento("momento_missione")
			finestra.di(String(m.m))
		"rango":
			gioco.hud.momenti.zona("%s: %s" % [Dati.gioco.MESTIERI.mestieri[String(m.m)].nome, Dati.gioco.MESTIERI.ranghi[int(m.r) - 1][0]], "C'è qualcosa di nuovo che sai fare.")
			Suoni.momento("momento_missione")
		"fatto":
			finestra.fatto(m)


# ------------------------------------------------------------------ le figure nel mondo
func _punto(i: int) -> Vector3:
	var x := float(nodi[i][2])
	var z := float(nodi[i][3])
	return Vector3(x, Dati.altezza(x, z), z)


func _process(dt: float) -> void:
	_orologio += dt * 1000.0
	if gioco == null or gioco.me == null or nodi.is_empty():
		return
	_fra -= dt
	if _fra > 0.0:
		return
	_fra = 0.45
	var qui := Vector2(gioco.me.x, gioco.me.z)
	for i in nodi.size():
		var d := qui.distance_to(Vector2(float(nodi[i][2]), float(nodi[i][3])))
		var c_e := not (_torna.has(i) and float(_torna[i]) > _orologio)
		if _vivi.has(i):
			if d > VISTA + 12.0:
				(_vivi[i].n as Node3D).queue_free()
				_vivi.erase(i)
			elif not c_e:
				_via(i)
			else:
				_luccica(i)
		elif d < VISTA and c_e:
			_nasce(i)


func _nasce(i: int) -> void:
	var v: Array = nodi[i]
	var f := String(FORME[int(v[0])][int(v[1])])
	var n := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = OggettoTerra.forma(f)
	mi.material_override = OggettoTerra._materia(f, f, [])
	mi.visibility_range_end = VISTA + 4.0
	mi.visibility_range_end_margin = 4.0
	mi.set_instance_shader_parameter("fase", fmod(i * 0.37, 1.0))
	n.add_child(mi)
	add_child(n)
	n.global_position = _punto(i)
	n.rotation.y = float(v[4])
	var ricco := rigoglioso(i)
	n.scale = Vector3.ONE * MISURA * (0.88 + 0.24 * fmod(i * 0.61, 1.0)) * (1.35 if ricco else 1.0)
	if int(v[0]) == 1:          # le pietre stanno sul pendio
		var x := float(v[2])
		var z := float(v[3])
		var su := Vector3(Dati.altezza(x - 0.6, z) - Dati.altezza(x + 0.6, z), 1.2, Dati.altezza(x, z - 0.6) - Dati.altezza(x, z + 0.6)).normalized()
		n.basis = Basis(Quaternion(Vector3.UP, su)) * n.basis
	if ricco:
		var l := Edifici.luce_notte(Vector3(0, 0.32, 0), LUCI[int(v[0])][int(v[1])], 1.6, 4.5, n)
		l.shadow_enabled = false
	_vivi[i] = {"n": n, "m": mi}
	_luccica(i)


## Il luccichio lo ha solo quello che si sa prendere: di notte, nell'erba, è quello che si cerca con gli occhi.
func _luccica(i: int) -> void:
	var mi: MeshInstance3D = _vivi[i].m
	mi.set_instance_shader_parameter("raro", LUCI[int(nodi[i][0])][int(nodi[i][1])])
	mi.set_instance_shader_parameter("spinta", (1.5 if rigoglioso(i) else 1.0) if pronto(i) else 0.0)


func _via(i: int) -> void:
	if not _vivi.has(i):
		return
	var n: Node3D = _vivi[i].n
	_vivi.erase(i)
	var t := n.create_tween()
	t.tween_property(n, "scale", n.scale * Vector3(1.15, 0.02, 1.15), 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	t.tween_callback(n.queue_free)


# ------------------------------------------------------------------ scritto sopra (targhette.gd) e sulla mappa piccola
## I nomi dei nodi vicini; quello che si può prendere dice il tasto, e mentre si raccoglie quanto manca.
func disegna(t: Control, cam: Camera3D) -> void:
	if gioco.me == null:
		return
	var pronto_qui := vicino()
	for i in _vivi:
		var n: Node3D = _vivi[i].n
		var d := Vector2(n.global_position.x - gioco.me.x, n.global_position.z - gioco.me.z).length()
		var so := pronto(i)
		if d > (16.0 if so else 7.0):
			continue
		var p3 := n.global_position + Vector3(0, 0.95 * n.scale.y / MISURA, 0)
		if cam.is_position_behind(p3):
			continue
		var p := cam.unproject_position(p3)
		var a := clampf((16.0 - d) / 4.0, 0.0, 1.0) if so else clampf((7.0 - d) / 2.0, 0.0, 1.0) * 0.75
		var v: Array = Dati.gioco.MESTIERI.nodi[String(Dati.gioco.MESTIERI.tipi[int(nodi[i][0])])][int(nodi[i][1])]
		var nome := String(v[0])
		if not _faccio.is_empty() and int(_faccio.i) == i:
			var k := clampf((_orologio - float(_faccio.da)) / float(_faccio.ms), 0.0, 1.0)
			var r := Rect2(p + Vector2(-46, -2), Vector2(92, 7))
			t.draw_rect(r.grow(1.5), Color(0.03, 0.02, 0.02, 0.85))
			t.draw_rect(Rect2(r.position, Vector2(r.size.x * k, r.size.y)), COLORE)
			continue
		Pezzi.scrivi(t, p, nome, 18, Color(COLORE if so else Color(0.72, 0.70, 0.66), a), 0, Stile.titoli())
		if rigoglioso(i) and so:
			Pezzi.scrivi(t, p + Vector2(0, -19), "Rigoglioso", 15, Color(0.70, 1.0, 0.72, a), 0)
		if i == pronto_qui:
			var largo := Pezzi.larga(nome, 18, Stile.titoli())
			Pezzi.targa_tasto(t, p + Vector2(largo * 0.5 + 9.0, -17.0), Tasti.nome("interagisci"), 14, true)
		elif not so and d < 5.0:
			var m := mestiere_di(int(nodi[i][0]))
			var serve: String = "Serve un %s" % String(Dati.gioco.MESTIERI.mestieri[m].nome) if rango(m) == 0 else "Serve un %s" % String(Dati.gioco.MESTIERI.ranghi[int(nodi[i][1])][0])
			Pezzi.scrivi(t, p + Vector2(0, 17), serve, 15, Color(Stile.TESTO_3, a), 0)


## I punti per la mappa piccola: [posto, colore, è rigoglioso]. Solo quello che si sa prendere.
func segnati() -> Array:
	var l: Array = []
	for i in _vivi:
		if pronto(i):
			l.append([Vector2(float(nodi[i][2]), float(nodi[i][3])), LUCI[int(nodi[i][0])][int(nodi[i][1])], rigoglioso(i)])
	return l


## Che cosa dà un effetto fatto a mano (`decotto_tigre` → l'oggetto con la sua figura): per l'icona accanto al ritratto.
static func oggetto_di(effetto: String) -> String:
	if effetto == "festa":
		return "calderone"
	if (Dati.BUFFS.get(effetto, {}) as Dictionary).has("posto"):
		for id: String in Dati.ITEMS:
			if String(Dati.ITEMS[id].get("buff", "")) == effetto:
				return id
	return ""


## Il Calderone della Festa posato a terra: la pentola sulle sue pietre, la brace sotto, il vapore.
static func pentola() -> Node3D:
	var g := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = OggettoTerra.forma("calderone")
	mi.material_override = OggettoTerra._materia("calderone", "calderone", [])
	mi.scale = Vector3.ONE * MISURA
	mi.set_instance_shader_parameter("spinta", 0.0)
	g.add_child(mi)
	Edifici.luce_notte(Vector3(0, 0.25, 0.35), Color(1.0, 0.62, 0.34), 2.4, 6.0, g)
	var v := CPUParticles3D.new()
	v.amount = 14
	v.lifetime = 2.6
	v.preprocess = 2.0
	v.position = Vector3(0, 0.68, 0)
	v.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	v.emission_sphere_radius = 0.18
	v.direction = Vector3.UP
	v.spread = 14.0
	v.gravity = Vector3(0.05, 0.12, 0.0)
	v.initial_velocity_min = 0.32
	v.initial_velocity_max = 0.55
	v.scale_amount_min = 0.6
	v.scale_amount_max = 1.2
	var cresce := Curve.new()
	cresce.add_point(Vector2(0, 0.35))
	cresce.add_point(Vector2(1, 1.0))
	v.scale_amount_curve = cresce
	var sfuma := Gradient.new()
	sfuma.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	sfuma.colors = PackedColorArray([Color(0.40, 0.35, 0.28, 0.0), Color(0.40, 0.36, 0.30, 0.20), Color(0.30, 0.28, 0.26, 0.0)])
	v.color_ramp = sfuma
	var q := QuadMesh.new()
	q.size = Vector2(0.62, 0.62)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.vertex_color_use_as_albedo = true
	var tondo := GradientTexture2D.new()
	tondo.gradient = Gradient.new()
	tondo.gradient.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	tondo.fill = GradientTexture2D.FILL_RADIAL
	tondo.fill_from = Vector2(0.5, 0.5)
	tondo.fill_to = Vector2(1.0, 0.5)
	m.albedo_texture = tondo
	q.material = m
	v.mesh = q
	g.add_child(v)
	return g


## Gli effetti degli altri (e i propri) che manda il server: chi raccoglie, chi beve, il talismano che brucia, chi respira ancora. Vero se se n'è occupato.
func effetto(m: Dictionary, chi: Entita) -> bool:
	match String(m.get("k", "")):
		"racc":
			if chi != null and chi != gioco.me:
				gesto(chi, int(m.i), float(m.get("ms", 1300)) / 1000.0)
		"raccolto":
			if chi != null and chi != gioco.me and int(m.i) >= 0:
				gioco.fx.stelle(_punto(int(m.i)) + Vector3(0, 0.5, 0), LUCI[int(nodi[int(m.i)][0])][int(nodi[int(m.i)][1])], 8, 2.2, 0.8)
		"dono":
			if chi != null:
				var posto := String(Dati.BUFFS.get(String(m.b), {}).get("posto", ""))
				var id := oggetto_di(String(m.b))
				var c := Color(String(Dati.ITEMS.get(id, {}).get("color", "#e8c878")))
				gioco.fx.spirale(chi.global_position, c, 0.7, 2.2, 0.9, 2.0)
				gioco.fx.stelle(chi.petto(), c, 14, 1.8, 0.9, 0.6)
				Suoni.qui({"decotto": "goccia", "arma": "martello", "veste": "su_molle", "talismano": "stelle"}.get(posto, "stelle"), chi.global_position, -7.0, 1.2)
		"calderone":
			Suoni.qui("terra", Vector3(float(m.x), 0, float(m.z)), -6.0, 0.8)
			gioco.fx.polvere(Dati.suolo(float(m.x), float(m.z)), 0.9, 14)
		"carta":
			if chi != null:          # il talismano prende fuoco davanti al petto, e la cenere resta attorno a fare da scudo
				gioco.fx.fiamme(chi.petto(), Color(1.0, 0.56, 0.20), 22, 0.35, 1.2, 0.6)
				gioco.fx.cupola(chi.global_position, 1.35, Color(1.0, 0.62, 0.26), Color(0.30, 0.12, 0.05), 1.4)
				gioco.fx.petali(chi.petto(), Color(0.24, 0.20, 0.18), 22, 0.9, 1.6, 0.9)
				Suoni.qui("scudo", chi.global_position, -2.0, 1.15)
				if chi == gioco.me:
					gioco.hud.avvisa("La carta brucia, e ti fa da scudo")
		"respiro":
			if chi != null:
				gioco.fx.colonna(chi.global_position, Color(0.72, 0.92, 1.0), 0.9, 5.0, 1.1)
				gioco.fx.petali(chi.petto(), Color(0.96, 0.94, 0.88), 34, 1.1, 1.9, 1.3)
				Suoni.qui("cura", chi.global_position, 0.0, 0.9)
		_: return false
	return true


# ------------------------------------------------------------------ la lucciola
func _accendi_lucciola(da: int) -> void:
	if _lucciola != null and is_instance_valid(_lucciola):
		_lucciola.spegni()
	var qui := _punto(da)
	var meglio := -1
	var d := 130.0
	for i in nodi.size():
		if i == da or int(nodi[i][0]) != int(nodi[da][0]) or not pronto(i):
			continue
		var q := Vector2(float(nodi[i][2]) - qui.x, float(nodi[i][3]) - qui.z).length() * (0.7 if rigoglioso(i) else 1.0)
		if q < d:
			d = q
			meglio = i
	if meglio < 0:
		return
	_lucciola = Lucciola.new()
	_lucciola.gioco = gioco
	_lucciola.verso = _punto(meglio)
	var tinta: Color = LUCI[int(nodi[meglio][0])][int(nodi[meglio][1])]          # satura: i colori chiari, sommati, vengono bianchi
	_lucciola.colore = Color.from_hsv(tinta.h, clampf(tinta.s * 1.25, 0.62, 0.92), 1.0)
	add_child(_lucciola)
	_lucciola.global_position = qui + Vector3(0, 0.6, 0)


## Dalle prove: `mestieri apri [mestiere]` · `mestieri raccogli` · `mestieri manda {json}` · `mestieri ricetta id [scelta]`
func copione(p: PackedStringArray) -> void:
	match p[1] if p.size() > 1 else "":
		"apri": finestra.di(p[2] if p.size() > 2 else "")
		"raccogli": prendi()
		"segui":          # dietro alla lucciola, con la visuale girata da quella parte
			if _lucciola != null and is_instance_valid(_lucciola):
				var v: Vector3 = _lucciola.verso
				gioco.intento = {"tipo": "muovi", "x": v.x, "z": v.z}
				var y: float = atan2(gioco.me.x - v.x, gioco.me.z - v.z)
				create_tween().set_trans(Tween.TRANS_SINE).tween_property(gioco, "yaw", gioco.yaw + angle_difference(gioco.yaw, y), 0.9)
		"ricetta": finestra.scegli(p[2], p[3] if p.size() > 3 else "")
		"manda":
			var m = JSON.parse_string(" ".join(p.slice(2)))
			if m is Dictionary:
				m["t"] = "mest"
				Rete.manda(m)


## Una lucciola che dal nodo appena raccolto va al prossimo. Prima un giro attorno a chi ha raccolto, così la si vede; poi va, senza scappare: se si resta indietro aspetta, girando su sé stessa. Quando si
## arriva si posa e si spegne.
class Lucciola:
	extends Node3D
	var gioco
	var verso := Vector3.ZERO
	var colore := Color(1.0, 0.9, 0.5)
	var _eta := 0.0
	var _via := 0.0
	var _coda: Array[Vector3] = []
	var _quando: Array[float] = []          # di ogni punto della coda: conta il tempo, non i fotogrammi
	var _nastro: MeshInstance3D
	var _im := ImmediateMesh.new()
	var _luce: OmniLight3D
	var _palla: MeshInstance3D
	var _alone: MeshInstance3D
	var _parte := INF                       # da che parte comincia il giro: dove stava il nodo
	const GIRO := 1.15
	const CODA := 0.30

	func _ready() -> void:
		_palla = MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.036
		s.height = 0.072
		s.radial_segments = 10
		s.rings = 5
		_palla.mesh = s
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = colore.lerp(Color.WHITE, 0.55)
		m.emission_enabled = true
		m.emission = colore
		m.emission_energy_multiplier = 3.0
		_palla.material_override = m
		_palla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_palla)
		# l'alone: un disco morbido che guarda sempre la visuale
		_alone = MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.62, 0.62)
		_alone.mesh = q
		var ma := StandardMaterial3D.new()
		ma.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ma.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ma.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		ma.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		ma.billboard_keep_scale = true
		var g := GradientTexture2D.new()
		g.gradient = Gradient.new()
		g.gradient.offsets = PackedFloat32Array([0.0, 0.22, 1.0])
		g.gradient.colors = PackedColorArray([Color(1, 1, 1, 0.85), Color(1, 1, 1, 0.30), Color(1, 1, 1, 0.0)])
		g.fill = GradientTexture2D.FILL_RADIAL
		g.fill_from = Vector2(0.5, 0.5)
		g.fill_to = Vector2(1.0, 0.5)
		ma.albedo_texture = g
		ma.albedo_color = Color(colore, 0.75)
		_alone.material_override = ma
		_alone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_alone)
		_luce = OmniLight3D.new()
		_luce.light_color = colore.lerp(Color(1.0, 0.93, 0.82), 0.4)
		_luce.light_energy = 1.3
		_luce.omni_range = 4.0
		add_child(_luce)
		_nastro = MeshInstance3D.new()
		_nastro.mesh = _im
		_nastro.top_level = true
		_nastro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var n := StandardMaterial3D.new()
		n.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		n.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		n.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		n.vertex_color_use_as_albedo = true
		n.cull_mode = BaseMaterial3D.CULL_DISABLED
		_nastro.material_override = n
		add_child(_nastro)
		_nastro.global_transform = Transform3D.IDENTITY

	func spegni() -> void:
		if _via <= 0.0:
			_via = 0.01

	func _process(dt: float) -> void:
		_eta += dt
		var io: Vector3 = gioco.me.global_position if gioco.me != null else global_position
		var p := global_position
		var manca := Vector2(verso.x - p.x, verso.z - p.z)
		var avanti := Vector2(p.x - io.x, p.z - io.z).length()
		var svelta := 10.5 * clampf(1.0 - (avanti - 6.5) / 5.0, 0.0, 1.0)          # non più di una dozzina di metri davanti a chi la segue
		if _eta < GIRO:          # il primo giro: a due metri da chi ha raccolto, all'altezza degli occhi
			if _parte == INF:
				_parte = atan2(p.x - io.x, p.z - io.z)
			var a := _parte + _eta / GIRO * TAU
			var qui := io + Vector3(sin(a) * 1.7, 1.75, cos(a) * 1.7)
			global_position = p.lerp(qui, 1.0 - exp(-dt * 9.0))
			_scia()
			return
		if manca.length() < 0.5:
			svelta = 0.0
			if Vector2(io.x - verso.x, io.z - verso.z).length() < 6.0:
				spegni()
		var passo := manca.normalized() * minf(svelta * dt, manca.length())
		var giro := Vector2(cos(_eta * 5.1), sin(_eta * 4.3)) * (0.55 if svelta < 2.0 else 0.22) * dt * 3.0
		p.x += passo.x + giro.x
		p.z += passo.y + giro.y
		p.y = lerpf(p.y, Dati.altezza(p.x, p.z) + 1.25 + 0.30 * sin(_eta * 2.7), 1.0 - exp(-dt * 5.0))
		global_position = p
		if _via > 0.0 or _eta > 75.0:
			_via += dt
		_scia()

	## La luce che batte, e una coda sottile che dura tre decimi di secondo.
	func _scia() -> void:
		var p := global_position
		var viva := clampf(1.0 - _via / 0.8, 0.0, 1.0)
		var batte := (0.72 + 0.28 * sin(_eta * 9.0)) * viva
		_luce.light_energy = 1.3 * batte
		_palla.scale = Vector3.ONE * (0.75 + 0.35 * batte) * maxf(viva, 0.01)
		_alone.scale = Vector3.ONE * (0.70 + 0.45 * batte) * maxf(viva, 0.01)
		_coda.push_front(p)
		_quando.push_front(_eta)
		while _quando.size() > 2 and _eta - _quando[-1] > CODA:
			_quando.pop_back()
			_coda.pop_back()
		_im.clear_surfaces()
		if _coda.size() > 3:
			var cam := get_viewport().get_camera_3d()
			_im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
			for k in _coda.size():
				var f := clampf(1.0 - (_eta - _quando[k]) / CODA, 0.0, 1.0)
				var d := (_coda[mini(k + 1, _coda.size() - 1)] - _coda[maxi(k - 1, 0)])
				var lato := d.cross(cam.global_position - _coda[k]).normalized() * 0.020 * f if cam != null and d.length_squared() > 1e-6 else Vector3.ZERO
				_im.surface_set_color(Color(colore, 0.42 * f * f * viva))
				_im.surface_add_vertex(_coda[k] + lato)
				_im.surface_set_color(Color(colore, 0.42 * f * f * viva))
				_im.surface_add_vertex(_coda[k] - lato)
			_im.surface_end()
		if viva <= 0.0:
			queue_free()
