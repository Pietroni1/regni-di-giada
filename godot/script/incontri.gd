class_name Incontri
extends Node3D
## Gli incontri (shared/incontri.js, server/incontri.js, note/incontri.md): le missioni in cui succede qualcosa. Le regole le tiene il server; qui ci sono le cose che si vedono, solo per chi ha la missione
## aperta (o è nel gruppo di chi l'ha cominciata). Ogni incontro è una `Cosa`: nasce quando ci si avvicina al posto, e se ne va quando si va via o la missione è fatta.
##   gioco.incontri.tocca()          il tasto {interagisci}: true se c'era qualcosa a portata
##   gioco.incontri.disegna(t, cam)  l'invito sopra le cose, e quello che dicono (targhette.gd)

const VISTA := 105.0
const PORTATA := 4.2

static var arrivati := {}            # prove: quanti messaggi di ogni tipo sono arrivati (voce `quando` del copione)
static var traccia := false          # prove: --traccia=1 scrive nel registro ogni messaggio, ogni voce e ogni passo del copione, con l'ora
var gioco
var _aperti := {}            # id → quanto della missione è fatto
var _cose := {}              # id → Cosa
var _altrove := {}           # quelli che adesso non sono al solito posto (`altrove` nei dati)
var _conto := 0.0


static func dati() -> Dictionary:
	return Dati.gioco.INCONTRI


func aggancia() -> void:
	Rete.su("mis", _su_missioni)
	Rete.su("incontro", _su_incontro)


func _su_missioni(m: Dictionary) -> void:
	_aperti.clear()
	for id: String in dati():
		for v: Dictionary in m.get("a", []):
			if String(v.id) == String(dati()[id].mis) and int(v.get("ok", 0)) == 0:
				_aperti[id] = int(v.ob[0].p)
				if v.has("alt") != _altrove.has(id):          # si è spostato: la scena si rifà di là
					if v.has("alt"):
						_altrove[id] = true
					else:
						_altrove.erase(id)
					if _cose.has(id) and not (_cose[id] as Cosa).vivo:
						(_cose[id] as Cosa).queue_free()
						_cose.erase(id)


## I dati di un incontro per chi gioca qui. Nel mondo aperto (`posto`, o `posti` uno per regno) ci si aggiunge `qui`: [x, z, verso], da cui si contano gli altri punti (shared/incontri.js, `datiDi`).
func _dati(id: String) -> Dictionary:
	var D: Dictionary = dati()[id]
	if D.has("posto") or D.has("posti"):
		return D.merged({"qui": D.posto if D.has("posto") else (D.posti as Dictionary).get(gioco.regno, (D.posti as Dictionary).values()[0])})
	return D.merged(D.altrove, true) if _altrove.has(id) else D


func _su_incontro(m: Dictionary) -> void:
	arrivati[String(m.k)] = int(arrivati.get(String(m.k), 0)) + 1
	if traccia:
		print("  %.1f  %s  io a (%.1f, %.1f)" % [Gesti.ora() / 1000.0, str(m).replace('"', '').left(170), gioco.me.x, gioco.me.z])
	var c := _cosa(String(m.id), true)
	if c == null:
		return
	c.di = int(m.get("di", 0))
	if String(m.k) == "fine":
		c.vivo = false
		# chi se ne va senza cadere (il Secondo che rinfodera, chi cammina all'indietro) si porta via anche la sua barra in alto: da sola resterebbe venti secondi
		if gioco.altolivello != null and String(gioco.altolivello.stato_boss.get("ty", "")) in [String(c.D.get("chi", "-")), String(c.D.get("preda", "-"))]:
			gioco.altolivello.stato_boss = {}
		if String(m.get("m", "")) != "":
			gioco.hud.momenti.passo(String(m.m))
			gioco.hud.riga_chat(String(m.m), Color(0.86, 0.78, 0.62))
	c.messaggio(m)


## La scena di un incontro; con `subito` nasce anche se il giro lento non l'ha ancora messa (un messaggio arriva prima).
func _cosa(id: String, subito := false) -> Cosa:
	if _cose.has(id):
		return _cose[id]
	if not subito or gioco.me == null:
		return null
	var c: Cosa = {"veglia": Veglia, "fila": Fila, "cammino": Cammino, "corsa": Corsa, "orme": Orme, "duello": Duello, "fiamma": Fiamma, "fili": Fili,
		"richiami": IncontriSelva.Richiami, "conta": IncontriSelva.Conta, "eco": IncontriSelva.Eco,
		"bersagli": IncontriConfine.Bersagli, "calore": IncontriConfine.Calore, "caccia": IncontriConfine.Caccia}[String(dati()[id].tipo)].new()
	c.inc = self
	c.gioco = gioco
	c.id = id
	c.D = _dati(id)
	c.name = id
	add_child(c)
	c.metti()
	_cose[id] = c
	gioco._su_specie({"l": _chi_viene(c.D)})
	return c


## Chi si incontrerà qui: le specie che il gioco non ha ancora visto si preparano adesso, mentre ci si avvicina. I due che stanno solo negli incontri il server non li nomina arrivando nella mappa, e la
## prima volta di una specie ferma il gioco per un istante: proprio mentre lui sbuca alle spalle (gioco.gd, `prepara_una`).
static func _chi_viene(d: Dictionary) -> Array:
	var chi := []
	for k: String in ["chi", "preda", "tira", "sveglia"]:
		if d.has(k):
			chi.append(String(d[k]))
	if d.has("guardie"):
		chi.append(String(d.guardie[0]))
	for q: Array in d.get("seguito", []):
		chi.append(String(q[0]))
	for o: Array in d.get("ondate", []):
		for q: Array in o:
			chi.append(String(q[0]))
	for o: Dictionary in d.get("soste", []) + d.get("giri", []):
		for q: Array in o.mob:
			chi.append(String(q[0]))
	return chi


func tocca() -> bool:
	for id: String in _cose:
		if _aperti.has(id) and (_cose[id] as Cosa).tocca():
			return true
	return false


## Per il copione delle prove: dove sta quello da scegliere (o uno degli altri) nell'incontro in corso.
func mira(bene: bool) -> Vector3:
	for id: String in _cose:
		var q := (_cose[id] as Cosa).mira(bene) if (_cose[id] as Cosa).vivo else Vector3.INF
		if q != Vector3.INF:
			return q
	return Vector3.INF


func disegna(t: Control, cam: Camera3D) -> void:
	for id: String in _cose:
		(_cose[id] as Cosa).disegna(t, cam)


func _process(dt: float) -> void:
	if gioco == null or gioco.me == null:
		return
	_conto -= dt
	if _conto > 0.0:
		return
	_conto = 0.4
	for id: String in dati():
		var D := _dati(id)
		var c := _cose.get(id) as Cosa
		var lontano := Cosa.posto(D, [D.x, D.z]).distance_to(gioco.me.position)
		if c == null and _aperti.has(id) and lontano < VISTA:
			_cosa(id, true)
		elif c != null and (c.finita(_aperti.has(id)) or (not c.vivo and lontano > VISTA + 25.0)):
			c.queue_free()
			_cose.erase(id)


# ==================================================================== una cosa che succede
class Cosa:
	extends Node3D
	var inc: Incontri
	var gioco
	var id := ""
	var D: Dictionary = {}
	var di := 0                  # chi l'ha cominciato
	var vivo := false            # è in corso
	var _t := 0.0
	var _dice := ""              # che cosa sta dicendo chi parla, e per quanto ancora
	var _dice_t := 0.0
	var _dice_da: Node3D = null
	var _dice_su := 2.4
	var _dice_forte := false     # l'ultima parola di qualcuno: scritta grande
	var _voci: Array = []        # chi parla dal mondo: [da dove, che cosa, quanto resta, quanto dura, grande quanto]
	var _via := -1.0             # sta sparendo
	var _giu := {}               # chi è già in ginocchio

	static func posto(d: Dictionary, q: Array) -> Vector3:
		if d.has("qui"):          # nel mondo aperto: x di lato, z in avanti, lungo il verso del posto
			var s := sin(float(d.qui[2]))
			var c := cos(float(d.qui[2]))
			return Dati.suolo(float(d.qui[0]) + float(q[0]) * c + float(q[1]) * s, float(d.qui[1]) + float(q[1]) * c - float(q[0]) * s)
		var m: Dictionary = Dati.gioco.MAPPE[d.mappa]
		return Dati.suolo(float(m.cx) + float(q[0]), float(m.cz) + float(q[1]))

	func qui() -> Vector3:
		return posto(D, [D.x, D.z])

	func metti() -> void: pass
	func messaggio(_m: Dictionary) -> void: pass
	func passa(_dt: float) -> void: pass
	func mira(_bene: bool) -> Vector3: return Vector3.INF

	## Dove si tocca: un punto nel mondo, o INF se adesso non c'è niente da toccare.
	func dove_si_tocca() -> Vector3:
		return qui() if not vivo else Vector3.INF

	## Che cosa si fa qui col tasto ("" = niente), e che cosa c'è scritto da più lontano.
	func invito() -> String: return String(D.get("tocca", ""))
	func cartello() -> String: return String(D.nome)

	func manda(che: Dictionary) -> void:
		Rete.manda({"t": "incontro", "id": id}.merged(che))

	func a_portata() -> bool:
		var p := dove_si_tocca()
		return p != Vector3.INF and Vector2(p.x - gioco.me.x, p.z - gioco.me.z).length() < float(D.get("portata", Incontri.PORTATA)) - (0.4 if D.has("portata") else 0.0)

	func tocca() -> bool:
		if invito() == "" or not a_portata():
			return false
		manda({"a": "tocca"})
		return true

	## Chi abbassa le armi per `ms` millesimi (la strada del re accesa, la fiamma arrivata all'albero).
	func _in_ginocchio(chi: Array, ms: float) -> void:
		for i in chi:
			var e: Entita = gioco._ent(i)
			if e != null and e.corpo != null and not _giu.has(int(i)):
				_giu[int(i)] = true
				e.corpo.cede(ms)
				e.in_ginocchio = true          # niente stelline sopra la testa: non è stordito, si è inchinato
				if e._aff != null:
					e._aff.togli("stordito")
				e.get_tree().create_timer(ms / 1000.0).timeout.connect(e.set.bind("in_ginocchio", false))          # (legato a lui: se intanto sparisce, il richiamo sparisce con lui)

	## Una riga al centro, e la stessa in chat: chi sta guardando altro la ritrova.
	func dico(cosa: String) -> void:
		gioco.hud.momenti.passo(cosa)
		gioco.hud.riga_chat(cosa, Color(0.86, 0.78, 0.62))

	func conta(cosa: String) -> void:
		gioco.hud.momenti.passo(cosa)

	func parla(cosa: String, chi: Node3D, sec := 4.2, su := 2.5, forte := false) -> void:
		_dice = cosa
		_dice_t = sec
		_dice_da = chi
		_dice_su = su
		_dice_forte = forte
		gioco.hud.riga_chat("«%s»" % cosa, Color(0.90, 0.82, 0.66))

	## Una voce che viene da un punto del mondo: si sente da lì, e si legge lì sopra. Se è fuori campo si legge sul bordo, dalla parte da cui viene: chi gioca senza audio deve poterla seguire.
	func voce(dove: Vector3, cosa: String, suono := "", dB := 0.0, tono := 1.0, sec := 2.4, misura := 25) -> void:
		_voci = _voci.filter(func(v: Array) -> bool: return Vector2(v[0].x - dove.x, v[0].z - dove.z).length() > 1.5)          # chi ricomincia a parlare si copre da sé
		_voci.append([dove, cosa, sec, sec, misura])
		if Incontri.traccia:
			print("  %.1f  «%s» da (%.1f, %.1f), %s" % [Gesti.ora() / 1000.0, cosa, dove.x, dove.z, "inquadrata" if gioco.cam.is_position_in_frustum(dove) else "fuori campo"])
		if suono != "":
			Suoni.qui(suono, dove, dB, tono, 3)

	func _disegna_voci(t: Control, cam: Camera3D) -> void:
		var schermo := t.size
		var mezzo := schermo * 0.5
		var occhi := cam.global_transform.affine_inverse()
		for v in _voci:
			var dura := float(v[3]) - float(v[2])
			var c := Color(1.0, 0.95, 0.82, clampf(minf(dura * 9.0, float(v[2]) * 3.5), 0.0, 1.0))
			var misura := int(v[4])
			var righe := _spezza(String(v[1]), 34)
			var q := occhi * (v[0] as Vector3)                       # davanti è -z
			var p := cam.unproject_position(v[0]) if q.z < -0.2 else Vector2.INF
			if p == Vector2.INF or p.x < 60.0 or p.x > schermo.x - 60.0 or p.y < 70.0 or p.y > schermo.y * 0.80:
				var verso: Vector3 = (v[0] as Vector3) - gioco.me.global_position          # contando da chi gioca: una canna fra lui e la visuale gli sta alle spalle
				var a := atan2(verso.dot(cam.global_basis.x), verso.dot(cam.global_basis.x.cross(Vector3.UP)) * -1.0)          # 0 davanti, ±PI dietro
				p = mezzo + Vector2(sin(a) * schermo.x * 0.36, minf(-cos(a) * schermo.y * 0.27, schermo.y * 0.19))
				if p.x > schermo.x * 0.62:                           # a destra, in alto, c'è l'elenco delle missioni
					p.y = maxf(p.y, schermo.y * 0.47)
				var fuori := Vector2(sin(a), -cos(a))
				var punta := p + fuori * 26.0 + Vector2(0, -7)
				var lato := Vector2(-fuori.y, fuori.x) * 6.0
				if absf(fuori.y) < 0.75:                             # accanto al testo, non sopra
					punta = p + Vector2(signf(fuori.x) * (Pezzi.larga(righe[0], misura, Stile.titoli()) * 0.5 + 16.0), -7.0)
					fuori = Vector2(signf(fuori.x), 0)
					lato = Vector2(0, 6)
				t.draw_colored_polygon(PackedVector2Array([punta + fuori * 9.0, punta + lato, punta - lato]), c)
			for i in range(righe.size()):
				Pezzi.scrivi(t, p + Vector2(0, -(misura + 4.0) * (righe.size() - 1 - i)), righe[i], misura, c, 0, Stile.titoli(), 8)          # su una nebbia chiara deve reggere

	## La scena si toglie: a missione fatta resta ancora un momento, per vedere come finisce.
	func finita(aperta: bool) -> bool:
		if aperta or vivo:
			_via = -1.0
			return false
		if _via < 0.0:
			_via = 0.0
		return _via > 14.0

	func _process(dt: float) -> void:
		_t += dt
		if _via >= 0.0:
			_via += dt
		_dice_t = maxf(0.0, _dice_t - dt)
		for i in range(_voci.size() - 1, -1, -1):
			_voci[i][2] = float(_voci[i][2]) - dt
			if float(_voci[i][2]) <= 0.0:
				_voci.remove_at(i)
		if gioco.me != null:
			passa(dt)

	func disegna(t: Control, cam: Camera3D) -> void:
		if not _voci.is_empty():
			_disegna_voci(t, cam)
		if _dice_t > 0.0 and is_instance_valid(_dice_da):
			var su := _dice_da.global_position + Vector3(0, _dice_su, 0)
			if not cam.is_position_behind(su):
				var p := cam.unproject_position(su)
				var righe := _spezza(_dice, 46)
				for i in range(righe.size()):
					var c := Color(1.0, 0.94, 0.80, minf(1.0, _dice_t * 2.0))
					if _dice_forte:
						Pezzi.scrivi(t, p - Vector2(0, 6), righe[i], 34, c, 0, Stile.titoli())
					else:
						Pezzi.scrivi(t, p + Vector2(0, -22.0 * (righe.size() - 1 - i)), righe[i], 19, c, 0)
		if invito() == "" or not inc._aperti.has(id):
			return
		var q := dove_si_tocca()
		if q == Vector3.INF or Vector2(q.x - gioco.me.x, q.z - gioco.me.z).length() > 16.0:
			return
		q.y += 1.9
		if cam.is_position_behind(q):
			return
		var v := cam.unproject_position(q)
		var vicino := a_portata()
		var cosa := invito() if vicino else cartello()
		if cosa == "":
			return
		Pezzi.scrivi(t, v, cosa, 18, Color(Raccolta.COLORE if vicino else Color(0.72, 0.70, 0.66), 1.0 if vicino else 0.7), 0, Stile.titoli())
		if vicino:
			Pezzi.targa_tasto(t, v + Vector2(Pezzi.larga(cosa, 18, Stile.titoli()) * 0.5 + 9.0, -17.0), Tasti.nome("interagisci"), 14, true)

	static func _spezza(cosa: String, largo: int) -> PackedStringArray:
		var r := PackedStringArray()
		var riga := ""
		for p in cosa.split(" "):
			if riga.length() + p.length() > largo:
				r.append(riga)
				riga = ""
			riga += ("" if riga == "" else " ") + p
		r.append(riga)
		return r

	## Una figura che non è un'entità del server: una statua, il soldato, il Secondo che aspetta.
	func figura(ty: String, dove: Vector3, giro: float) -> Entita:
		var e := Entita.da_info({"id": -90000 - get_child_count(), "k": "m", "ty": ty, "x": dove.x, "z": dove.z, "r": giro, "hp": 1, "mhp": 1, "lvl": 1})
		add_child(e)
		return e

	static func ferma(e: Entita) -> void:
		e.set_process(false)
		if e.corpo != null:
			e.corpo.process_mode = Node.PROCESS_MODE_DISABLED


# ==================================================================== il fuoco nel cranio
class Veglia:
	extends Cosa
	var _f: Fuoco
	var _v := 0.0                # quanto è alto adesso (0-1), e dove sta andando
	var _verso := 0.0
	var _soffiano: Array = []

	func metti() -> void:
		_f = Fuoco.crea(1.0, "fuoco", true, 17.0, 5.0)
		add_child(_f)
		_f.position = qui() + Vector3(0, 0.45, 0)
		_brace()

	func _brace() -> void:
		_verso = 0.13

	func messaggio(m: Dictionary) -> void:
		match String(m.k):
			"acceso":
				vivo = true
				_verso = 1.0
				_vampa(1.0)
				dico("Metà verrà per te. L'altra metà per il fuoco.")
			"fuoco":
				vivo = true
				var prima := _verso
				_verso = 0.16 + 0.84 * float(m.v) / 100.0
				_soffiano = m.get("su", [])
				if m.has("passata"):
					_vampa(0.7)
					conta("%d di %d" % [int(m.o), (D.ondate as Array).size()])
				elif _verso < prima - 0.01:
					for i in _soffiano:
						var e: Entita = gioco._ent(i)
						if e != null:          # il fiato: si vede partire dalla bocca di chi soffia, e il fuoco si piega
							var v := (_f.global_position - e.global_position).normalized()
							gioco.fx.fumo(e.petto() + v * 0.8 + Vector3(0, 0.3, 0), Color(0.62, 0.60, 0.66), 4, 0.35, 0.6, 0.9, 0.1)
							gioco.fx.scintille(_f.global_position + Vector3(0, 0.6, 0), Color(1.0, 0.55, 0.2), 6, 4.0, 0.5, -2.0, 0.09)
					if prima > 0.40 and _verso <= 0.40:
						gioco.hud.avvisa("Il fuoco sta morendo", true)
			"fine":
				if int(m.ok) == 1:
					_verso = 1.25
					_vampa(1.4)
				else:
					gioco.fx.fumo(_f.global_position, Color(0.20, 0.19, 0.20), 16, 1.0, 1.8, 1.6, 0.8)
					_brace()

	func _vampa(quanto: float) -> void:
		var p := _f.global_position + Vector3(0, 0.8, 0)
		gioco.fx.lampo(p, Color(1.0, 0.72, 0.40), 6.0 * quanto, 13.0, 0.8)
		gioco.fx.scintille(p, Color(1.0, 0.62, 0.22), int(26 * quanto), 7.0, 1.0, -5.0, 0.14)
		Suoni.qui("fuoco", p, 1.0, 0.8, 3)

	func passa(dt: float) -> void:
		_v = lerpf(_v, _verso, 1.0 - exp(-dt * 2.6))
		_f.scale = Vector3.ONE * maxf(0.10, _v * 1.4)          # a piena vita le lingue escono dal cranio
		_f.energia = 5.2 * _v


# ==================================================================== sette soldati, e uno si volta
class Fila:
	extends Cosa
	var _statue: Array[Entita] = []
	var _teste: Array = []       # [scheletro, osso, com'è girato di suo]
	var _vero := -1
	var _giro := 0.0             # di quanto ha la testa girata adesso quello vero
	var _passo := 0.0            # … e di quanto è uscito dalla fila, verso chi guarda: la testa da sola, a chi gli sta davanti, non si notava
	var _guardato := false       # lo si è già visto una volta, fermo: solo dopo comincia a muoversi
	var _mosso := false          # si è mosso mentre non lo si guardava: lo si sente appena ci si rivolta
	var _su := {}                # quelli svegli: al loro posto c'è il mostro vero
	var _detto := 0.0
	var _fine := -1.0

	func _uno(i: int) -> Vector3:
		var l := (i - (int(D.quanti) - 1) / 2.0) * float(D.passo)
		return posto(D, [float(D.x) + cos(float(D.giro)) * l, float(D.z) - sin(float(D.giro)) * l])

	func metti() -> void:
		pass                     # nascono una per fotogramma, in `passa`: tutte insieme si sentivano

	func _ferma_tutti() -> void:
		for e in _statue:
			ferma(e)
			var sk := e.corpo.scheletro if e.corpo != null else null
			var o := sk.find_bone("head") if sk != null else -1
			_teste.append([sk, o, sk.get_bone_pose_rotation(o) if o >= 0 else Quaternion.IDENTITY])

	func messaggio(m: Dictionary) -> void:
		match String(m.k):
			"fila":
				vivo = true
				_vero = int(m.vero)
				_giro = 0.0
				_passo = 0.0
				_guardato = false
				for i in range(_teste.size()):
					_gira(i, 0.0)
					_metti_a(i, _uno(i))
				if m.has("nuova"):
					for i in _su:
						_statue[i].visible = true
						gioco.fx.polvere(_uno(i), 1.2, 16)
						gioco.fx.schianto_polvere(_uno(i), 1.2, true)
					dico("Adesso si sono scambiati di posto.")
				_su.clear()
			"sbagliato":
				if _teste.is_empty():
					return
				for i in m.su:
					_su[int(i)] = true
					_statue[int(i)].visible = false
					gioco.fx.schegge(_uno(int(i)) + Vector3(0, 1, 0), 10, 5.0)
				Suoni.qui("lotta/scossa_2", _uno(int(m.i)), -2.0, 0.8)
				dico("Questo era di sabbia.")
			"trovato":
				_fine = 0.0
				var e := _statue[int(m.i)]
				e.corpo.process_mode = Node.PROCESS_MODE_INHERIT
				e.bx = e.x
				e.bz = e.z
				e.set_process(true)
				e.br = atan2(gioco.me.x - e.x, gioco.me.z - e.z)
				gioco.fx.polvere(e.petto(), 0.7, 14)
				parla("Non dire che mi hai visto.", e, 2.3)
			"fine":
				if int(m.ok) == 0:
					_su.clear()
					for e in _statue:
						e.visible = true

	func _metti_a(i: int, p: Vector3) -> void:
		var e := _statue[i]
		e.x = p.x
		e.z = p.z
		e.position = Vector3(p.x, Dati.altezza(p.x, p.z), p.z)

	func _gira(i: int, a: float) -> void:
		var q: Array = _teste[i]
		if q[0] != null and int(q[1]) >= 0:
			(q[0] as Skeleton3D).set_bone_pose_rotation(int(q[1]), (q[2] as Quaternion) * Quaternion(Vector3.UP, a))

	func passa(dt: float) -> void:
		if _statue.size() < int(D.quanti):
			_statue.append(figura(String(D.sveglia), _uno(_statue.size()), float(D.giro) + PI))
			_t = 0.0
			return
		if _teste.is_empty():
			if _t > 0.6:
				_ferma_tutti()
			return
		if _fine >= 0.0:
			var prima := _fine
			_fine += dt
			var e := _statue[_vero]
			if prima < 2.5 and _fine >= 2.5:
				parla("Hanno chiamato tutti. Quando è toccato a me, non sapevo più che cosa rispondere.", e, 3.4)
			if prima < 6.4 and _fine >= 6.4:
				gioco.fx.polvere(e.global_position, 1.6, 26)
				gioco.fx.fumo(e.petto(), Color(0.74, 0.56, 0.38), 12, 0.8, 1.2, 1.2, 0.1)
				e.visible = false
			return
		if _vero < 0:
			if inc._aperti.has(id) and Vector2(gioco.me.x - qui().x, gioco.me.z - qui().z).length() < 32.0 and fmod(_t, 1.5) < dt:
				manda({"a": "vedo"})
			return
		# si muove solo se non lo si guarda: fuori dallo schermo, o alle spalle
		var e := _statue[_vero]
		if _su.size() > 0 or not e.visible:
			return
		var testa := e.global_position + Vector3(0, 1.75, 0)
		var visto: bool = gioco.cam.is_position_in_frustum(testa) and gioco.cam.global_position.distance_to(testa) < 40.0
		if visto:
			_guardato = true
			if _mosso:               # appena ci si rivolta: la sabbia che gli scende ancora dal collo
				_mosso = false
				gioco.fx.petali(testa - Vector3(0, 0.22, 0), Color(0.66, 0.48, 0.30), 9, 0.10, 0.9, -1.3, Vector2(0.035, 0.05))
				Suoni.qui("lotta/su_pietra_1", testa, -13.0, 0.55, 2)
			return
		if not _guardato:
			return
		var voglio := clampf(angle_difference(e.r, atan2(gioco.me.x - e.x, gioco.me.z - e.z)), -1.45, 1.45)
		if absf(voglio) < 0.35:
			voglio = 0.35 if voglio >= 0.0 else -0.35      # chi gli sta proprio davanti: la testa pende un poco di lato
		if absf(voglio - _giro) > 0.18:
			_giro = move_toward(_giro, voglio, dt * 3.0)
			_mosso = true
			_gira(_vero, _giro)
		if _passo < float(D.esce):       # un passo ogni due secondi: più a lungo gli si danno le spalle più è vicino; mai addosso
			_passo = minf(float(D.esce), _passo + dt * 0.55)
			_mosso = true
			var casa := _uno(_vero)
			var v := Vector3(gioco.me.x - casa.x, 0, gioco.me.z - casa.z)
			_metti_a(_vero, casa + v.normalized() * minf(_passo, maxf(0.0, v.length() - 1.8)))

	func _quale() -> int:
		var meglio := -1
		var md := Incontri.PORTATA
		for i in range(_statue.size()):
			var d := Vector2(_statue[i].x - gioco.me.x, _statue[i].z - gioco.me.z).length()
			if d < md and _statue[i].visible:
				md = d
				meglio = i
		return meglio

	func dove_si_tocca() -> Vector3:
		if _fine >= 0.0 or _su.size() > 0:
			return Vector3.INF
		var i := _quale()
		return _statue[i].global_position + Vector3(0, 0.4, 0) if i >= 0 else qui()

	func tocca() -> bool:
		var i := _quale()
		if i < 0 or dove_si_tocca() == Vector3.INF:
			return false
		manda({"a": "tocca", "i": i})
		return true


# ==================================================================== il soldato che torna al suo posto
class Cammino:
	extends Cosa
	var _chi: Entita
	var _s := 0.0
	var _v := 0.0
	var _fine := -1.0

	func metti() -> void:
		var q := _punto(0.0)
		_chi = figura("guerriero_arenaria", q[0], q[1])

	func _punto(s: float) -> Array:
		var S: Array = D.strada
		for i in range(1, S.size()):
			var a := Vector2(S[i - 1][0], S[i - 1][1])
			var b := Vector2(S[i][0], S[i][1])
			var l := a.distance_to(b)
			if s <= l or i == S.size() - 1:
				var p := a.lerp(b, clampf(s / l, 0.0, 1.0))
				return [posto(D, [p.x, p.y]), atan2(b.x - a.x, b.y - a.y)]
			s -= l
		return [qui(), 0.0]

	func messaggio(m: Dictionary) -> void:
		match String(m.k):
			"parte", "passo":
				if not vivo:
					vivo = true
				_s = lerpf(_s, float(m.s), 0.5) if absf(_s - float(m.s)) < 4.0 else float(m.s)
				_v = float(m.v)
			"dice":
				parla(String(m.m), _chi, 5.4)
			"arrivato":
				_s = float(m.s)
				_v = 0.0
				_fine = 0.0
			"fine":
				if int(m.ok) == 0:
					_s = 0.0
					_v = 0.0

	func passa(dt: float) -> void:
		if not is_instance_valid(_chi) or not _chi.visible:
			return
		_s += _v * dt
		var q := _punto(_s)
		_chi.bx = q[0].x
		_chi.bz = q[0].z
		if _v > 0.0:
			_chi.br = q[1]
		elif _fine < 0.0:
			var a := atan2(gioco.me.x - _chi.x, gioco.me.z - _chi.z)
			_chi.br = a if Vector2(gioco.me.x - _chi.x, gioco.me.z - _chi.z).length() < 9.0 else _chi.br
		if _fine >= 0.0:
			var prima := _fine
			_fine += dt
			_chi.br = PI * 0.5                    # verso est
			if prima < 1.4 and _fine >= 1.4:
				parla(String(D.fine), _chi, 3.2, 2.5, true)
				Suoni.qui("esattore_rintocco", _chi.global_position, -14.0, 1.5)
			if prima < 4.6 and _fine >= 4.6:      # torna sabbia: finalmente al suo posto
				gioco.fx.polvere(_chi.global_position, 1.8, 34)
				gioco.fx.schegge(_chi.petto(), 16, 3.5)
				gioco.fx.fumo(_chi.petto(), Color(0.78, 0.60, 0.40), 18, 0.9, 1.6, 1.4, 0.15)
				Suoni.qui("lotta/scossa_1", _chi.global_position, -8.0, 0.7)
				_chi.visible = false

	func dove_si_tocca() -> Vector3:
		return _chi.global_position if not vivo and is_instance_valid(_chi) and _chi.visible else Vector3.INF


# ==================================================================== i cinque bracieri
class Corsa:
	extends Cosa
	var _fuochi: Array[Fuoco] = []
	var _fino: Array[float] = []
	var _accesa := -1.0

	func metti() -> void:
		for q: Array in D.punti:
			var p := posto(D, q)
			Vestigia._pezzo("braciere", "braciere", self, p - Vector3(0, 0.05, 0), 0.4, Vector3.ONE * 1.15)
			var f := Fuoco.crea(0.95, "fuoco", true, 15.0, 5.0)
			f.position = p + Vector3(0, 1.62, 0)
			f._alfa *= 0.4
			f.visible = false
			add_child(f)
			_fuochi.append(f)
			_fino.append(0.0)

	func messaggio(m: Dictionary) -> void:
		match String(m.k):
			"accende":
				vivo = true
				var i := int(m.i)
				_fino[i] = _t + float(m.ms) / 1000.0
				_fuochi[i].visible = true
				var p := _fuochi[i].global_position
				gioco.fx.lampo(p, Color(1.0, 0.70, 0.36), 7.0, 14.0, 0.7)
				gioco.fx.scintille(p, Color(1.0, 0.66, 0.26), 30, 8.0, 1.0, -7.0, 0.15)
				Suoni.qui("fuoco", p, 3.0, 0.82 + 0.09 * int(m.n), 3)
				if int(m.n) < _fuochi.size():          # (l'ultimo lo dice la strada)
					conta("%d di %d" % [int(m.n), _fuochi.size()] if int(m.n) > 1 else "Il primo. Corri.")
			"spegne":
				var i := int(m.i)
				_fino[i] = 0.0
				_fuochi[i].visible = false
				gioco.fx.fumo(_fuochi[i].global_position, Color(0.16, 0.15, 0.17), 10, 0.6, 1.6, 1.2, 0.8)
				gioco.hud.avvisa("Se n'è spento uno", true)
			"strada":
				_accesa = 0.0
				Suoni.qui("campana", _fuochi[2].global_position, 0.0, 0.8, 3)
				gioco.hud.momenti.zona("La strada del re", "Le guardie si inginocchiano")
				_in_ginocchio(m.su, float(m.ms))
				# le due dell'ultimo braciere sono appena nate: di loro il client non sa ancora niente
				get_tree().create_timer(0.45).timeout.connect(_in_ginocchio.bind(m.su, float(m.ms) - 450.0))
			"fine":
				if int(m.ok) == 0:
					for i in range(_fuochi.size()):
						_fuochi[i].visible = false
						_fino[i] = 0.0

	func passa(dt: float) -> void:
		if _accesa >= 0.0:                        # la strada accesa: le fiamme salgono, una dopo l'altra
			_accesa += dt
			for i in range(_fuochi.size()):
				var k := smoothstep(0.18 * i, 0.18 * i + 0.5, _accesa)
				_fuochi[i].visible = true
				_fuochi[i].scale = Vector3.ONE * (1.0 + 1.1 * k)
				_fuochi[i].energia = 5.0 + 6.0 * k
			return
		for i in range(_fuochi.size()):
			if _fino[i] > 0.0:
				var k := clampf((_fino[i] - _t) / (float(D.dura) / 1000.0), 0.0, 1.0)
				var trema := 1.0 if k > 0.24 else 0.72 + 0.28 * absf(sin(_t * 11.0))          # gli ultimi secondi
				_fuochi[i].scale = Vector3.ONE * lerpf(0.34, 1.15, k) * trema
				_fuochi[i].energia = lerpf(1.4, 5.4, k) * trema

	func dove_si_tocca() -> Vector3:
		return Vector3.INF


# ==================================================================== le orme all'indietro
class Orme:
	extends Cosa
	const PASSO := 0.92
	var _k := 0                  # fino a quale punto si vedono
	var _tratti: Array = []

	func metti() -> void:
		_stampa(0)

	## Le orme fra un punto e il successivo: cenere pressata, col tallone più fondo della punta. Il tallone sta davanti: chi le ha fatte guardava indietro.
	func _stampa(k: int) -> void:
		var S: Array = D.strada
		while _tratti.size() <= k and _tratti.size() < S.size() - 1:
			var i := _tratti.size()
			var a := Vector2(S[i][0], S[i][1])
			var b := Vector2(S[i + 1][0], S[i + 1][1])
			var v := (b - a).normalized()
			var n := int(a.distance_to(b) / PASSO)
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = _orma()
			mm.instance_count = n
			for j in range(n):
				var p := a + v * PASSO * j + v.orthogonal() * (0.20 if j % 2 == 0 else -0.20)
				var t := posto(D, [p.x, p.y])
				mm.set_instance_transform(j, Transform3D(Basis(Vector3.UP, atan2(v.x, v.y) + (0.12 if j % 2 == 0 else -0.12)), t + Vector3(0, 0.06, 0)))
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end = 60.0
			add_child(mi)
			_tratti.append(mi)
			mi.transparency = 1.0
			create_tween().tween_property(mi, "transparency", 0.0, 1.6)

	## Un'impronta: l'orlo di cenere nera e, dentro, la brace che c'era sotto. Nera e basta, sulla cenere, non la vedeva nessuno. (Davanti è +z.)
	static var _forma: ArrayMesh
	static func _orma() -> ArrayMesh:
		if _forma != null:
			return _forma
		var nera := Edifici.mat(Color(0.022, 0.018, 0.024), 1.0)
		var viva := Edifici.mat(Color(0.92, 0.20, 0.04), 1.0, 0.0, 0.85)
		var fonda := Edifici.mat(Color(1.0, 0.34, 0.08), 1.0, 0.0, 1.6)          # il tallone, più fondo: e sta davanti, perché chi le ha fatte guardava indietro
		_forma = ArrayMesh.new()
		for q: Array in [[Vector2(0, -0.13), Vector2(0.150, 0.215), nera, 0.0], [Vector2(0, 0.20), Vector2(0.118, 0.125), nera, 0.0],
				[Vector2(0, -0.13), Vector2(0.098, 0.150), viva, 0.012], [Vector2(0, 0.20), Vector2(0.074, 0.080), fonda, 0.012]]:
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for i in range(12):
				var a0 := TAU * i / 12.0
				var a1 := TAU * (i + 1) / 12.0
				for v: Vector3 in [Vector3(q[0].x, q[3], q[0].y), Vector3(q[0].x + cos(a0) * q[1].x, q[3], q[0].y + sin(a0) * q[1].y), Vector3(q[0].x + cos(a1) * q[1].x, q[3], q[0].y + sin(a1) * q[1].y)]:
					st.set_normal(Vector3.UP)
					st.add_vertex(v)
			st.commit(_forma)
			var m := (q[2] as StandardMaterial3D).duplicate() as StandardMaterial3D
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			_forma.surface_set_material(_forma.get_surface_count() - 1, m)
		return _forma

	func messaggio(m: Dictionary) -> void:
		match String(m.k):
			"orma":
				vivo = true
				_k = int(m.n)
				_stampa(_k - 1)
				if String(m.get("m", "")) != "":
					dico(String(m.m))
					Suoni.qui("esattore_voce", gioco.me.position, -20.0, 0.7)
			"dietro":
				var p := Dati.suolo(float(m.x), float(m.z))
				dico("Alle tue spalle.")
				gioco.fx.fumo(p + Vector3(0, 0.9, 0), Color(0.10, 0.08, 0.13), 20, 0.9, 1.3, 1.3, 0.1)
				gioco.fx.polvere(p, 1.0, 16)
				Suoni.qui("ombra_passo", p, 0.0, 0.7, 3)
				Suoni.suona("tegata_battito", -4.0, 1.0)
			"fine":
				if int(m.ok) == 0 and _tratti.size() > 1:
					for i in range(1, _tratti.size()):
						(_tratti[i] as Node).queue_free()
					_tratti.resize(1)

	func dove_si_tocca() -> Vector3:
		return Vector3.INF


# ==================================================================== il Secondo
class Duello:
	extends Cosa
	var _chi: Entita

	func metti() -> void:
		_aspetta()

	func _aspetta() -> void:
		if _chi == null:
			var p := posto(D, D.dove)
			_chi = figura(String(D.chi), p, PI)          # guarda chi arriva: il trono ce l'ha alle spalle

	func messaggio(m: Dictionary) -> void:
		match String(m.k):
			"inchino":
				vivo = true
				if _chi != null:
					_chi.queue_free()
					_chi = null
				gioco.hud.momenti.zona("Il Secondo", "Si inchina. Aspetta che abbia finito")
				Suoni.qui("esattore_rintocco", posto(D, D.dove), -10.0, 1.7)
				get_tree().create_timer(0.35).timeout.connect(func() -> void:          # (l'entità arriva col messaggio dopo)
					var e: Entita = gioco._ent(m.d)
					if e != null and e.corpo != null:
						e.corpo.cede(float(m.ms) - 350.0))
			"offeso", "comincia":
				dico(String(m.m))
				var e: Entita = gioco._ent(m.d)
				if e != null:
					var rosso := String(m.k) == "offeso"
					gioco.fx.spirale(e.global_position, Color(1.0, 0.16, 0.12) if rosso else Color(0.86, 0.80, 0.62), 1.0, 2.6, 0.9, 2.0)
					Suoni.qui("lotta/su_metallo_1", e.petto(), -2.0, 0.8 if rosso else 1.2)
			"fine":
				if int(m.ok) == 0:
					_aspetta()
				else:
					dico("Si toglie l'elmo, per farsi vedere in faccia. Sotto non c'è niente.")

	## Gli si va davanti: l'invito sta sopra di lui, non dove finisce il campo.
	func dove_si_tocca() -> Vector3:
		return _chi.global_position if not vivo and is_instance_valid(_chi) else Vector3.INF

	func finita(aperta: bool) -> bool:
		if not aperta and not vivo and _chi != null:
			return true
		return super(aperta)


# ==================================================================== la fiamma dei pellegrini
class Fiamma:
	extends Cosa
	var _riva: Fuoco             # quella che resta a riva
	var _mia: Node3D             # quella che si porta
	var _fuoco: Fuoco
	var _v := 1.0
	var _verso := 1.0
	var _chi := 0
	var _posa_ora := Vector3.INF
	# arrivata: dalla ciotola all'altare, dall'altare attorno al tronco, e su fin dentro la chioma, dove si apre
	const POSA := 0.7
	const PARTE := 1.1
	const GIRO := 3.1
	const CIMA := 11.4
	var _posata: Fuoco           # quella che resta sull'altare
	var _sale: Fuoco             # quella che sale
	var _sale_t := -1.0
	var _sale_da := Vector3.ZERO
	var _brace := 0.0
	var _arde := -1.0            # da quanto arde nella chioma
	const ARDE := 11.0           # … e per quanto: finché le guardie stanno in ginocchio, e un po' di più

	func metti() -> void:
		var p := qui()
		Vestigia._pezzo("braciere", "braciere", self, p - Vector3(0, 0.05, 0), 0.9, Vector3.ONE * 0.95)
		_riva = Fuoco.crea(0.55, "fuoco", false, 11.0, 3.4)
		_riva.position = p + Vector3(0, 1.34, 0)
		_riva._alfa *= 0.4
		add_child(_riva)

	## La ciotola di terracotta con la fiamma dentro: sta di fianco a chi la porta, all'altezza della spalla, e gli va dietro con un attimo di ritardo.
	func _nasce() -> void:
		_mia = Node3D.new()
		add_child(_mia)
		var coppa := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.17
		c.bottom_radius = 0.07
		c.height = 0.13
		c.radial_segments = 14
		coppa.mesh = c
		coppa.material_override = Edifici.mat(Color(0.34, 0.17, 0.10), 0.85)
		_mia.add_child(coppa)
		_fuoco = Fuoco.crea(0.30, "fuoco", false, 12.0, 4.2)
		_fuoco.position.y = 0.05
		_fuoco._alfa *= 0.25
		_mia.add_child(_fuoco)
		_posa_ora = Vector3.INF

	func messaggio(m: Dictionary) -> void:
		match String(m.k):
			"fiamma":
				vivo = true
				_chi = int(m.chi)
				_verso = float(m.v) / 100.0
				if _mia == null:
					_nasce()
				if m.has("presa"):
					_v = 0.2
					dico("Ogni colpo la abbassa. Chi cade la rialza.")
					Suoni.qui("fuoco", _riva.global_position, 0.0, 1.2, 3)
				elif m.has("giu"):
					gioco.fx.scintille(_mia.global_position + Vector3(0, 0.3, 0), Color(1.0, 0.58, 0.22), 12, 5.0, 0.6, -5.0, 0.10)
					if _verso < 0.35 and _verso > 0.0:
						gioco.hud.avvisa("La fiamma sta per spegnersi", true)
				else:
					gioco.fx.bagliore(_mia.global_position + Vector3(0, 0.4, 0), Color(1.0, 0.74, 0.40), 1.2, 0.3)
			"albero":
				_sale_da = _mia.global_position if _mia != null else _altare() + Vector3(0, 0.6, -3.0)
				_togli()
				_sale = Fuoco.crea(0.34, "fuoco", false, 16.0, 4.6)
				_sale.position = _sale_da
				add_child(_sale)
				_sale_t = 0.0
				_in_ginocchio(m.su, float(m.ms))
				if gioco.bersaglio != null and is_instance_valid(gioco.bersaglio) and gioco.bersaglio.in_ginocchio:
					gioco.bersaglio = null                  # adesso non c'è più nessuno da combattere
				Suoni.qui("fuoco", _sale_da, 1.0, 1.25, 3)
			"fine":
				if int(m.ok) == 0 and _mia != null:
					gioco.fx.fumo(_mia.global_position, Color(0.30, 0.29, 0.31), 9, 0.3, 1.2, 0.8, 0.6)
				_togli()

	func _togli() -> void:
		if _mia != null:
			_mia.queue_free()
			_mia = null

	func _altare() -> Vector3:
		return posto(D, D.altare) + Vector3(0, preload("res://script/santuario_lago.gd").FUOCO, 0)          # nella conca che il braccio di pietra tiene sul palmo

	func _salita(dt: float) -> void:
		var prima := _sale_t
		_sale_t += dt
		var altare := _altare()
		if _sale_t < PARTE:
			var v := smoothstep(0.0, POSA, _sale_t)
			_sale.position = _sale_da.lerp(altare, v) + Vector3(0, sin(v * PI) * 0.9, 0)
			if prima < POSA and _sale_t >= POSA:          # posata: il bruciatore si accende, e resta acceso
				_posata = Fuoco.crea(0.40, "fuoco", false, 12.0, 3.4)
				_posata.position = altare
				add_child(_posata)
				gioco.fx.scintille(altare + Vector3(0, 0.2, 0), Color(1.0, 0.62, 0.26), 22, 4.0, 0.9, -3.0, 0.09)
				Suoni.qui("esattore_rintocco", altare, -9.0, 1.35)
			return
		var tronco := posto(D, D.tronco)
		var u := clampf((_sale_t - PARTE) / GIRO, 0.0, 1.0)
		var a := PI + TAU * 1.5 * pow(u, 1.25)            # parte dalla parte dell'altare, e fa un giro e mezzo
		var largo := lerpf(lerpf(Vector2(altare.x - tronco.x, altare.z - tronco.z).length(), 3.3, smoothstep(0.0, 0.24, u)), 1.4, smoothstep(0.55, 1.0, u))
		_sale.position = Vector3(tronco.x + sin(a) * largo, lerpf(altare.y, tronco.y + CIMA, u * u * (3.0 - 2.0 * u)), tronco.z + cos(a) * largo)
		_sale.scale = Vector3.ONE * lerpf(1.0, 2.3, u)
		_sale.energia = lerpf(4.6, 9.0, u)
		_brace -= dt
		if _brace <= 0.0:                                 # dietro lascia braci, che restano un momento a mezz'aria
			_brace = 0.06
			gioco.fx.petali(_sale.position, Color(1.0, 0.56, 0.20), 4, 0.35, 1.5, 0.15, Vector2(0.05, 0.07), true, Color(1.0, 0.30, 0.08))
		if u < 1.0:
			return
		_sale_t = -1.0
		_arde = 0.0
		var piazza := tronco + Vector3(0, 9.0, -6.0)      # davanti all'albero, dove sta chi l'ha portata
		gioco.fx.petali(piazza, Color(1.0, 0.58, 0.22), 190, 9.0, 9.0, -0.72, Vector2(0.15, 0.17), true, Color(1.0, 0.86, 0.52))        # la chioma lascia cadere i fiori, accesi
		gioco.fx.petali(piazza + Vector3(0, 0.8, 0), Color(1.0, 0.66, 0.78), 70, 9.0, 9.5, -0.76, Vector2(0.14, 0.17))
		Suoni.qui("campanelle", _sale.position, 3.0, 1.0, 3)
		gioco.hud.momenti.zona("La fiamma è arrivata", "Si può dire una cosa sola, ad alta voce")

	func passa(dt: float) -> void:
		if _sale_t >= 0.0:
			_salita(dt)
		elif _arde >= 0.0 and _sale != null:              # resta lassù ad ardere: le foglie sono accese da dentro, e poi pian piano si spengono
			_arde += dt
			var q := clampf(_arde / ARDE, 0.0, 1.0)
			_sale.energia = lerpf(9.0, 15.0, smoothstep(0.0, 0.08, q)) * (1.0 - smoothstep(0.45, 1.0, q))
			_sale.scale = Vector3.ONE * lerpf(2.3, 0.6, smoothstep(0.5, 1.0, q))
			if q >= 1.0:
				_sale.queue_free()
				_sale = null
		if _mia == null:
			return
		var e: Entita = gioco._ent(_chi)
		if e == null:
			return
		_v = lerpf(_v, _verso, 1.0 - exp(-dt * 4.0))
		var fianco := Vector3(cos(e.r), 0, -sin(e.r)) * -0.72
		var p := e.global_position + fianco + Vector3(0, 1.62 + 0.05 * sin(_t * 2.1), 0)
		_posa_ora = p if _posa_ora == Vector3.INF or _posa_ora.distance_to(p) > 9.0 else _posa_ora.lerp(p, 1.0 - exp(-dt * 11.0))
		_mia.global_position = _posa_ora
		_fuoco.scale = Vector3.ONE * lerpf(0.35, 1.35, _v)
		_fuoco.energia = lerpf(1.2, 5.0, _v)


# ==================================================================== un filo per dito
class Fili:
	extends Cosa
	# le punte delle cinque dita della mano scolpita (statue.glb, «mano»), e com'è messa nel lago (lago.gd, `_mani`)
	const PUNTE := [Vector3(4.42, 9.1, 2.16), Vector3(2.17, 6.6, 4.8), Vector3(0.62, 8.5, 5.76), Vector3(-0.7, 8.65, 5.77), Vector3(-2.04, 8.0, 5.0)]
	const LATI := 5
	const PEZZI := 18
	var _mano := Transform3D.IDENTITY
	var _tesi := {}              # id di chi tira → [dito, mesh, da quando, quanto dura]
	var _rosso: Material

	func metti() -> void:
		var acqua: float = Dati.suolo(qui().x, qui().z).y + 0.3
		_mano = Transform3D(Basis.from_euler(Vector3(0.12, 2.6, 0)), Vector3(qui().x, acqua - 1.2, qui().z))
		_rosso = Edifici.mat(Color(0.78, 0.030, 0.028), 0.75, 0.0, 0.55)          # di seta, e un po' acceso: contro l'acqua di notte si deve seguire con lo sguardo

	func punta(dito: int) -> Vector3:
		return _mano * (PUNTE[clampi(dito, 0, 4)] as Vector3)

	func messaggio(m: Dictionary) -> void:
		match String(m.k):
			"mano":
				vivo = true
				dico("Prima chi tira. Ce ne sono altri: lasciali per dopo.")
			"fili":
				vivo = true
				for q: Array in m.su:
					var mi := MeshInstance3D.new()
					mi.material_override = _rosso
					mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					mi.position = qui()             # i punti del filo si contano da qui: la scatola sta attorno alla mano, non al centro del mondo (lì non si vedeva mai)
					mi.custom_aabb = AABB(Vector3(-40, -20, -40), Vector3(80, 60, 80))
					add_child(mi)
					_tesi[int(q[0])] = [int(q[1]), mi, _t, float(m.ms) / 1000.0]
					Suoni.qui("lotta/arco_1", punta(int(q[1])), -3.0, 0.62)
				conta("%d di %d" % [int(m.g) + 1, (D.giri as Array).size()])
			"spezza":
				_rompi(int(m.d), true)
			"cede":
				for d in m.su:
					var p := punta(int(d))
					gioco.fx.schegge(p, 22, 7.0)
					gioco.fx.polvere(p, 1.2, 18)
					gioco.fx.scuoti(0.5)
					Suoni.qui("lotta/scossa_3", p, 0.0, 0.7, 3)
				for i in _tesi.keys():
					_rompi(i, false)
				gioco.hud.avvisa("Un dito ha ceduto" if int(m.persi) == 1 else "%d dita hanno ceduto" % int(m.persi), true)
			"fine":
				for i in _tesi.keys():
					_rompi(i, false)
				if int(m.ok) == 1:
					gioco.fx.lampo(_mano * Vector3(0, 6.6, 2.4), Color(1.0, 0.90, 0.70), 6.0, 20.0, 2.0)
					Suoni.qui("campanelle", _mano * Vector3(0, 6.6, 2.4), 0.0, 0.8, 3)
					gioco.hud.momenti.zona("La mano ha retto", "Sul palmo c'è una riga sola, un po' storta")

	func _rompi(di_chi: int, schiocco: bool) -> void:
		if not _tesi.has(di_chi):
			return
		var q: Array = _tesi[di_chi]
		_tesi.erase(di_chi)
		var p := punta(int(q[0]))
		if schiocco:                          # si spezza: i capi tornano di scatto verso la mano, in brandelli rossi
			gioco.fx.scintille(p, Color(1.0, 0.24, 0.16), 14, 6.0, 0.6, -6.0, 0.10)
			gioco.fx.petali(p.lerp(_piede(di_chi), 0.4), Color(0.80, 0.06, 0.05), 20, 1.4, 1.8, -0.8, Vector2(0.05, 0.22))
			Suoni.qui("lotta/arco_3", p, 1.0, 1.25)
		(q[1] as Node).queue_free()

	func _piede(di_chi: int) -> Vector3:
		var e: Entita = gioco._ent(di_chi)
		return e.petto() if e != null else qui()

	func passa(_dt: float) -> void:
		for i in _tesi.keys():
			var q: Array = _tesi[i]
			var e: Entita = gioco._ent(i)
			if e == null:
				continue
			var a := punta(int(q[0]))
			var b := e.petto() + Vector3(0, 0.15, 0)
			var k := clampf((_t - float(q[2])) / float(q[3]), 0.0, 1.0)          # più passa il tempo più è teso, e trema
			var v := (b - a).normalized()
			var lato := v.cross(Vector3.UP).normalized()
			var su := lato.cross(v)
			var punti := []
			for r in range(PEZZI + 1):
				var u := float(r) / PEZZI
				var p := a.lerp(b, u) - qui() - Vector3(0, sin(u * PI) * lerpf(1.3, 0.05, sqrt(k)), 0)
				punti.append(p + (lato * sin(_t * 46.0 + u * 20.0) + su * cos(_t * 39.0 + u * 17.0)) * sin(u * PI) * 0.05 * k * k)
			(q[1] as MeshInstance3D).mesh = Esattori._tubo(punti, lerpf(0.062, 0.040, k), LATI)
			# chi tira guarda la mano, piegato all'indietro
			e.br = atan2(a.x - e.x, a.z - e.z)

	func finita(aperta: bool) -> bool:
		return super(aperta)
