class_name Tegata
extends Esattori
## L'ultimo (note/finale.md): il debito fatto persona. Non ha una figura sua: ha quella di chi lo guarda, con la sua armatura e la sua arma, alta trentasei metri, di carta e inchiostro
## (shader/esa_carta). Ognuno ci vede sé stesso. Si completa man mano che lo scontro gli dà quello che gli manca (`fase`): prima è un corpo liscio che esce a metà dall'inchiostro, con
## un'impronta rossa al posto della faccia; poi la faccia, poi i segni del contratto su tutta la pelle, infine brucia. Dietro, la prossima luna, timbrata.
##
##     var e := Tegata.new(); e.chi = "tegata"; e.opz = {"io": info di chi gioca}
##     e.fase(1); e.gesto("fendente", 2300); e.inginocchia(true); e.esci(6.0)
##
## I gesti sono quelli veri della classe, guidati a mano: l'arma sale, resta in alto quanto dura l'avviso, e cade nell'istante del colpo.

const MISURA := 20.0
## Quanto è fuori dall'inchiostro, fase per fase (metri sotto il suo punto): alla fine è in piedi tutto intero.
const FUORI := [-19.0, -13.0, -7.5, -2.0]
const INCHIOSTRO := {                                   # quanto è scura ogni parte del vestito (0 inchiostro, 1 carta)
	"piastre": 0.40, "lamelle": 0.40, "acciaio": 0.62, "bordo": 0.05, "regno": 0.20, "stoffa": 0.55, "stoffa2": 0.74, "fascia": 0.08, "cuoio": 0.28, "suola": 0.10, "osso": 0.98, "carta": 1.0, "corda": 0.8, "base": 0.6}
## La luna sale mentre lui si completa: [metri sopra il suo posto, quanta luce]. Lui comincia bianco sul nero e finisce nero sul bianco.
const LUNA := [[-44.0, 0.34], [-26.0, 0.54], [-8.0, 0.80], [0.0, 1.0]]
## Che gesto fa per ogni mossa, secondo l'arma: [nome, da che istante sta in alto]. L'istante del colpo lo sanno le misure (gesti.json).
const GESTI := {
	"fendente": {"sword": "martello_monte", "daggers": "taglio_finale", "bow": "arco_1", "scythe": "calata_boia", "staff": "lancia_osso"},
	"falciata": {"sword": "fendente", "daggers": "danza_lame", "bow": "ventaglio__arco", "scythe": "mulinello", "staff": "fauci_tomba"},
	"palmo": {"sword": "folgorata", "daggers": "colpo_gola", "bow": "richiamo", "scythe": "uncino", "staff": "mano_sepolta"},
	"timbri": {"sword": "scossa_monte", "daggers": "ritorno_lame", "bow": "pioggia_frecce", "scythe": "decapitazione", "staff": "gabbia_ossa"},
	"pagina": {"sword": "strappo", "daggers": "affondo_ombra", "bow": "colpo_gola__arco", "scythe": "luna_sangue", "staff": "teschio_urlante"},
	"suprema": {"sword": "giudizio_tuoni", "daggers": "mille_ombre", "bow": "mille_ombre__arco", "scythe": "grande_messe", "staff": "ora_morti"},
}

var figura: Personaggio
var arma := "sword"
var stadio := 0                          # a che fase è (0…3)
var _carte: Array[ShaderMaterial] = []
var _luna: ShaderMaterial
var _luna_n: Node3D
var _luna_su := -44.0
var _luna_forza := 0.30
var _preme := 0.0                        # quanto la mano è già sulla luna …
var _preme_a := 0.0
var _fogli: ShaderMaterial
var _giu := 0.0                          # quanto è fuori adesso (metri)
var _giu_a := 0.0
var _nome_gesto := ""
var _t_gesto := 0.0                      # da quanto dura (secondi veri)
var _dura := 0.0                         # quanto manca al colpo quando è cominciato
var _segno := 0.5                        # l'istante del colpo, nell'animazione
var _lunga := 1.0
var _su := 0.3                           # l'istante in cui l'arma è in alto
var _posa_t := 0.0                       # l'orologio della guardia
var _peso := 0.0                         # quanto pesa il gesto sulla guardia (per il passaggio)
var _in_ginocchio := 0.0
var _in_ginocchio_a := 0.0
var _valori := {"volto": 0.0, "scritto": 0.08, "arde": 0.0, "preso": 0.0}
var _voluti := {"volto": 0.0, "scritto": 0.08, "arde": 0.0, "preso": 0.0}
var _scossa := 0.0


static func fai(info: Dictionary) -> Tegata:
	var e := Tegata.new()
	e.chi = "tegata"
	e.opz = {"io": info}
	return e


func _ready() -> void:
	_tegata()
	super()


func _tegata() -> void:
	_corpo = _nodo(self)
	var io: Dictionary = (opz.get("io", {}) as Dictionary).duplicate(true)
	if io.is_empty():
		io = {"cls": "lama", "sx": "m"}
	io.erase("h")                         # a capo scoperto: la faccia si deve vedere
	io.erase("wu")
	arma = String(Dati.ITEMS.get(String(io.get("w", "")), {}).get("wt", "sword"))
	figura = Entita.figura_giocatore(io, false)
	figura.scale = Vector3.ONE * MISURA
	_corpo.add_child(figura)
	_vesti()
	if figura._albero != null:
		figura._albero.active = false     # l'animazione la mandiamo avanti noi, fotogramma per fotogramma
	for n in figura.find_children("*", "", true, false):
		if n is Equip.Scia or n is CPUParticles3D or n is GPUParticles3D or n is Light3D:
			n.queue_free()
	if opz.get("quieto", false):          # il quarto dei quattro, al tramonto (apparizioni.gd): solo la figura
		_lume(Vector3(-17, 29.0, 25.0), Color(1.0, 0.86, 0.70), 9.0, 62.0)
		_giu = FUORI[0]
		_giu_a = _giu
		return
	# la prossima luna, timbrata
	var l := _aureola(self, Vector3(0, 27.0, -36.0), 128.0, {"tipo": 3, "colore": Color(0.66, 0.60, 0.48), "colore_b": Color(0.50, 0.012, 0.010), "forza": 0.92, "quadretti": 170.0, "preme": 0.0})
	_luna = l.material_override
	_luna_n = l
	# i contratti che gli volteggiano attorno, il fumo d'inchiostro ai piedi, le faville
	var dado := RandomNumberGenerator.new()
	dado.seed = 314
	var posti: Array[Transform3D] = []
	var num: Array[Color] = []
	for i in range(230):
		posti.append(Transform3D.IDENTITY)
		num.append(Color(dado.randf(), dado.randf(), dado.randf(), dado.randf()))
	var q := QuadMesh.new()
	q.subdivide_depth = 5
	q.subdivide_width = 1
	_fogli = _materia("esa_fogli", {"raggi": Vector2(17, 42), "alte": Vector2(-3, 44), "giri": 0.7, "vita": 23.0, "grande": 0.74})
	var f := _tante(q, _fogli, self, posti, num)
	f.custom_aabb = AABB(Vector3(-60, -10, -60), Vector3(120, 90, 120))
	for k in range(3):
		_pezzo(_guscio(11.5 + 4.5 * k, 16.0 + 7.5 * k, 5.5 + 2.4 * k, 0.7), _materia("esa_fumo", {"colore": Color(0.010, 0.008, 0.010, 0.94), "orlo": Color(0.42, 0.05, 0.03), "forza": 0.7, "grana": 0.26, "sale": 0.6, "denso": 0.49}), self, Vector3(0, -1.6, 0))
	_sciame(170, {"tipo": 2, "colore": Color(1.0, 0.24, 0.08), "colore_b": Color(1.0, 0.72, 0.45), "forza": 0.8, "raggi": Vector2(10, 28), "alte": Vector2(-1, 36), "giri": 0.3, "vita": 12.0, "grande": 0.12})
	# la luna lo prende di fronte, dal basso l'inchiostro rimanda rosso
	_lume(Vector3(-17, 29.0, 25.0), Color(1.0, 0.95, 0.86), 15.0, 62.0)
	_lume(Vector3(19, 15.0, 23.0), Color(1.0, 0.86, 0.72), 8.0, 48.0)
	_lume(Vector3(0, 1.0, 13.0), Color(1.0, 0.30, 0.16), 6.5, 26.0)
	_giu = FUORI[0]
	_giu_a = _giu


## Ogni pezzo della figura cambia materia: resta la forma, il colore diventa quanto inchiostro ha preso.
func _vesti() -> void:
	for n in figura.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null or mi.mesh.get_surface_count() == 0:
			continue
		var nome := String(mi.name)
		var m := _materia("esa_carta", {})
		m.set_shader_parameter("quadro", 0.13)
		var pezzo := nome.get_slice("__", 1) if nome.contains("__") else ""
		if nome == "personaggio":
			m.set_shader_parameter("parte", 1)
			m.set_shader_parameter("tono", 0.97)
			var orig := mi.get_active_material(0)
			if orig is ShaderMaterial:
				for u in ["dipinto", "asse", "occhi_u", "occhi_v"]:
					var v = (orig as ShaderMaterial).get_shader_parameter(u)
					if v != null:
						m.set_shader_parameter(u, v)
		elif nome == "occhi" or pezzo == "gemma":
			m.set_shader_parameter("parte", 4)
			if nome == "occhi":
				mi.set_meta("viso", true)
		elif nome in ["ciglia", "sopracciglia"]:
			m.set_shader_parameter("parte", 2)
			mi.set_meta("viso", true)
		elif nome.begins_with("capo_capelli") or nome.contains("barba"):
			m.set_shader_parameter("parte", 2)
		elif mi.skin == null:                    # l'arma
			m.set_shader_parameter("parte", 3)
			m.set_shader_parameter("tono", 0.16)
		else:
			m.set_shader_parameter("tono", float(INCHIOSTRO.get(pezzo, 0.55)))
		for s in mi.mesh.get_surface_count():
			mi.set_surface_override_material(s, null)
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.lod_bias = 3.0
		mi.extra_cull_margin = 4.0
		_carte.append(m)
	_viso(false)


func _viso(si: bool) -> void:
	for n in figura.find_children("*", "MeshInstance3D", true, false):
		if n.has_meta("viso"):
			(n as Node3D).visible = si


# ------------------------------------------------------------------ che cosa gli manca ancora
## A che punto è: 0 la mano, 1 il volto, 2 il nome, 3 la parola.
func fase(n: int, subito := false) -> void:
	stadio = clampi(n, 0, 3)
	_giu_a = FUORI[stadio]
	_voluti = {"volto": 1.0 if stadio >= 1 else 0.0, "scritto": [0.08, 0.25, 0.95, 1.0][stadio], "arde": [0.0, 0.0, 0.0, 0.55][stadio], "preso": [0.0, 0.40, 0.80, 1.0][stadio]}
	_preme_a = 1.0 if stadio >= 3 else 0.0
	_viso(stadio >= 1)
	if subito:
		_giu = _giu_a
		_valori = _voluti.duplicate()
		_luna_su = LUNA[stadio][0]
		_luna_forza = LUNA[stadio][1]
		_preme = _preme_a
	else:
		_scossa = 1.0


## Si china fino a mettere la faccia davanti a chi risponde.
func inginocchia(si: bool) -> void:
	_in_ginocchio_a = 1.0 if si else 0.0
	if si:
		_nome_gesto = ""


## La luna prende l'impronta tutta insieme (0…1).
func timbra(v: float) -> void:
	_preme = v
	_preme_a = v


## In piedi, tutto intero, senza aspettare.
func fuori_del_tutto() -> void:
	_giu = -1.0
	_giu_a = -1.0


## «No»: i contratti gli volano via (0…1).
func lascia(k: float) -> void:
	_mat.erase(_luna)                     # lui svanisce bruciando; la luna no
	if _fogli != null:
		_fogli.set_shader_parameter("fuga", k)


## Lui se ne va, la luna resta: passa alla scena, e la mano le scivola via di dosso.
func lascia_la_luna(a: Node3D) -> void:
	if _luna == null:
		return
	var m := _luna
	_luna = null
	_mat.erase(m)
	m.set_shader_parameter("comparsa", 1.0)
	_luna_n.reparent(a)
	var tw := a.create_tween()
	tw.tween_method(func(v: float) -> void: m.set_shader_parameter("preme", v), _preme, 0.0, 4.0).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_method(func(v: float) -> void: m.set_shader_parameter("forza", v), _luna_forza, 1.12, 4.0)


## «Sì»: rende tutto quello che aveva preso e torna carta bianca, senza faccia.
func restituisce(secondi: float) -> void:
	_voluti = {"volto": 0.0, "scritto": 0.0, "arde": 0.0, "preso": 0.0}
	get_tree().create_timer(secondi * 0.3).timeout.connect(func() -> void:
		if is_inside_tree():
			_viso(false))


# ------------------------------------------------------------------ i gesti
## Prepara il colpo e lo dà fra `ms` millisecondi esatti.
func gesto(quale: String, ms: float) -> void:
	var nome := String((GESTI.get(quale, {}) as Dictionary).get(arma, ""))
	if nome == "" or figura.player == null or not figura.player.has_animation(nome):
		return
	_nome_gesto = nome
	_t_gesto = 0.0
	_dura = maxf(ms / 1000.0, 0.2)
	_segno = maxf(Gesti.segno(nome), 0.12)
	_lunga = figura.player.get_animation(nome).length
	_su = _segno * 0.52


## Dove sta l'animazione adesso: sale piano, resta in alto tremando, cade in un quarto di secondo, e torna in guardia con calma.
func _istante() -> float:
	var t := _t_gesto
	var sale := minf(0.9, _dura * 0.45)
	var cade := 0.24
	if t < sale:
		return lerpf(0.0, _su, smoothstep(0.0, 1.0, t / sale))
	if t < _dura - cade:
		return _su + 0.012 * sin(t * 22.0)
	if t < _dura:
		var k := (t - (_dura - cade)) / cade
		return lerpf(_su, _segno, k * k)
	return _segno + (t - _dura) * 0.42


func _posa(dt: float) -> void:
	var ap := figura.player
	if ap == null:
		return
	_posa_t += dt * 0.42 * presenza
	var guardia: String = figura._guardia()
	if not ap.has_animation(guardia):
		guardia = "fermo"
	if _nome_gesto != "":
		_t_gesto += dt
		var i := _istante()
		if i >= _lunga - 0.02:
			_nome_gesto = ""
		else:
			if ap.current_animation != _nome_gesto:
				ap.play(_nome_gesto, 0.0)
			ap.seek(i, true)
			return
	if ap.current_animation != guardia:
		ap.play(guardia, 0.0)
	ap.seek(fposmod(_posa_t, ap.get_animation(guardia).length), true)


func _process(dt: float) -> void:
	super(dt)
	_giu = lerpf(_giu, _giu_a, 1.0 - exp(-dt * 0.9))
	_luna_su = lerpf(_luna_su, LUNA[stadio][0], 1.0 - exp(-dt * 0.55))
	_luna_forza = lerpf(_luna_forza, LUNA[stadio][1], 1.0 - exp(-dt * 0.55))
	_preme = move_toward(_preme, _preme_a, dt * 2.4)
	if _luna != null:
		_luna.set_shader_parameter("preme", _preme)
		_luna.set_shader_parameter("forza", _luna_forza)
		_luna_n.position.y = 27.0 + _luna_su
	_in_ginocchio = move_toward(_in_ginocchio, _in_ginocchio_a, dt * 0.42)
	_scossa = maxf(0.0, _scossa - dt * 0.5)
	for k in _valori:
		_valori[k] = move_toward(float(_valori[k]), float(_voluti[k]), dt * 0.45)
	for m in _carte:
		for k in _valori:
			m.set_shader_parameter(k, _valori[k])
	_posa(dt)
	if _corpo != null:
		var g := smoothstep(0.0, 1.0, _in_ginocchio)
		_corpo.position = Vector3(0.10 * sin(_t * 31.0) * _scossa, lerpf(_giu + 0.30 * sin(_t * 0.7), -19.5, g), -1.0 * g)
		_corpo.rotation = Vector3(0.30 * g + 0.012 * sin(_t * 0.5), 0.05 * sin(_t * 0.23) * (1.0 - g), 0.012 * sin(_t * 0.37))
