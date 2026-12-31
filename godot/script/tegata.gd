class_name Tegata
extends Esattori
## L'ultimo (note/finale.md): il debito fatto persona. Non ha una figura sua: ha quella di chi lo guarda, con la sua armatura e la sua arma, alta trentasei metri, di carta e inchiostro
## (shader/esa_carta). Ognuno ci vede sé stesso. Si completa man mano che lo scontro gli dà quello che gli manca (`fase`): prima è un corpo liscio che esce a metà dall'inchiostro, con
## un'impronta rossa al posto della faccia; poi la faccia, poi i segni del contratto su tutta la pelle, infine brucia. Dietro, la prossima luna, timbrata.
## Deve fare paura (richiesta dell'autore): ha una bocca cucita da un orecchio all'altro che si strappa, piange inchiostro, si muove a scatti come un pupazzo, ogni tanto la testa gli si storce;
## sulla schiena gli si aprono, atto dopo atto, le braccia di tutti quelli che hanno firmato; e alla fine si china sul foglio a bocca aperta.
##
##     var e := Tegata.new(); e.chi = "tegata"; e.opz = {"io": info di chi gioca}
##     e.fase(1); e.gesto("fendente", 2300); e.inginocchia(true); e.esci(6.0)
##
## I gesti sono quelli veri della classe, guidati a mano: l'arma sale, resta in alto quanto dura l'avviso, e cade nell'istante del colpo.

const MISURA := 19.5
## Quanto è fuori dall'inchiostro, fase per fase (metri sotto il suo punto): alla fine è in piedi tutto intero.
const FUORI := [-19.0, -13.0, -7.5, -5.2, -11.0]
const BRACCIA := [0.0, 0.20, 0.52, 1.0, 1.0]     # quante delle braccia sulla schiena sono aperte
const SCATTI := [0.0, 11.0, 9.0, 8.0, 7.0]       # da quando ha un volto si muove a fotogrammi, sempre meno
const QUANTE_BRACCIA := 38
const INCHIOSTRO := {                                   # quanto è scura ogni parte del vestito (0 inchiostro, 1 carta)
	"piastre": 0.40, "lamelle": 0.40, "acciaio": 0.62, "bordo": 0.05, "regno": 0.20, "stoffa": 0.55, "stoffa2": 0.74, "fascia": 0.08, "cuoio": 0.28, "suola": 0.10, "osso": 0.98, "carta": 1.0, "corda": 0.8, "base": 0.6}
## La luna sale mentre lui si completa: [metri sopra il suo posto, quanta luce]. Lui comincia bianco sul nero e finisce nero sul bianco.
const LUNA := [[-44.0, 0.34], [-26.0, 0.54], [-8.0, 0.80], [0.0, 1.0], [3.0, 1.12]]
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
var stadio := 0                          # a che atto è (0…4)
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
var _valori := {"volto": 0.0, "scritto": 0.08, "arde": 0.0, "preso": 0.0, "cucita": 0.0, "lacrime": 0.0}
var _voluti := {"volto": 0.0, "scritto": 0.08, "arde": 0.0, "preso": 0.0, "cucita": 0.0, "lacrime": 0.0}
var _braccia: ShaderMaterial
var _aperte := 0.0                       # quante braccia …
var _aperte_a := 0.0
var _colpo := 0.0                        # … e quanto sono chinate in avanti
var _bocca := 0.0
var _bocca_a := 0.0
var _avanti := 0.0                       # quanto si sporge sul foglio
var _avanti_a := 0.0
var urla := 0.0                          # 0…1: le tre cose che fa con tutto il corpo (le muovono i tween)
var tira := 0.0
var morde := 0.0
var occhiata := 0.0                      # gli occhi, nel buio della conta
var _lume_volto: OmniLight3D             # una luce da sotto il mento: senza, da lontano, la faccia si perde fra le braccia rosse
var cala := 0.0                          # 0…1: mentre è buio si abbassa, e la faccia arriva all'altezza di chi guarda (anche di chi gli combatte sotto)
var _testa_b := -1                       # l'osso della testa
var _storce := 3.0                       # fra quanto gli si storce il collo
var _storta := Vector3.ZERO
var _storta_t := 0.0
var _sporge := 0.0                       # quanto è chino adesso, tutto compreso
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
	if figura.scheletro != null:
		_testa_b = figura.scheletro.find_bone("head")
	if opz.get("quieto", false):          # il quarto dei quattro, al tramonto (apparizioni.gd): solo la figura
		_lume(Vector3(-17, 29.0, 25.0), Color(1.0, 0.86, 0.70), 9.0, 62.0)
		_giu = FUORI[0]
		_giu_a = _giu
		return
	# la prossima luna, timbrata
	var l := _aureola(self, Vector3(0, 27.0, -36.0), 128.0, {"tipo": 3, "colore": Color(0.66, 0.60, 0.48), "colore_b": Color(0.50, 0.012, 0.010), "forza": 0.92, "quadretti": 170.0, "preme": 0.0})
	_luna = l.material_override
	_luna_n = l
	_apri_braccia()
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
	_carte = di_carta(figura, 0.13, func() -> ShaderMaterial: return _materia("esa_carta", {}))
	for m in _carte:
		m.set_shader_parameter("chiaro", 0.10)
	for n in figura.find_children("*", "MeshInstance3D", true, false):
		(n as MeshInstance3D).lod_bias = 3.0
		(n as MeshInstance3D).extra_cull_margin = 4.0
	_viso(false)


## Rifà di carta una figura qualsiasi: serve a lui e ai doppi (figure_esattori.gd). `nuova` dà ogni volta una materia `esa_carta`; rende l'elenco di quelle usate.
static func di_carta(chi: Node3D, quadretti: float, nuova: Callable) -> Array[ShaderMaterial]:
	var usate: Array[ShaderMaterial] = []
	for n in chi.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null or mi.mesh.get_surface_count() == 0:
			continue
		var nome := String(mi.name)
		var m: ShaderMaterial = nuova.call()
		m.set_shader_parameter("quadro", quadretti)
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
		usate.append(m)
	return usate


func _viso(si: bool) -> void:
	for n in figura.find_children("*", "MeshInstance3D", true, false):
		if n.has_meta("viso"):
			(n as Node3D).visible = si


# ------------------------------------------------------------------ che cosa gli manca ancora
## A che punto è: 0 la mano, 1 il volto, 2 il nome, 3 la parola, 4 l'ultima riga (è chino sul foglio, a bocca aperta).
func fase(n: int, subito := false) -> void:
	stadio = clampi(n, 0, 4)
	_giu_a = FUORI[stadio]
	_voluti = {"volto": 1.0 if stadio >= 1 else 0.0, "scritto": [0.08, 0.25, 0.95, 1.0, 1.0][stadio], "arde": [0.0, 0.0, 0.0, 0.45, 0.50][stadio], "preso": [0.0, 0.40, 0.80, 1.0, 1.0][stadio],
			"cucita": 1.0 if stadio >= 1 else 0.0, "lacrime": [0.0, 0.35, 0.70, 1.0, 1.0][stadio]}
	_aperte_a = BRACCIA[stadio]
	_bocca_a = [0.0, 0.0, 0.0, 0.22, 0.85][stadio]
	_avanti_a = [0.0, 0.0, 0.0, 0.10, 0.66][stadio]
	_preme_a = 1.0 if stadio >= 3 else 0.0
	_viso(stadio >= 1)
	if subito:
		_giu = _giu_a
		_valori = _voluti.duplicate()
		_luna_su = LUNA[stadio][0]
		_luna_forza = LUNA[stadio][1]
		_preme = _preme_a
		_aperte = _aperte_a
		_bocca = _bocca_a
		_avanti = _avanti_a
	else:
		_scossa = 1.0


## Si china fino a mettere la faccia davanti a chi risponde.
func inginocchia(si: bool) -> void:
	_in_ginocchio_a = 1.0 if si else 0.0
	if si:
		_nome_gesto = ""
		_avanti_a = 0.0
		_bocca_a = 0.0


## Nel mondo: [occhio destro, occhio sinistro]. Li cerca il velo della conta, per lasciarli accesi.
func dove_sono_gli_occhi() -> Array:
	if _testa_b < 0 or figura == null or not figura.is_inside_tree():
		return []
	var q := figura.scheletro.global_transform * figura.scheletro.get_bone_global_pose(_testa_b)
	return [q * Vector3(0.034, 0.075, 0.10), q * Vector3(-0.034, 0.075, 0.10)]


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
	if _braccia != null:
		_braccia.set_shader_parameter("cadono", k)          # a ogni «No» gliene cade qualcuna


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
	_voluti = {"volto": 0.0, "scritto": 0.0, "arde": 0.0, "preso": 0.0, "cucita": 0.0, "lacrime": 0.0}
	_aperte_a = 0.0
	get_tree().create_timer(secondi * 0.3).timeout.connect(func() -> void:
		if is_inside_tree():
			_viso(false))


# ------------------------------------------------------------------ le braccia di chi ha firmato
func _apri_braccia() -> void:
	var posti: Array[Transform3D] = []
	var num: Array[Color] = []
	var dado := RandomNumberGenerator.new()
	dado.seed = 1000
	for i in range(QUANTE_BRACCIA):
		posti.append(Transform3D.IDENTITY)
		num.append(Color((i + 0.5) / QUANTE_BRACCIA, fposmod(i * 0.618 + 0.13, 1.0), dado.randf(), dado.randf()))
	_braccia = _materia("esa_braccia", {})
	var b := _tante(SaleEsattori.forma_tegata("mano_affiora"), _braccia, _corpo, posti, num)
	b.custom_aabb = AABB(Vector3(-34, -8, -30), Vector3(68, 66, 70))


func chiudi_braccia(quante: float) -> void:
	_aperte_a = quante


## La faccia si deve leggere sempre, anche dal fondo del foglio: la luce la segue, e cresce quando urla o tira il fiato.
func _illumina(dt: float) -> void:
	var o := dove_sono_gli_occhi()
	if o.size() != 2:
		return
	if _lume_volto == null:
		_lume_volto = OmniLight3D.new()
		_lume_volto.light_color = Color(1.0, 0.87, 0.72)
		_lume_volto.omni_range = 10.0
		_lume_volto.omni_attenuation = 1.2
		_lume_volto.light_specular = 0.0
		_lume_volto.light_energy = 0.0
		add_child(_lume_volto)
	_lume_volto.global_position = ((o[0] as Vector3) + (o[1] as Vector3)) * 0.5 + Vector3(0, -2.6, -3.6)
	_lume_volto.light_energy = move_toward(_lume_volto.light_energy, float([0.0, 1.0, 1.4, 1.8, 3.0][stadio]) + 2.4 * maxf(urla, tira), dt * 6.0)
	_lume_volto.visible = _lume_volto.light_energy > 0.01


# ------------------------------------------------------------------ quello che fa con tutto il corpo
## Un urlo: la bocca si strappa, si sporge sul foglio, e fra `ms` millisecondi è al massimo.
func grida(ms: float) -> void:
	_nome_gesto = ""
	var tw := create_tween().set_ignore_time_scale(true)
	tw.tween_property(self, "urla", 1.0, ms / 1000.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_interval(0.75)
	tw.tween_property(self, "urla", 0.0, 1.3).set_trans(Tween.TRANS_SINE)
	parla(ms / 1000.0 + 1.5)


## Il respiro: si tira indietro, spalanca le braccia, e aspira. Poi `chiudi`: cala sul foglio e morde.
func aspira(ms: float) -> void:
	var tw := create_tween().set_ignore_time_scale(true)
	tw.tween_property(self, "tira", 1.0, ms / 1000.0).set_trans(Tween.TRANS_SINE)
	tw.tween_property(self, "tira", 0.0, 0.9).set_trans(Tween.TRANS_SINE)


func chiudi(ms: float) -> void:
	var tw := create_tween().set_ignore_time_scale(true)
	tw.tween_interval(maxf(0.0, ms / 1000.0 - 0.26))
	tw.tween_property(self, "morde", 1.0, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_interval(0.35)
	tw.tween_property(self, "morde", 0.0, 1.1).set_trans(Tween.TRANS_SINE)


## Le braccia della schiena si chinano tutte insieme, e calano.
func mille(ms: float) -> void:
	var tw := create_tween().set_ignore_time_scale(true)
	tw.tween_property(self, "_colpo", 0.35, ms / 1000.0 * 0.55).set_trans(Tween.TRANS_SINE)
	tw.tween_property(self, "_colpo", 1.0, ms / 1000.0 * 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "_colpo", 0.0, 0.8).set_trans(Tween.TRANS_SINE)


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
	var ogni: float = SCATTI[stadio]                      # a fotogrammi, come un pupazzo: si ferma, è già altrove
	_storci(dt)
	var guardia: String = figura._guardia()
	if not ap.has_animation(guardia):
		guardia = "fermo"
	if _nome_gesto != "":
		_t_gesto += dt / maxf(Engine.time_scale, 0.05)          # il colpo cade quando dice il server, anche se l'immagine si è fermata un istante su un colpo nostro
		var i := _istante()
		if i >= _lunga - 0.02:
			_nome_gesto = ""
		else:
			if ap.current_animation != _nome_gesto:
				ap.play(_nome_gesto, 0.0)
			ap.seek(floorf(i * ogni * 1.6) / (ogni * 1.6) if ogni > 0.0 and absf(_t_gesto - _dura) > 0.12 else i, true)
			_piega_collo()
			return
	if ap.current_animation != guardia:
		ap.play(guardia, 0.0)
	ap.seek(fposmod(floorf(_posa_t * ogni) / ogni if ogni > 0.0 else _posa_t, ap.get_animation(guardia).length), true)
	_piega_collo()


## Ogni tanto il collo gli si storce, tutto d'un colpo, e resta così un momento. Mentre urla la testa trema.
func _storci(dt: float) -> void:
	_storce -= dt
	_storta_t = maxf(0.0, _storta_t - dt)
	if _storce <= 0.0 and stadio >= 1:
		_storce = randf_range(1.6, 5.5) / (1.0 + 0.35 * stadio)
		_storta_t = randf_range(0.16, 0.9)
		_storta = Vector3(randf_range(-0.25, 0.35), randf_range(-0.5, 0.5), (1.0 if randf() < 0.5 else -1.0) * randf_range(0.35, 0.85))


func _piega_collo() -> void:
	if _testa_b < 0:
		return
	var v := (_storta if _storta_t > 0.0 else Vector3.ZERO) + Vector3(-0.80 * _sporge, 0, 0)          # chinato guarda chi ha davanti, non il pavimento
	if urla > 0.05:
		v += Vector3(-0.35 * urla + 0.10 * sin(_t * 47.0), 0.12 * sin(_t * 61.0), 0.16 * sin(_t * 53.0)) * urla
	if v == Vector3.ZERO:
		return
	var sk := figura.scheletro
	sk.set_bone_pose_rotation(_testa_b, sk.get_bone_pose_rotation(_testa_b) * Quaternion.from_euler(v))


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
	_aperte = move_toward(_aperte, _aperte_a, dt * 0.22)
	_bocca = move_toward(_bocca, _bocca_a, dt * 0.8)
	_avanti = lerpf(_avanti, _avanti_a, 1.0 - exp(-dt * 0.8))
	var apre := maxf(_bocca + (0.18 * maxf(0.0, sin(_t * 11.0)) if _parla > 0.0 and stadio >= 1 else 0.0), maxf(urla * 1.7, tira * 1.9)) * (1.0 - smoothstep(0.75, 1.0, morde))
	for m in _carte:
		for k in _valori:
			m.set_shader_parameter(k, _valori[k])
		m.set_shader_parameter("bocca", apre * float(_valori.cucita))
		m.set_shader_parameter("occhiata", occhiata)
	if _braccia != null:
		_braccia.set_shader_parameter("quante", _aperte)
		_braccia.set_shader_parameter("preso", _valori.preso)
		_braccia.set_shader_parameter("colpo", maxf(_colpo, morde * 0.22))          # (di più gli coprirebbero la faccia)
		_braccia.set_shader_parameter("apre", maxf(tira, urla))
	_posa(dt)
	if _corpo != null:
		var g := smoothstep(0.0, 1.0, _in_ginocchio)
		_corpo.position = Vector3(0.10 * sin(_t * 31.0) * _scossa, lerpf(_giu + 0.30 * sin(_t * 0.7), -19.5, g), -1.0 * g)
		_corpo.rotation = Vector3(0.30 * g + 0.012 * sin(_t * 0.5), 0.05 * sin(_t * 0.23) * (1.0 - g), 0.012 * sin(_t * 0.37))
		# sporgersi: gira attorno ai piedi, e la faccia arriva sopra il foglio
		var a := clampf(maxf(_avanti, urla * 0.70) - tira * 0.20 - morde * 0.12, 0.0, 1.0) * (1.0 - g)
		_corpo.position.y -= maxf(0.0, _giu + 18.5) * smoothstep(0.0, 1.0, cala) * (1.0 - a)
		_sporge = a
		_corpo.rotation.x += 0.88 * a
		_corpo.position.y -= 5.0 * a + 10.0 * morde          # il morso: non si sporge di più, ci sbatte la faccia
		_illumina(dt)
		if urla > 0.0:
			_corpo.position.x += 0.22 * urla * sin(_t * 71.0)
