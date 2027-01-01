class_name SuoniCreature
extends Node
## Le voci delle creature, i passi, gli oggetti: quello che si sente oltre ai colpi (che sono di suoni_lotta.gd).
## I suoni sono in res://suoni/creature, fatti da tools/suoni/creature.py; qui si decide quali, dove, quando e quanto forte.
## Le regole: la voce sta **sotto** ai colpi; in un branco non gridano tutti insieme (i posti e i tempi sono contati qui sotto); ognuno ha
## la sua voce, più grave se è grosso; lontano si sente appena; chi muore grida quando cade (Entita._giu), non quando arriva il pacchetto.

static var io: SuoniCreature = null       # per chi non conosce il gioco (entita.gd)

var gioco

## Che voce ha un mostro: dal `model` di MOBS; sotto, i tipi che si vedono diversi (mostri.gd). [voce, intonazione]; "" = tace.
const VOCE := {"wolf": ["lupo", 1.0], "boar": ["cinghiale", 1.0], "bear": ["orso", 1.0], "tiger": ["tigre", 1.0], "monkey": ["scimmia", 1.0], "serpe": ["serpe", 1.0], "fungo": ["fungo", 1.0],
	"bandit": ["uomo", 1.0], "bandit_archer": ["uomo", 1.06], "terracotta": ["pietra", 1.0], "custode": ["pietra", 1.0], "general": ["armatura", 1.0], "lantern": ["lanterna", 1.0],
	"shade": ["spirito", 1.0], "arma_errante": ["arma", 1.0], "obelisk": ["obelisco", 1.0], "dummy": ["", 1.0]}
const VOCE_DI := {
	"volpe_lumi": ["lupo", 1.3], "volpe_luna": ["lupo", 1.26], "sciacallo_dune": ["lupo", 1.18], "lupo_anziano": ["lupo", 0.92], "segugio_cenere": ["lupo", 0.94], "cane_brace": ["lupo", 0.92],
	"vegliardo_nevi": ["orso", 1.06], "leone_giada": ["tigre", 0.94], "scimmia_urlatrice": ["scimmia", 0.88],
	"servo_senza_nome": ["morto", 1.0], "pellegrino_cenere": ["morto", 1.1], "officiante_cieco": ["morto", 1.06], "avaro_cripta": ["morto", 1.05], "novizio_sommerso": ["uomo", 1.08], "guardia_portali": ["uomo", 0.95],
	"cavaliere_giuramento": ["armatura", 1.0], "giurato_caduto": ["armatura", 1.0], "armigero_trono": ["armatura", 1.05], "lanciere_bronzo": ["armatura", 1.06], "sentinella_cripta": ["armatura", 1.0], "martellatore_bronzo": ["armatura", 0.95],
	"spirito_canna": ["spirito", 1.16], "eco_spirito": ["spirito", 1.1], "mantice_forgia": ["armatura", 0.8], "fiore_luna": ["spirito", 1.1], "re_miraggio": ["pietra", 1.1], "yan_fornace": ["pietra", 1.0],
}
## I boss hanno voci loro (`boss_<questa>_entra`, `_lancia`, `_furia`, `_muore`); quando colpiscono e quando sono colpiti usano quelle di sopra.
const BOSS := {"generale": "armatura", "colui_che_sedeva": "armatura", "re_miraggio": "pietra", "custode_insonne": "pietra", "yan_fornace": "pietra", "colosso_ardente": "pietra", "dormiente_lago": "pietra", "madre_canne": "bestia",
	"dama_luna": "spirito"}
const FURIA_SOTTO := {"custode_insonne": 0.3}      # chi va in furia senza che il messaggio `boss` lo dica: sotto questa parte di vita

## Quanto forte (dB) e per quanti millisecondi poi quella creatura tace.
const VOLUME := {"avvisa": -2.0, "attacca": -4.0, "colpito": -4.0, "muore": -1.0}
const RIPOSO := {"avvisa": 1600, "attacca": 2600, "colpito": 1500, "muore": 0}
const LONTANO := 32.0            # oltre questi metri un mostro qualunque non si sente
const FINESTRA := 1500           # in tanti millisecondi…
const INSIEME := 3               # …non più di tante voci
const CALMA := 5000              # dopo quanto che non insegue nessuno un mostro può «accorgersi» di nuovo

## Che cosa si calpesta: dai materiali del terreno (TerraLontana.STRATI) e dai motivi dei pavimenti delle Prove (Cripta.ALI_TEMI).
const SUOLO := {"t0": "erba", "t1": "erba", "t2": "erba", "m0": "erba", "m1": "erba", "t3": "sabbia", "m4": "sabbia", "t4": "terra", "m2": "terra", "m6": "terra", "m7": "terra",
	"t5": "pietra", "t7": "pietra", "m3": "pietra", "m5": "pietra", "t6": "neve"}
const PAVIMENTO := {3: "legno", 8: "erba", 10: "terra"}
const ZOCCOLO := {"erba": "terra", "terra": "terra", "sabbia": "neve", "neve": "neve", "pietra": "pietra", "legno": "pietra"}       # nell'acqua: il passo nell'acqua
const PASSI_VICINI := 13.0       # fin dove si sentono i passi degli altri giocatori
const GIGANTE := 1.9             # da questa taglia in su i passi di un mostro si sentono

var _stati := {}                 # id → { poi, visto, quieto, x, z, entrato, furia }
var _dette: Array[int] = []      # quando si sono sentite le ultime voci
var _avvisi: Array[int] = []     # e gli ultimi «si è accorto di te»
var _morti: Array[int] = []
var _giro := 0.0
var _cerchio := 0                # quando si è sentito l'ultimo avviso a terra
var _falcate := {}               # id → Falcata
var _borsa := {}                 # la borsa di prima, per vedere che cosa è cambiato


func _ready() -> void:
	io = self
	Rete.su("boss", _su_boss)
	Rete.su("smith_res", forgia)
	Rete.su("inv", _su_inv)


func _exit_tree() -> void:
	if io == self:
		io = null


func _process(dt: float) -> void:
	if gioco == null or gioco.me == null:
		return
	_passi(dt)
	_giro += dt
	if _giro >= 0.15:
		_giro = 0.0
		_guarda_attorno()


## I millisecondi del gioco (gesti.gd): nei filmati, dove un fotogramma dura mezzo secondo vero, i turni delle voci restano giusti.
static func _ora() -> int:
	return int(Gesti.ora())


# ------------------------------------------------------------------ le voci
## [voce, intonazione] di un mostro: la figura, la taglia, e un poco del suo.
static func voce_di(e: Entita) -> Array:
	var ty := String(e.info.get("ty", ""))
	var d: Dictionary = Dati.MOBS.get(ty, {})
	var v: Array = VOCE_DI.get(ty, VOCE.get(String(d.get("model", "")), ["", 1.0]))
	var suo := 0.95 + 0.10 * fposmod(e.id * 0.618, 1.0)
	return [v[0], clampf(float(v[1]) * suo * pow(maxf(float(d.get("scale", 1.0)), 0.4), -0.45), 0.6, 1.5)]


func _stato(e: Entita) -> Dictionary:
	if not _stati.has(e.id):
		_stati[e.id] = {"poi": 0, "visto": -CALMA, "quieto": true, "x": e.x, "z": e.z, "entrato": -100000, "furia": false}
	return _stati[e.id]


## Una creatura si fa sentire, se è il suo turno. `piano` = dB in più o in meno.
func _grida(e: Entita, momento: String, piano := 0.0) -> void:
	var ora := _ora()
	var s := _stato(e)
	if ora < int(s.poi) or e.global_position.distance_to(gioco.me.global_position) > LONTANO:
		return
	if _quante(_dette, ora, FINESTRA) >= INSIEME:
		return
	var v := voce_di(e)
	var nome := "%s_%s" % [v[0], momento]
	if not Suoni.ha(nome):
		return
	_dette.append(ora)
	s.poi = ora + int(RIPOSO[momento]) + randi() % 700
	Suoni.qui(nome, e.testa(), float(VOLUME[momento]) + piano, v[1], 0)


## Quante di queste ore sono negli ultimi `ms` (le più vecchie si buttano).
static func _quante(ore: Array[int], adesso: int, ms: int) -> int:
	while not ore.is_empty() and adesso - ore[0] > ms:
		ore.pop_front()
	return ore.size()


## Un mostro sferra il suo colpo: a volte ci mette la voce (più spesso se il colpo è per noi).
func attacca(chi: Entita, su: Entita) -> void:
	if chi.tipo != "m":
		return
	var s := _stato(chi)
	s.quieto = false
	s.visto = _ora()
	if randf() < (0.5 if su == gioco.me else 0.22):
		_grida(chi, "attacca", 0.0 if su == gioco.me else -5.0)


## Un mostro prende un colpo e resta in piedi.
func colpito(chi: Entita, critico: bool, mio: bool) -> void:
	if chi.tipo == "m" and not chi.morto and randf() < (0.85 if critico else 0.4 if mio else 0.12):
		_grida(chi, "colpito", (1.0 if critico else 0.0) if mio else -5.0)


## Chi cade, nell'istante in cui cade.
func cade(chi: Entita) -> void:
	if gioco == null or gioco.me == null or chi == gioco.me or not chi.is_inside_tree():
		return
	var ora := _ora()
	if chi.tipo == "p":
		Suoni.qui("uomo_muore", chi.testa(), -3.0, _da_persona(chi), 0)
		return
	if chi.tipo != "m":
		return
	var boss := String(BOSS.get(String(chi.info.get("ty", "")), ""))
	if boss != "":
		Suoni.qui("boss_%s_muore" % boss, chi.petto(), 0.0, 1.0, 3)
		if Mostri.GIGANTI.has(String(chi.info.get("ty", ""))) and chi.corpo is Personaggio and (chi.corpo as Personaggio).cavo != "":      # (la Madre delle Canne non va in pezzi: cade) sotto alla sua voce, un gigante si sente crollare: due schianti gravi, il corpo e poi quello che si stacca
			var crolla := (chi.corpo as Personaggio).cavo + "_rompe"
			Suoni.qui(crolla, chi.petto(), 0.0, 0.62, 3)
			get_tree().create_timer(0.55).timeout.connect(Suoni.qui.bind(crolla, chi.petto(), -4.0, 0.80, 1))
		return
	var gia := _quante(_morti, ora, 260)         # dieci lupi presi dalla stessa tecnica: gridano in tre, uno dopo l'altro più piano
	if gia >= 3:
		return
	var v := voce_di(chi)
	var vuoto := (chi.corpo as Personaggio).cavo if chi.corpo is Personaggio else ""
	if vuoto != "":                              # un guerriero vuoto non grida: si spacca (cocci.gd)
		_morti.append(ora)
		Suoni.qui(vuoto + "_rompe", chi.petto(), -1.0 - 3.0 * gia, randf_range(0.94, 1.06) / sqrt(maxf(1.0, chi.corpo.scale.y)), 1)
	elif Suoni.ha("%s_muore" % v[0]):
		_morti.append(ora)
		Suoni.qui("%s_muore" % v[0], chi.petto(), float(VOLUME.muore) - 3.0 * gia, v[1] * (1.0 + 0.05 * gia), 1 if v[0] == "obelisco" else 0)


## Una persona che gioca: la voce è una sola, più alta per le donne.
static func _da_persona(e: Entita) -> float:
	return (1.34 if String(e.info.get("sx", "m")) == "f" else 1.0) * (0.97 + 0.06 * fposmod(e.id * 0.618, 1.0))


## Cade chi gioca.
func cado() -> void:
	Suoni.addosso("morte", -2.0, 1.0, 3)
	Suoni.addosso("uomo_muore", -4.0, _da_persona(gioco.me), 3)


## Chi si accorge di noi: il server non lo dice, ma un mostro che vaga cammina piano, e chi ci ha visto ci viene addosso di corsa.
func _guarda_attorno() -> void:
	var me: Entita = gioco.me
	var ora := _ora()
	for e: Entita in gioco.ents.values():
		if e.tipo != "m" or e.morto or e.corpo == null:
			continue
		var s := _stato(e)
		var mosso := Vector2(e.x - float(s.x), e.z - float(s.z))
		s.x = e.x
		s.z = e.z
		var via := Vector2(me.x - e.x, me.z - e.z)
		var dist := via.length()
		if dist > 45.0:
			continue
		var d: Dictionary = Dati.MOBS.get(String(e.info.get("ty", "")), {})
		var corre := e.velocita > 0.6 * float(d.get("speed", 5.0)) and mosso.length() > 0.05
		if corre and not me.morto and dist < float(d.get("aggro", 0)) + 12.0 and mosso.normalized().dot(via / maxf(dist, 0.1)) > 0.8:
			if s.quieto:
				_si_accorge(e, s, ora)
			s.quieto = false
			s.visto = ora
		elif ora - int(s.visto) > CALMA:
			s.quieto = true
		var ty := String(e.info.get("ty", ""))
		if FURIA_SOTTO.has(ty) and not s.furia and e.hp / e.mhp < float(FURIA_SOTTO[ty]):
			_furia(e, s)
	if _stati.size() > 120:
		for id in _stati.keys():
			if not gioco.ents.has(id):
				_stati.erase(id)


func _si_accorge(e: Entita, s: Dictionary, ora: int) -> void:
	if BOSS.has(String(e.info.get("ty", ""))):
		_entra(e, s, ora)
	elif _quante(_avvisi, ora, 2600) < 2 and (_avvisi.is_empty() or ora - _avvisi[-1] > 380):       # il capobranco, e al più un altro
		_avvisi.append(ora)
		_grida(e, "avvisa")


# ------------------------------------------------------------------ i boss
## Il ruggito di quando entra in scena: una volta per scontro.
func _entra(e: Entita, s: Dictionary, ora: int) -> void:
	if ora - int(s.entrato) > 90000:
		Suoni.qui("boss_%s_entra" % BOSS[String(e.info.ty)], e.petto(), 0.0, 1.0, 3)
		s.poi = ora + 3000
	s.entrato = ora


func _furia(e: Entita, s: Dictionary) -> void:
	s.furia = true
	s.poi = _ora() + 2600
	Suoni.qui("boss_%s_furia" % BOSS[String(e.info.ty)], e.petto(), 1.0, 1.0, 3)
	var pietre := SegnoTerra.di(e.corpo)
	if pietre != null:
		pietre.furia()


func _su_boss(m: Dictionary) -> void:
	var e: Entita = gioco._ent(m.get("id")) if gioco != null else null
	if e == null or e.morto or not BOSS.has(String(e.info.get("ty", ""))):
		return
	var s := _stato(e)
	_entra(e, s, _ora())
	if int(m.get("fu", 0)) == 1 and not s.furia:
		_furia(e, s)
	elif int(m.get("fu", 0)) == 0:
		s.furia = false


## Un nemico comincia un lancio: i boss con la loro voce, gli altri con quella di chi si accorge.
func lancio(e: Entita) -> void:
	var s := _stato(e)
	var boss := String(BOSS.get(String(e.info.get("ty", "")), ""))
	if boss != "":
		s.poi = _ora() + 1500
		Suoni.qui("boss_%s_lancia" % boss, e.petto(), 0.0, 1.0, 3)
	else:
		s.poi = 0
		_grida(e, "avvisa", 1.0)


## Un obelisco (o un boss) chiama rinforzi.
func evoca(e: Entita) -> void:
	var boss := String(BOSS.get(String(e.info.get("ty", "")), ""))
	Suoni.qui("boss_%s_lancia" % boss if boss != "" else "obelisco_avvisa", e.petto(), 0.0, 1.0, 3 if boss != "" else 1)


## Un cerchio a terra: «togliti di lì». Quelli delle trappole (nelle Prove scattano di continuo) si sentono solo da vicino, e poco.
func avviso(punto: Vector3, raggio: float, trappola: bool) -> void:
	var ora := _ora()
	if ora - _cerchio < 240:
		return
	var fuori: float = Vector2(punto.x - gioco.me.x, punto.z - gioco.me.z).length() - raggio
	if trappola and fuori > 5.0:
		return
	_cerchio = ora
	Suoni.qui("avviso", punto, -10.0 if trappola else (0.0 if fuori < 1.5 else -5.0), 1.18 if trappola else clampf(1.12 - raggio * 0.015, 0.85, 1.1), 0 if trappola else 2)


# ------------------------------------------------------------------ i passi
## Un piede (o uno zoccolo) che tocca terra. Lo dice l'animazione: il rumore cade quando il piede si posa, a qualunque andatura. Quanto in
## alto arriva e dove si ferma ogni piede lo si impara guardandolo.
class Falcata:
	var figura: Personaggio = null
	var ossa: Array[int] = []
	var alto: Array[float] = []
	var basso: Array[float] = []
	var su: Array[bool] = []

	func guarda(f: Personaggio) -> void:
		figura = f
		ossa.clear()
		alto.clear()
		basso.clear()
		su.clear()
		if f == null or f.scheletro == null:
			return
		for nomi: Array in [["foot_L", "LeftFoot", "piede_aL", "paw_fL"], ["foot_R", "RightFoot", "piede_aR", "paw_fR"], ["piede_pL", "paw_bL"], ["piede_pR", "paw_bR"]]:
			for nome: String in nomi:
				var i := Destrieri.osso(f.scheletro, nome)
				if i >= 0:
					ossa.append(i)
					alto.append(-INF)
					basso.append(INF)
					su.append(false)
					break

	## Quanti piedi si sono posati in questo fotogramma.
	func posati(terra: float, dt: float) -> int:
		var quanti := 0
		var sk := figura.scheletro
		for k in range(ossa.size()):
			var h := (sk.global_transform * sk.get_bone_global_pose(ossa[k]).origin).y - terra
			basso[k] = minf(h, basso[k] + dt * 0.10)
			alto[k] = maxf(h, alto[k] - dt * 0.35)
			var corsa := alto[k] - basso[k]
			if corsa < 0.05:
				continue
			if su[k] and h < basso[k] + corsa * 0.28:
				su[k] = false
				quanti += 1
			elif not su[k] and h > basso[k] + corsa * 0.55:
				su[k] = true
		return quanti


func _passi(dt: float) -> void:
	var me: Entita = gioco.me
	_segue(me, dt, 0.0)
	var altri := 0
	for e: Entita in gioco.ents.values():
		if e.morto or e.corpo == null or e.velocita < 1.0:
			continue
		var dist := Vector2(e.x - me.x, e.z - me.z).length()
		if e.tipo == "p" and dist < PASSI_VICINI and altri < 4:
			altri += 1
			_segue(e, dt, dist)
		elif e.tipo == "m" and dist < 45.0 and float(Dati.MOBS.get(String(e.info.get("ty", "")), {}).get("scale", 1.0)) >= GIGANTE:
			_segue(e, dt, dist)
	if _falcate.size() > 24:
		for id in _falcate.keys():
			if id != me.id and not gioco.ents.has(id):
				_falcate.erase(id)


func _segue(e: Entita, dt: float, dist: float) -> void:
	var figura: Personaggio = e.cavallo if e.cavallo != null else e.corpo
	var f: Falcata = _falcate.get_or_add(e.id, Falcata.new())
	if f.figura != figura:
		f.guarda(figura)
	if e.velocita < 1.0 or e.morto or figura == null or f.ossa.is_empty() or f.posati(e.global_position.y, dt) == 0:
		return
	if e.tipo == "m":
		if String(e.info.get("ty", "")) != "dama_luna":           # la Dama non tocca terra
			Suoni.qui("passo_gigante", e.global_position, -7.0, clampf(1.25 - 0.12 * float(Dati.MOBS[String(e.info.ty)].scale), 0.85, 1.1), 1)
		return
	var dove := suolo(e.x, e.z)
	var a_cavallo := e.cavallo != null
	var nome := "passo_" + dove if not a_cavallo or dove == "acqua" else "zoccolo_" + String(ZOCCOLO[dove])
	var piano := (-10.0 if a_cavallo else -12.0) - (4.0 if e.velocita < 3.0 else 0.0)
	if e == gioco.me:
		Suoni.addosso(nome, piano, 1.0, 0)
	else:
		Suoni.qui(nome, e.global_position, piano - 5.0, 1.0, 0)


## Su che cosa si cammina in quel punto.
func suolo(x: float, z: float) -> String:
	if gioco.cripta != null:
		var c: Cripta = gioco.cripta
		return PAVIMENTO.get(int(c._tema_ala(c._stanza_a(c._locale(x, z))).get("motivo", 0)), "pietra")
	var h := Dati.altezza_terreno(x, z)
	if Dati.altezza(x, z) > h + 0.02:
		return "legno"                                              # l'impalcato di un ponte
	var terra: TerraLontana = gioco.terra
	if terra != null:
		var acqua: Dictionary = terra.def.get("terreno", {})
		if acqua.has("acqua") and h < float(acqua.acqua):
			return "acqua"
		var pesi: Array = TerraLontana.pesi_di.get(terra.id, [])
		return "terra" if pesi.is_empty() else _strato(TerraLontana.STRATI.get(terra.id, TerraLontana.STRATI.arena), pesi[0], pesi[1], (x - float(terra.def.cx)) / float(pesi[2]), (z - float(terra.def.cz)) / float(pesi[2]))
	if h < -0.05:
		return "acqua"
	return _strato(TerraLontana.STRATI.arena, Dati.pesi_a, Dati.pesi_b, x / Dati.meta, z / Dati.meta)


## Il materiale che pesa di più in un punto (u, v da -1 a 1): `strati[0]` è il fondo, gli altri sette stanno nei canali delle due immagini.
static func _strato(strati: Array, a: Image, b: Image, u: float, v: float) -> String:
	var px := clampi(int((u * 0.5 + 0.5) * a.get_width()), 0, a.get_width() - 1)
	var py := clampi(int((v * 0.5 + 0.5) * a.get_height()), 0, a.get_height() - 1)
	var ca := a.get_pixel(px, py)
	var cb := b.get_pixel(px, py)
	var pesi := [ca.r, ca.g, ca.b, ca.a, cb.r, cb.g, cb.b]
	var meglio := 0
	var quanto := 1.0
	for q: float in pesi:
		quanto -= q
	for i in range(7):
		if pesi[i] > quanto:
			quanto = pesi[i]
			meglio = i + 1
	return SUOLO.get(String(strati[meglio]), "terra")


# ------------------------------------------------------------------ oggetti e gesti
## Una cosa raccolta: più è rara, più corde dell'arpa si accendono.
func raccolto(rarita: int) -> void:
	Suoni.suona("bottino_grado%d" % clampi(rarita, 0, 4), -5.0 if rarita < 3 else -3.0)


## Le monete di chi è caduto: il server le dà quando decide il colpo, ma la lama deve ancora arrivare e lui ancora cadere.
func monete() -> void:
	get_tree().create_timer(0.4).timeout.connect(Suoni.suona.bind("moneta", -8.0))


## La borsa è cambiata: si è bevuto qualcosa, o ci si è messi (tolti) un pezzo addosso.
func _su_inv(dopo: Dictionary) -> void:
	var prima := _borsa
	_borsa = dopo
	if prima.is_empty() or gioco == null or gioco.me == null:
		return
	var era: Dictionary = prima.get("eq", {})
	var adesso: Dictionary = dopo.eq
	for posto: String in adesso:
		var a: Variant = era.get(posto)
		var b: Variant = adesso[posto]
		if (a.id if a is Dictionary else "") != (b.id if b is Dictionary else ""):
			if b is Dictionary:
				Suoni.suona("equipaggia_arma" if posto == "weapon" else "equipaggia_veste", -3.0)
			else:
				Suoni.suona("equipaggia_veste", -7.0, 0.92)
			return
	if gioco.hud.finestre.negozio.visible:
		return                                                       # al mercante le pozioni si vendono, non si bevono
	for id in Dati.ITEMS:
		if String(Dati.ITEMS[id].get("type", "")) == "potion" and _quanti(prima, id) - _quanti(dopo, id) == 1:
			Suoni.suona("pozione", -4.0)
			return


static func _quanti(b: Dictionary, id: String) -> int:
	var n := 0
	for s in b.get("inv", []):
		if s is Dictionary and String(s.get("id", "")) == id:
			n += int(s.get("n", 1))
	return n


## Partire (e arrivare) per magia. Il proprio lo si sente addosso: chi viaggia si lascia indietro ogni suono posato nel mondo.
func viaggio(chi: Entita) -> void:
	if chi == gioco.me:
		Suoni.suona("viaggio", -5.0)
	else:
		Suoni.qui("viaggio", chi.petto(), -5.0, 0.8 if chi.tipo == "m" else 1.0, 2)


## Il responso del fabbro.
func forgia(m: Dictionary) -> void:
	if m.get("ok", false):
		Suoni.suona("forgia_riesce", -1.0)
	elif m.get("destroyed", false) or int(m.get("salvaged", 0)) == 1:
		Suoni.suona("forgia_rompe", -2.0 if m.get("destroyed", false) else -7.0, 1.0 if m.get("destroyed", false) else 1.2)
	else:
		Suoni.suona("forgia_fallisce", -2.0)
