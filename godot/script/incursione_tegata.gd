class_name IncursioneTegata
extends Incursione
## L'ultimo scontro, sul Foglio (server/finale.js, note/finale.md). Come gli altri esegue i messaggi `inc`, ma il colosso è chi gioca (tegata.gd): qui ci sono le sue mosse da vedere (le mani di carta che
## calano e lasciano l'impronta, i sigilli, la pagina che si volta), quello che toglie fase per fase (il volto, il nome, la parola: si vede dai riquadri), la voce, e alla fine la domanda (finale.gd).

const PRENDE := [["LA MANO", "è l'unica cosa che gli manca"], ["IL VOLTO", "il tuo, adesso, ce l'ha lui"], ["IL NOME", "sopra la testa non hai più niente"], ["LA PAROLA", "ti resta la Via: a memoria"], ["L'ULTIMA RIGA", "non vuole più la mano: ti vuole intero"]]
const CONTA := ["Uno…", "Due…", "TRE"]
const ALTA_MANO := 4.3                   # quante volte la mano scolpita: larga come l'impronta che lascia

var finale: Finale = null
var _impronte: Array = []                # [id, Vector4 (x, z, verso, raggio col segno)]: quelle che restano sul foglio
var _riscuote := {}                      # l'incasso: {ids, da, ms}
var _timbri: Array = []                  # [x, z, da]: i sigilli freschi sul foglio
var _palmi: Array = []                   # le mani che calano: [nodo, da, ms, x, z]
var _sigilli: Array = []                 # i blocchi che cadono: [nodo, da, ms, x, z]
var _pagine: Array = []                  # [nodo, materiale, da, ms]
var _voce := {}                          # quello che dice con la voce di qualcuno: {t, da, ms}
var _tolto := 0                          # quante cose ha preso (0…3)
var _conti: Array = []                   # la conta: [[da, conta, guarda], …], e quando è cominciata
var _conti_da := 0.0
var _detti := -1                         # l'ultimo numero detto (per il suono)
var _numero := {}                        # … e per scriverlo: {t, da, n}
var _guarda := 0.0                       # 0…1: si è voltato
var _scuro := 0.0
var _velo: ColorRect
var _strappo := {}                       # il foglio spaccato: {da, w}
var _mani_sotto: MultiMeshInstance3D     # quelle che salgono dalla spaccatura
var _cuore := 0.0                        # fra quanto batte


static func nuova(g, origine: Vector2) -> IncursioneTegata:
	var i := IncursioneTegata.new()
	i.gioco = g
	i.id = "tegata"
	i.dati = Dati.gioco.INCURSIONI.tegata
	i.position = Vector3(origine.x, 0, origine.y)
	return i


func _ready() -> void:
	super()
	_grande = {}                          # nessun nome all'inizio: lo annunciano le mani che arrivano (`_accogli`)


func _exit_tree() -> void:
	super()
	_restituisce()


func _io() -> Tegata:                 # (nel finale la figura se ne va prima dell'entità: quella che non c'è più non si può nemmeno chiedere)
	return colosso as Tegata if is_instance_valid(colosso) else null


# ------------------------------------------------------------------ messaggi
func messaggio(m: Dictionary) -> void:
	match String(m.k):
		"impronta": _impronte.append([int(m.id), Vector4(float(m.x), float(m.z), float(m.a), float(m.r) * (1.0 if int(m.get("s", 1)) > 0 else -1.0))])
		"asciuga": _impronte = _impronte.filter(func(q: Array) -> bool: return not (q[0] in _interi(m.ids)))
		"incasso":
			_riscuote = {"ids": _interi(m.ids), "da": ora(), "ms": float(m.ms)}
			scritta("L'INCASSO", "le impronte si riprendono il posto", int(m.ms), _tinta()[0])
			Suoni.suona("esattore_voce", -3.0, 0.7)
		"voce": _su_voce(m)
		"conta":
			_conti = m.p
			_conti_da = ora() - Rete.prima()                 # si volta quando conta: chi si ferma vedendolo è fermo anche per il server
			_detti = -1
			scritta("", "quando si volta, non muovere un dito", 1700, _tinta()[1])
		"visto":
			if gioco.me != null and int(m.s) == gioco.me.id:
				scritta("TI HA VISTO", "", 1300, _tinta()[0])
				Suoni.suona("tegata_morso", 0.0, 1.2)
				gioco.fx.scuoti(1.4)
		"strappo": _spacca(float(m.w))
		"fase":
			if String(m.nome) == "":                              # si ricomincia da capo
				_restituisce()
				if _io() != null:
					_io().fase(0)
				return
			var f := int(m.f)
			_titolo_atto(f)
			Suoni.suona("tegata_strappo" if f > 0 else "esattore_buio", -5.0 if f > 0 else -1.0)
			Suoni.suona("esattore_tegata", -4.0, 0.9 + 0.04 * f)
			gioco.fx.scuoti(1.3)
			if _io() != null:
				_io().fase(f)
				_io().parla(3.0)
			_prende(f)
		"domanda":
			_ricuci()
			_conti = []
			_restituisce()
			_impronte.clear()
			_riga = ""
			finale = Finale.apri(self, m)
		"risposta":
			if finale != null:
				finale.risposta(m)
		_: super(m)


func _interi(l: Array) -> Array:
	return l.map(func(q) -> int: return int(q))


func _pulisci() -> void:
	super()
	_impronte.clear()
	_riscuote = {}
	_voce = {}
	_conti = []
	for l: Array in [_palmi, _sigilli, _pagine]:
		for q in l:
			if is_instance_valid(q[0]):
				(q[0] as Node3D).queue_free()
		l.clear()
	if String(stato.get("st", "")) != "domanda":
		gioco.hud.targhette.senza_nomi = _tolto >= 2


func _su_stato(m: Dictionary) -> void:
	super(m)
	if String(m.st) == "attesa":
		_restituisce()
		_ricuci()
		_accogli()


func _cerca_colosso() -> void:
	var prima := colosso
	super()
	if colosso != null and colosso != prima and _io() != null:
		_io().fase(int(stato.get("f", 0)), true)


## Chi entra non trova nessuno. Poi una mano si posa in fondo al foglio, e un'altra un po' più vicino, e vengono verso di lui.
var _accolti := false
func _accogli() -> void:
	if _accolti or gioco.me == null:
		return
	_accolti = true
	await get_tree().create_timer(1.4).timeout
	var da := Vector2(0, 18)
	for i in range(8):
		if not is_inside_tree() or String(stato.get("st", "")) != "attesa" or gioco.me == null:
			break
		var k := (i + 1) / 8.0
		var me := Vector2(gioco.me.x - position.x, gioco.me.z - position.z)
		var verso := (me - da).normalized()
		var lato := 1.0 if i % 2 == 0 else -1.0
		var p := da.lerp(me, k * 0.90) + Vector2(-verso.y, verso.x) * 2.1 * lato
		_impronte.append([-100 - i, Vector4(p.x, p.y, atan2(verso.x, verso.y), 3.3 * lato)])
		Suoni.suona("tegata_colpo", lerpf(-13.0, 0.0, k), lerpf(0.78, 1.05, k))
		gioco.fx.scuoti(0.12 + 0.55 * k * k)
		await get_tree().create_timer(lerpf(0.66, 0.24, k)).timeout
	await get_tree().create_timer(6.0).timeout
	_impronte = _impronte.filter(func(q: Array) -> bool: return int(q[0]) > 0)


# ------------------------------------------------------------------ quello che prende
## Dalla seconda fase la faccia, dalla terza il nome, dalla quarta la parola. Si vede nei riquadri di chi gioca; le regole non cambiano.
func _prende(f: int) -> void:
	_tolto = maxi(_tolto, f)
	var h: Hud = gioco.hud
	if f >= 1:
		h.quadro.medaglione.liscia(true)
	if f >= 2:
		h.targhette.senza_nomi = true
		h.quadro.senza_nome = true
	if f >= 3:
		BarraRapida.muta = true
		h.barra.ridisegna()


func _restituisce() -> void:
	_tolto = 0
	if gioco == null or gioco.hud == null:
		return
	var h: Hud = gioco.hud
	h.quadro.medaglione.liscia(false)
	h.targhette.senza_nomi = false
	h.quadro.senza_nome = false
	if BarraRapida.muta:
		BarraRapida.muta = false
		h.barra.ridisegna()


## Con il nome si prende anche il posto in alto: il boss si chiama come chi guarda (quadro_nemico.gd lo chiede qui).
func nome_del_boss(suo: String) -> String:
	return String(gioco.me.info.get("n", suo)) if _tolto >= 2 and gioco.me != null else suo


func _su_voce(m: Dictionary) -> void:
	var t := String(m.m)
	_voce = {"t": t, "da": ora(), "ms": 2600.0 + t.length() * 55.0}
	Suoni.suona("esattore_voce", -5.0, randf_range(0.86, 0.98))
	if _io() != null:
		_io().parla(2.4)
	gioco.hud.riga_chat("%s: «%s»" % [m.n, t], Color(1.0, 0.45, 0.36))


# ------------------------------------------------------------------ le mosse
func _su_gesto(m: Dictionary) -> void:
	var ms := float(m.get("ms", 2000))
	match String(m.g):
		"palmo":
			for q in m.a:
				_cala_palmo(float(q[0]), float(q[1]), float(q[2]), int(q[3]), ms)
			if _io() != null:
				_io().gesto("palmo", ms)
		"timbri":
			for q in m.a:
				_cala_sigillo(float(q[0]), float(q[1]), ms)
			if _io() != null:
				_io().gesto("timbri", ms)
			Suoni.suona("vento", -6.0, 0.7)
		"pagina":
			_volta_pagina(int(m.v) == 1, float(m.d), ms)
			if _io() != null:
				_io().gesto("pagina", ms)
		"mille":
			if _io() != null:
				_io().mille(ms)
			for q in m.a:
				_cala_palmo(float(q[0]), float(q[1]), float(q[2]), int(q[3]), ms, true)
		"urlo":
			if _io() != null:
				_io().grida(ms)
			_suona_fra("tegata_urlo", 1.0, 0.92 + 0.05 * _tolto, maxf(0.0, ms / 1000.0 - 0.52))
			_trema(ms, 1.6)
		"strappo":
			if _io() != null:
				_io().gesto("pagina", ms)
			_suona_fra("tegata_strappo", 0.0, 0.62, maxf(0.0, ms / 1000.0 - 1.9))
			_trema(ms, 1.5)
		"risucchio":
			if _io() != null:
				_io().aspira(ms)
			Suoni.suona("tegata_risucchio", 1.0, 1.0)
			_conto = {"t": "Respira", "da": ora(), "ms": ms}
			_vento_dentro(ms)
		"morso":
			if _io() != null:
				_io().chiudi(ms)
			_suona_fra("tegata_morso", 2.0, 0.85, maxf(0.0, ms / 1000.0 - 0.03))
			_trema(ms, 1.3)
		"doppi":
			Suoni.suona("esattore_faccia", -2.0, 0.6)
		"copia":
			var chi: Entita = gioco._ent(m.get("s"))
			if chi != null:
				Suoni.qui("esattore_voce", chi.global_position + Vector3(0, 1.5, 0), -5.0, 1.5, 2)
		"fendente", "falciata":
			if _io() != null:
				_io().gesto(String(m.g), ms)
			_lama_scende(String(m.g), float(m.get("d", 0.0)), ms)
		"suprema":
			if _io() != null:
				_io().gesto("suprema", ms)
				_io().parla(ms / 1000.0)
			_conto = {"t": "La tua Suprema: sulla firma del re", "da": ora(), "ms": ms}
			scritta("LA TUA SUPREMA", "corri sulla firma del re", 2600, _tinta()[1])
			Suoni.suona("lotta/suprema_carica", 0.0, 0.7)
			gioco.fx.scuoti(0.8)
		"vittoria":
			scritta("IL FOGLIO È ANCORA BIANCO", "potete riprovare", 5000, _tinta()[0])
		_: super(m)


## La mano grande, di carta fradicia, col palmo rosso: cala dal buio, resta un attimo premuta, e quando si alza lascia l'impronta.
func _cala_palmo(x: float, z: float, a: float, s: int, ms: float, tante := false) -> void:
	var n := Node3D.new()
	add_child(n)
	var mi := MeshInstance3D.new()
	mi.mesh = SaleEsattori.forma_tegata("mano_affiora" if tante else "mano_cala")          # quando sono tante bastano quelle leggere
	mi.material_override = SaleEsattori.materia_esa("esa_mani", {"tipo": 3, "a_tanti": false, "quadro": 0.10, "palmo": 1.0})
	var k := ALTA_MANO * (0.79 if tante else 1.0)
	mi.basis = Basis(Vector3(-k * s, 0, 0), Vector3(0, -k, 0), Vector3(0, 0, k))          # il palmo (y della forma) guarda giù
	mi.position = Vector3(0, 0.75, 0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var perno := Node3D.new()                        # gira attorno alle dita: scende col polso in alto, e si stende nell'istante del colpo
	n.add_child(perno)
	perno.add_child(mi)
	n.rotation.y = a
	n.position = Vector3(x, 30.0, z)
	_palmi.append([n, ora(), ms, x, z])


# ------------------------------------------------------------------ gli atti: il foglio che si spacca, la conta, il respiro
## Un suono messo in modo che il suo colpo cada quando deve.
func _suona_fra(nome: String, db: float, tono: float, secondi: float) -> void:
	if secondi > 0.02:
		await get_tree().create_timer(secondi, true, false, true).timeout          # (non si ferma coi colpi pesanti: il server nemmeno)
	if is_inside_tree():
		Suoni.suona(nome, db, tono)


## Il titolo dell'atto: dopo l'urlo, non sopra la faccia che urla.
func _titolo_atto(f: int) -> void:
	if f > 0:
		await get_tree().create_timer(2.35).timeout
	if is_inside_tree() and finale == null:
		scritta(PRENDE[f][0], PRENDE[f][1], {2: 2900, 4: 2300}.get(f, 3800), _tinta()[1] if f == 0 else _tinta()[0])


## Il colpo che arriva fra `ms`: la terra comincia a tremare prima, e allora balza.
func _trema(ms: float, quanto: float) -> void:
	await get_tree().create_timer(maxf(0.02, ms / 1000.0), true, false, true).timeout
	if is_inside_tree():
		gioco.fx.scuoti(quanto)


## Il foglio è in due pezzi: sotto c'è l'inchiostro, e dall'inchiostro salgono le mani.
func _spacca(w: float) -> void:
	_strappo = {"da": ora(), "w": w}
	gioco.fx.scuoti(1.8)
	scritta("STRAPPATO", "attraversare costa: uno scatto costa meno", 3200, _tinta()[0])
	if _mani_sotto != null:
		return
	var posti: Array = []
	var num: Array = []
	var dado := RandomNumberGenerator.new()
	dado.seed = 21
	for i in range(34):
		var g := dado.randf_range(0.75, 1.25)
		var verso := Vector3(dado.randf_range(-0.5, 0.5), 1.0, dado.randf_range(-0.4, 0.4)).normalized()
		var su := Vector3(signf(dado.randf() - 0.5), 0, dado.randf_range(-0.6, 0.6))
		su = (su - verso * su.dot(verso)).normalized()
		posti.append(Transform3D(Basis(su.cross(verso) * (g if i % 2 == 0 else -g), su * g, verso * g), Vector3(dado.randf_range(-1.7, 1.7), -1.75 + g * dado.randf_range(0.2, 0.9), -20.0 + i * 1.22)))
		num.append(Color(dado.randf(), dado.randf(), dado.randf(), dado.randf()))
	_mani_sotto = SaleEsattori.tante(self, SaleEsattori.forma_tegata("mano_affiora"), SaleEsattori.materia_esa("esa_mani", {"tipo": 0, "quadro": 0.05, "forza": 0.8}), posti, num)


## Si ricuce: da capo, o quando lui si ferma e chiede.
func _ricuci() -> void:
	if not _strappo.is_empty() and not _strappo.has("chiude"):
		_strappo["chiude"] = ora()


## Il vento che va verso la bocca: fogli e faville che corrono tutti di là.
func _vento_dentro(ms: float) -> void:
	var p := CPUParticles3D.new()
	p.amount = 90
	p.lifetime = 1.0
	p.preprocess = 0.2
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(20, 3.0, 8)
	p.direction = Vector3(0, 0.12, 1)
	p.spread = 4.0
	p.gravity = Vector3(0, 0.5, 22)
	p.initial_velocity_min = 12.0
	p.initial_velocity_max = 22.0
	p.angular_velocity_min = -300.0
	p.angular_velocity_max = 300.0
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.2
	var q := QuadMesh.new()
	q.size = Vector2(0.55, 0.8)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.46, 0.37, 0.24)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 1.0
	q.material = m
	p.mesh = q
	p.position = Vector3(0, 3.2, -8)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	await get_tree().create_timer(ms / 1000.0 + 0.5).timeout
	if is_instance_valid(p):
		p.emitting = false
		await get_tree().create_timer(1.2).timeout
		if is_instance_valid(p):
			p.queue_free()


## Si è voltato, o sta per farlo entro `prima` millisecondi.
func sta_guardando(prima := 0.0) -> bool:
	var t := ora() - _conti_da
	for q: Array in _conti:
		if t > float(q[0]) + float(q[1]) - prima and t < float(q[0]) + float(q[1]) + float(q[2]):
			return true
	return false


func pericolo(x: float, z: float) -> float:
	return super(x, z) + (1.5 if not _strappo.is_empty() and absf(x) < float(_strappo.w) + 0.7 else 0.0)


func _fai_velo() -> void:
	_velo = ColorRect.new()
	_velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://shader/tegata_buio.gdshader")
	_velo.material = m
	_strato.add_child(_velo)
	_strato.move_child(_velo, 0)          # sotto alle scritte


## La conta: a ogni numero la voce, al tre si volta. `_scuro` e `_guarda` li legge il velo.
func _conta(dt: float) -> void:
	var t := ora() - _conti_da
	var dentro := false
	var guarda := false
	var n := -1
	for i in range(_conti.size()):
		var q: Array = _conti[i]
		var da := float(q[0])
		var conta := float(q[1])
		if t >= da - 500.0 and t < da + conta + float(q[2]):
			dentro = true
		if t >= da and t < da + conta:
			n = i * 3 + mini(2, int((t - da) / conta * 3.0))
		if t >= da + conta and t < da + conta + float(q[2]):
			guarda = true
	if n > _detti:
		_detti = n
		Suoni.suona("tegata_conta_%d" % (n % 3 + 1), 1.0, 0.96)
		_numero = {"t": CONTA[n % 3], "da": ora(), "n": n % 3}
	if guarda and _guarda <= 0.0:
		Suoni.suona("tegata_occhi", 1.0)
		gioco.fx.scuoti(0.6)
	_guarda = move_toward(_guarda, 1.0 if guarda else 0.0, dt * (9.0 if guarda else 5.0))
	_scuro = move_toward(_scuro, 1.0 if dentro else 0.0, dt * 2.6)
	if _io() != null:
		_io().occhiata = _guarda
		_io().cala = move_toward(_io().cala, 1.0 if dentro else 0.0, dt * (1.1 if dentro else 0.7))
	if _velo == null:
		if _scuro <= 0.0:
			return
		_fai_velo()
	_velo.visible = _scuro > 0.01
	if not _velo.visible:
		return
	var m: ShaderMaterial = _velo.material
	var s := _velo.size
	var k := s.y / 720.0
	m.set_shader_parameter("schermo", s)
	m.set_shader_parameter("quanto", _scuro)
	m.set_shader_parameter("guarda", _guarda)
	m.set_shader_parameter("chiaro", 215.0 * k)
	var cam: Camera3D = gioco.cam
	m.set_shader_parameter("io", cam.unproject_position(gioco.me.global_position + Vector3(0, 1.0, 0)))
	var o := _io().dove_sono_gli_occhi() if _io() != null else []
	m.set_shader_parameter("occhi", Vector4(-1000, -1000, -1000, -1000) if o.is_empty() or cam.is_position_behind(o[0]) else Vector4(cam.unproject_position(o[0]).x, cam.unproject_position(o[0]).y, cam.unproject_position(o[1]).x, cam.unproject_position(o[1]).y))


func _muovi_palmi() -> void:
	for i in range(_palmi.size() - 1, -1, -1):
		var q: Array = _palmi[i]
		var n: Node3D = q[0]
		var t: float = ora() - float(q[1]) - float(q[2])          # ms dal colpo
		(n.get_child(0) as Node3D).rotation.x = 0.62 * (1.0 - smoothstep(-140.0, 0.0, t)) if t < 0.0 else 0.62 * smoothstep(520.0, 1000.0, t)
		if t < -900.0:
			n.position.y = lerpf(30.0, 12.5, smoothstep(0.0, 1.0, 1.0 + (t + 900.0) / maxf(float(q[2]) - 900.0, 1.0)))
		elif t < -150.0:
			n.position.y = 12.5 + 1.8 * sin((t + 900.0) / 750.0 * PI * 0.5)          # si tira indietro
		elif t < 0.0:
			n.position.y = lerpf(0.0, 14.3, pow(-t / 150.0, 1.5))
		elif t < 520.0:
			n.position.y = 0.0
			gioco.fx.tremore = maxf(gioco.fx.tremore, 0.35 * (1.0 - t / 520.0))
		else:
			n.position.y = pow((t - 520.0) / 700.0, 2.0) * 32.0
			if t > 1250.0:
				n.queue_free()
				_palmi.remove_at(i)


## Il sigillo: un blocco di pietra largo tredici metri. Prima la sua ombra si stringe sul foglio, poi cade, stampa e si rialza.
func _cala_sigillo(x: float, z: float, ms: float) -> void:
	var n := Node3D.new()
	add_child(n)
	var mi := MeshInstance3D.new()
	mi.mesh = SaleEsattori.forma_tegata("timbro")
	mi.material_override = SaleEsattori.materia_sigillo()
	mi.scale = Vector3(1.02, 0.85, 1.02)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)
	n.rotation.y = PI * 0.5 * (randi() % 4)
	n.position = Vector3(x, 44.0, z)
	_sigilli.append([n, ora(), ms, x, z, false])


func _muovi_sigilli() -> void:
	for i in range(_sigilli.size() - 1, -1, -1):
		var q: Array = _sigilli[i]
		var n: Node3D = q[0]
		var t: float = ora() - float(q[1]) - float(q[2])
		if t < -260.0:
			n.position.y = lerpf(44.0, 25.0, smoothstep(0.0, 1.0, 1.0 + (t + 260.0) / maxf(float(q[2]) - 260.0, 1.0)))
			n.rotation.x = 0.03 * sin(t * 0.006)
		elif t < 0.0:
			n.position.y = lerpf(0.0, 25.0, pow(-t / 260.0, 1.7))
			n.rotation.x = 0.0
		elif t < 330.0:
			n.position.y = 0.0
			if not q[5]:
				q[5] = true
				_timbri.push_front([float(q[3]), float(q[4]), ora()])
				gioco.fx.scuoti(1.1)
				Suoni.qui("tegata_timbro", global_position + Vector3(q[3], 1, q[4]), 1.0, randf_range(0.94, 1.05), 3)
		else:
			n.position.y = pow((t - 330.0) / 520.0, 2.0) * 46.0
			if t > 850.0:
				n.queue_free()
				_sigilli.remove_at(i)


## La pagina: si alza dalla piega in mezzo al foglio, resta ritta un momento e si chiude su una metà.
func _volta_pagina(di_lungo: bool, verso: float, ms: float) -> void:
	var n := Node3D.new()
	add_child(n)
	var pm := PlaneMesh.new()
	pm.size = Vector2(21.0, 42.0)
	pm.subdivide_width = 24
	pm.subdivide_depth = 6
	var mat := SaleEsattori.materia_esa("esa_pagina", {"scrittura": load("res://texture/antico/foglio.png"), "alza": 0.0, "angolo": 90.0})
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-24, -2, -24), Vector3(48, 26, 48))
	n.add_child(mi)
	n.rotation.y = (-PI * 0.5 if di_lungo else 0.0) + (0.0 if verso > 0.0 else PI)
	_pagine.append([n, mat, ora(), ms, false])
	Suoni.suona("tegata_pagina", -4.0, 0.9)


func _muovi_pagine() -> void:
	for i in range(_pagine.size() - 1, -1, -1):
		var q: Array = _pagine[i]
		var mat: ShaderMaterial = q[1]
		var t: float = ora() - float(q[2])
		var ms: float = q[3]
		var cade := 420.0
		var alza := smoothstep(0.0, ms * 0.55, t)
		var ang := 96.0 + 3.0 * sin(t * 0.004)
		if t > ms - cade:
			ang = lerpf(96.0, 0.0, pow(clampf((t - ms + cade) / cade, 0.0, 1.0), 2.2))
			if t > ms and not q[4]:
				q[4] = true
				gioco.fx.scuoti(1.2)
				Suoni.suona("tegata_pagina", 0.0, 1.15)
		mat.set_shader_parameter("alza", alza)
		mat.set_shader_parameter("angolo", ang)
		mat.set_shader_parameter("brucia", clampf((t - ms - 250.0) / 900.0, 0.0, 1.0))
		if t > ms + 1200.0:
			(q[0] as Node3D).queue_free()
			_pagine.remove_at(i)


## La scia dell'arma, quando l'arma è lunga venti metri: un arco d'inchiostro e fuoco che attraversa il foglio nell'istante del colpo.
func _lama_scende(che: String, x: float, ms: float) -> void:
	await get_tree().create_timer(maxf(0.05, ms / 1000.0 - 0.06)).timeout
	if not is_inside_tree():
		return
	var mi := MeshInstance3D.new()
	var mat := SaleEsattori.materia_esa("esa_scia", {"colore": Color(1.0, 0.16, 0.05), "largo": che == "falciata"})
	var pm := PlaneMesh.new()
	pm.size = Vector2(48, 48) if che == "falciata" else Vector2(9.0, 44.0)
	mi.mesh = pm
	mi.material_override = mat
	mi.position = Vector3(0, 2.4, 4.0) if che == "falciata" else Vector3(x, 6.0, 0)
	if che != "falciata":
		mi.rotation_degrees = Vector3(0, 0, 90)          # la lama scende ritta
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	gioco.fx.scuoti(1.3)
	Suoni.suona("tegata_fendente", 1.0, 0.92 if che == "falciata" else 1.0)
	var tw := create_tween()
	tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("t", v), 0.0, 1.0, 0.46)
	tw.tween_callback(mi.queue_free)


# ------------------------------------------------------------------ a ogni fotogramma
func _process(dt: float) -> void:
	super(dt)
	if gioco == null or gioco.me == null:
		return
	# chi gli combatte sotto deve vederne la faccia, non le ginocchia: più ci si avvicina, più la visuale sta indietro e guarda in su. E quando urla, sale da sola
	var sotto := smoothstep(-9.0, 9.0, gioco.me.z - position.z)
	alza = lerpf(4.8, 7.0, sotto) + (3.2 * _io().urla + (1.3 * sotto if _io().stadio == 3 else 0.0) if _io() != null else 0.0)
	arretra = lerpf(4.0, 6.0, sotto)
	_conta(dt)
	_muovi_palmi()
	_muovi_sigilli()
	_muovi_pagine()
	_scrivi_foglio(dt)
	# il cuore: dal terzo atto in poi, sempre più svelto man mano che gli resta meno
	if _tolto >= 2 and finale == null and not _finita:
		_cuore -= dt
		if _cuore <= 0.0:
			var v: float = _corpo.hp / maxf(_corpo.mhp, 1.0) if _corpo != null else 0.5
			_cuore = lerpf(0.52, 1.35, clampf(v / 0.6, 0.0, 1.0))
			Suoni.suona("tegata_battito", -9.0 + 5.0 * (1.0 - v))
	for e: Entita in gioco.ents.values():                     # le firme muovono le dita al passo che tengono
		if e.tipo == "m" and e.corpo != null and e.corpo.has_meta("zampe"):
			(e.corpo.get_meta("zampe") as ShaderMaterial).set_shader_parameter("cammina", clampf(e.velocita / 4.0, 0.12, 1.2))


## Quello che è successo al foglio: le impronte rimaste, l'incasso che le accende, i sigilli freschi, gli orli che nell'ultima fase bruciano.
var _orli := 0.0
func _scrivi_foglio(dt: float) -> void:
	var f := SaleEsattori.foglio
	if f == null:
		return
	var acc := 0.0
	if not _riscuote.is_empty():
		var t := (ora() - float(_riscuote.da)) / float(_riscuote.ms)
		acc = clampf(t * 1.1, 0.0, 1.0)
		if t >= 1.0:
			_impronte = _impronte.filter(func(q: Array) -> bool: return not (q[0] in _riscuote.ids))
			_riscuote = {}
			acc = 0.0
	var l := PackedVector4Array()
	for i in range(10):
		l.append(_impronte[i][1] if i < _impronte.size() else Vector4.ZERO)
	f.set_shader_parameter("impronte", l)
	f.set_shader_parameter("accese", acc)
	_timbri = _timbri.filter(func(q: Array) -> bool: return ora() - float(q[2]) < 9000.0).slice(0, 5)
	var tm := PackedVector4Array()
	for i in range(5):
		tm.append(Vector4(_timbri[i][0], _timbri[i][1], clampf(1.0 - (ora() - float(_timbri[i][2])) / 9000.0, 0.0, 1.0), 0.0) if i < _timbri.size() else Vector4.ZERO)
	f.set_shader_parameter("timbri", tm)
	if not _strappo.is_empty():
		var ap := clampf((ora() - float(_strappo.da)) / 900.0, 0.0, 1.0)
		if _strappo.has("chiude"):
			ap *= 1.0 - clampf((ora() - float(_strappo.chiude)) / 1600.0, 0.0, 1.0)
		f.set_shader_parameter("strappo", Vector4(0.0, float(_strappo.w), ap, 3.0))
		if _mani_sotto != null:
			(_mani_sotto.material_override as ShaderMaterial).set_shader_parameter("giu", 1.0 - ap)
		if ap <= 0.0 and _strappo.has("chiude"):
			_strappo = {}
			if _mani_sotto != null:
				_mani_sotto.queue_free()
				_mani_sotto = null
	_orli = move_toward(_orli, 0.62 if _tolto >= 3 else 0.0, dt * 0.25)
	f.set_shader_parameter("orli", _orli)


# ------------------------------------------------------------------ sopra la scena
func _disegna() -> void:
	if finale != null:                                          # da qui in poi parla solo la scena (finale.gd)
		return
	super()
	if not _numero.is_empty() and _scuro > 0.0:
		var tn := ora() - float(_numero.da)
		var an := smoothstep(0.0, 60.0, tn) * (1.0 - smoothstep(520.0, 900.0, tn)) * _scuro
		if an > 0.0:
			var k := 1.0 + 0.5 * exp(-tn * 0.02)
			_parola(_tela.size.x * 0.5 + 9.0 * sin(tn * 0.05), _tela.size.y * (0.47 + 0.025 * int(_numero.n)), String(_numero.t), int((74.0 + 34.0 * int(_numero.n)) * k * _tela.size.y / 900.0), Color(1.0, 0.92 - 0.30 * int(_numero.n), 0.80 - 0.35 * int(_numero.n), an), Stile.titoli())
	if _voce.is_empty():
		return
	var t := ora() - float(_voce.da)
	if t > float(_voce.ms):
		_voce = {}
		return
	var s := _tela.size
	var u := s.y / 900.0
	var a := smoothstep(0.0, 160.0, t) * (1.0 - smoothstep(float(_voce.ms) - 400.0, float(_voce.ms), t))
	var n := mini(String(_voce.t).length(), int(t * 0.045) + 1)
	_parola(s.x * 0.5, s.y * (0.44 if not _grande.is_empty() and _scuro <= 0.0 else 0.235), "«%s»" % String(_voce.t).left(n), int(31.0 * u), Color(1.0, 0.62, 0.50, a), Stile.titoli())


func _su_vinta(m: Dictionary) -> void:
	_finita = true
	_riga = ""
	_conto = {}
	if finale == null:
		finale = Finale.apri(self, {"ms": 1, "puo": ""})
	finale.comincia(m)
