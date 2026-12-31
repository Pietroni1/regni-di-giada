class_name Soglia
extends Node3D
## La soglia dei Regni: la scena notturna dietro l'accesso, la scelta e la creazione del personaggio. Qui stanno la visuale
## e le figure; il posto (terrazza, anello di luna, lago, monti, luci, riflessi) lo costruisce soglia_luogo.gd; pannelli e
## testi stanno in accesso.gd, che comanda questa scena.
##
## Coordinate locali: la terrazza è un disco di raggio 7,5 m col piano a quota 0 e il centro nell'origine; le figure guardano
## verso +Z (rotazione 0) e la visuale di scelta e creazione sta da quella parte; l'anello di luna è a −Z, alle loro spalle.
## Una figura è alta 2,35 m, gli occhi a 2,13.

signal toccata(indice: int)              # clic su una figura della schiera
signal varcata                           # la visuale ha attraversato l'anello (fine di `varca`)

const ORIGINE := Vector3(3000, 0, 0)     # lontano dal mondo: lì Dati.altezza vale 0, così fuochi ed effetti funzionano senza server
const ANELLO := Vector3(0, 6.6, -26)     # centro dell'anello di luna

## Le inquadrature: `mira` punto guardato, `dist` distanza, `alza` quota della visuale rispetto alla mira, `giro` angolo
## attorno alla mira (0 = da +Z), `fov` campo visivo verticale. Il soggetto sta al centro di ciò che i pannelli lasciano
## libero: `volta` dice quanta parte di quello spostamento si fa girando la visuale (si muovono con lui anche anello e luna,
## così all'accesso la testa resta dentro la luna) e quanta spostandola di lato (si muove solo chi è vicino).
const POSE := {
	"porta": {"mira": Vector3(0.0, 2.75, 0.0), "dist": 7.4, "alza": -1.0, "giro": 0.0, "fov": 46.0, "volta": 0.55},
	"schiera": {"mira": Vector3(0.0, 1.42, 0.4), "dist": 9.0, "alza": 0.55, "giro": 0.0, "fov": 33.0, "volta": 0.0},
	"figura": {"mira": Vector3(0.0, 1.15, 0.0), "dist": 6.6, "alza": 0.25, "giro": 0.0, "fov": 28.0, "volta": 0.0},
	"volto": {"mira": Vector3(0.0, 2.04, 0.0), "dist": 2.35, "alza": 0.04, "giro": 0.0, "fov": 20.0, "volta": 0.0},
}
const FASCIA := Vector2(0.03, 0.145)     # figura intera: quanto dello schermo resta sopra la sua cima e sotto i piedi (la barra del nome)
const PASSO := 1.6                       # distanza fra le figure della schiera
const RIPOSO := {"mietitore": "guardia", "ombra": "guardia"}      # come aspetta nella schiera chi non sta dritto
const SALUTO := {"lama": "grido_guerra", "ombra": "velo_ombra", "mietitore": "ali_corvo", "negromante": "aura_anime"}      # come si presenta chi è scelto

var cam: Camera3D
var luogo: SogliaLuogo
var figure: Array[Personaggio] = []      # la schiera (scelta del personaggio)
var modella_p: Personaggio = null        # la figura della creazione
var scelto := -1

var _posa := "porta"
var _da := {}                            # inquadratura di partenza e d'arrivo, e quanto manca
var _a := {}
var _ora := {}
var _t := 1.0
var _durata := 1.0
var _vicino := 0.0                       # creazione: 0 figura intera, 1 volto
var _vicino_voluto := 0.0
var _libero := Vector2(0.0, 1.0)         # parte dello schermo senza pannelli (da sinistra, 0-1): il soggetto sta al centro di quella
var _libero_ora := Vector2(0.0, 1.0)
var _puntatore := Vector2.ZERO           # -1…1: un filo di parallasse
var _giro_figura := 0.0
var _giro_voluto := 0.0
var _firma := ""
var _infos: Array = []
var _tempo := 0.0
var _alta := 2.6                         # cima della figura della creazione, con aureola e bastone (metri), e quella che si insegue
var _alta_ora := 2.6
var _testa_giu := 0.0                    # di quanto la testa sta più in basso di quando la figura è dritta (in guardia si china): la visuale del volto la segue
var _da_misurare := -1.0
var _varco := -1.0                       # 0-1 mentre si attraversa l'anello
var _varco_da := Transform3D.IDENTITY
var _sole: DirectionalLight3D = null     # il sole del gioco, spento finché si sta qui


static func crea() -> Soglia:
	var s := Soglia.new()
	s.name = "Soglia"
	s.position = ORIGINE
	return s


func _ready() -> void:
	RenderingServer.global_shader_parameter_set("notte", 1.0)
	RenderingServer.global_shader_parameter_set("bagnato", 0.0)
	Tenebra.buio = 1.0
	Personaggio.vento = Vector2(0.10, 0.16)          # una brezza dal lago: mantelli e capelli si muovono da fermi
	_sole = get_tree().current_scene.get_node_or_null("Sole") if get_tree().current_scene != null else null
	if _sole != null:
		_sole.visible = false
	luogo = SogliaLuogo.new()
	luogo.name = "Luogo"
	add_child(luogo)
	cam = Camera3D.new()
	cam.near = 0.08
	cam.far = 900.0
	cam.environment = luogo.ambiente()
	add_child(cam)
	cam.make_current()
	_ora = (POSE.porta as Dictionary).duplicate()
	_a = _ora.duplicate()
	_da = _ora.duplicate()
	# prima di entrare nell'account non si sa chi c'è: aspetta l'ultimo personaggio con cui si è giocato, la prima volta un
	# guerriero di quarto grado
	var chi: Dictionary = Impostazioni.ultimo
	if not Dati.CLASSES.has(String(chi.get("cls", ""))):
		chi = {"cls": "lama", "kd": "drago", "sx": "m", "asp": Aspetto.di_classe("lama", false)}
		chi.merge(vesti("lama", 4))
	schiera([chi], 0)
	luogo.regno(String(chi.get("kd", "")))
	_metti_visuale()
	Suoni.fondo("ambiente_soglia")                  # l'acqua comincia dietro il velo; il tema quando il velo si apre (principale.gd)


func _exit_tree() -> void:
	Personaggio.vento = Vector2.ZERO
	if _sole != null and is_instance_valid(_sole):
		_sole.visible = true


# ------------------------------------------------------------------ visuale
## Va a un'inquadratura: "porta" (accesso), "schiera" (scelta), "figura" o "volto" (creazione).
func posa(nome: String, durata := 1.8) -> void:
	_posa = nome
	_vicino_voluto = 1.0 if nome == "volto" else 0.0
	if nome in ["figura", "volto"] and durata <= 0.0:
		_vicino = _vicino_voluto
	_da = _ora.duplicate()
	_a = (POSE["figura" if nome == "volto" else nome] as Dictionary).duplicate()
	_inquadra()
	_durata = maxf(durata, 0.001)
	_t = 0.0 if durata > 0.0 else 1.0
	if durata <= 0.0:
		_ora = _a.duplicate()
	for p in figure:
		p.visible = nome in ["porta", "schiera"]
	if modella_p != null:
		modella_p.visible = nome in ["figura", "volto"]
	if nome == "porta":
		for i in range(figure.size()):
			figure[i].visible = i == maxi(scelto, 0)
	_disponi(durata <= 0.0)


## Quanta parte dello schermo coprono i pannelli a sinistra e a destra (0-1): il soggetto si sposta al centro del resto.
func margini(sinistra: float, destra: float) -> void:
	_libero = Vector2(clampf(sinistra, 0.0, 0.9), clampf(1.0 - destra, 0.1, 1.0))


## Rotella: avvicina o allontana fra figura intera e volto (creazione).
func avvicina(quanto: float) -> void:
	_vicino_voluto = clampf(_vicino_voluto + quanto, 0.0, 1.0)


## Trascinamento: gira la figura (radianti).
func gira(quanto: float) -> void:
	_giro_voluto += quanto


func giro(radianti: float) -> void:
	_giro_voluto = radianti


## Dove sta il puntatore (0-1 in larghezza e altezza): sposta appena la visuale.
func puntatore(p: Vector2) -> void:
	_puntatore = (p * 2.0 - Vector2.ONE).clamp(-Vector2.ONE, Vector2.ONE)


static func _dolce(t: float) -> float:
	return t * t * t * (t * (t * 6.0 - 15.0) + 10.0)


func _process(dt: float) -> void:
	_tempo += dt
	for p in figure:
		if p.visible:
			p.muovi(0.0, dt)
	if modella_p != null and modella_p.visible:
		modella_p.muovi(0.0, dt)
		if _vicino_voluto > 0.5 and modella_p._fine_gesto < Time.get_ticks_msec():
			modella_p._fine_gesto = -100000              # da vicino si guarda il volto: finito il gesto si raddrizza subito, non resta in guardia a testa bassa
		_testa_giu = lerpf(_testa_giu, _china(), minf(1.0, dt * 4.0))
		if _da_misurare >= 0.0:
			_da_misurare -= dt
			if _da_misurare < 0.0:
				_alta = _cima(modella_p)
	_giro_figura = lerp_angle(_giro_figura, _giro_voluto, minf(1.0, dt * 9.0))
	if modella_p != null:
		modella_p.rotation.y = _giro_figura
	for i in range(figure.size()):
		var voluto := _posto(i)
		figure[i].position = figure[i].position.lerp(voluto, minf(1.0, dt * 5.0))
	if scelto >= 0 and scelto < figure.size():
		luogo.piedi = figure[scelto].position
	if _varco >= 0.0:
		_attraversa(dt)
		luogo.segui(cam)
		return
	if _t < 1.0:
		_t = minf(1.0, _t + dt / _durata)
	_alta_ora = lerpf(_alta_ora, _alta, minf(1.0, dt * 4.0))
	_inquadra()
	var f := _dolce(_t)
	for k in _a:
		_ora[k] = lerp(_da[k], _a[k], f)
	_vicino = lerpf(_vicino, _vicino_voluto, minf(1.0, dt * 5.0))
	_libero_ora = _libero_ora.lerp(_libero, minf(1.0, dt * 4.0))
	_metti_visuale()
	luogo.segui(cam)


## Quanto la testa è scesa rispetto alla posa di riposo dello scheletro (0 quando sta dritta).
func _china() -> float:
	var s: Skeleton3D = modella_p.scheletro
	var i := s.find_bone("head") if s != null else -1
	if i < 0:
		return 0.0
	return minf(0.0, (s.global_transform * (s.get_bone_global_pose(i).origin - s.get_bone_global_rest(i).origin) - s.global_transform.origin).y + 0.04)


## La figura intera: dai piedi alla cima di ciò che porta, nella fascia che la barra del nome lascia libera.
func _inquadra() -> void:
	if not _posa in ["figura", "volto"]:
		return
	var alto := (_alta_ora + 0.11) / (1.0 - FASCIA.x - FASCIA.y)          # metri coperti dallo schermo in altezza
	_a.dist = alto / (2.0 * tan(deg_to_rad(float(_a.fov) * 0.5)))
	_a.mira = Vector3(0.0, alto * (0.5 - FASCIA.y) - 0.05, 0.0)


## La quota più alta della figura con vesti, aureola e arma in mano.
static func _cima(p: Personaggio) -> float:
	var su := 2.4
	for n in p.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh != null and mi.is_visible_in_tree() and not mi.top_level:
			var b := mi.global_transform * mi.get_aabb()
			su = maxf(su, b.end.y - p.global_position.y)
	return minf(su, 3.5)


func _metti_visuale() -> void:
	var o := _ora.duplicate()
	if _posa in ["figura", "volto"] and _vicino > 0.001:
		var v: Dictionary = POSE.volto
		var f := _dolce(_vicino)
		for k in o:
			o[k] = lerp(o[k], v[k], f)
		if modella_p != null:
			# il volto non sta sull'asse della figura: la mira segue la testa anche quando la si gira
			o.mira += Vector3(sin(_giro_figura), 0.0, cos(_giro_figura)) * 0.07 * f + Vector3(0.0, _testa_giu * f, 0.0)
	var respiro := Vector3(sin(_tempo * 0.31) * 0.05, sin(_tempo * 0.43) * 0.03, 0.0) * (1.0 - 0.8 * _vicino)
	var quota := 1.0 if _posa == "porta" else 0.35 * (1.0 - _vicino)
	var g := float(o.giro) - _puntatore.x * 0.035 * quota
	var dir := Basis(Vector3.UP, g)
	var mira: Vector3 = o.mira
	var pos := mira + dir * Vector3(0.0, float(o.alza) + _puntatore.y * 0.12 * quota, float(o.dist)) + respiro
	pos.y = maxf(pos.y, 0.35)
	cam.fov = float(o.fov)
	# il centro della parte libera dello schermo: la visuale si sposta di lato di quanto serve
	var schermo := get_viewport().get_visible_rect().size
	var mezza := float(o.dist) * tan(deg_to_rad(cam.fov * 0.5)) * schermo.x / maxf(1.0, schermo.y)
	var centro := (_libero_ora.x + _libero_ora.y) - 1.0
	var girando := centro * float(o.volta)
	var lato := dir * Vector3(-(centro - girando) * mezza, 0.0, 0.0)
	cam.position = pos + lato
	cam.look_at(global_position + mira + lato + respiro * 0.4)
	if absf(girando) > 0.0001:
		cam.rotate_y(atan(girando * mezza / float(o.dist)))


## La visuale vola nell'anello di luna; alla fine emette `varcata` (si entra nel mondo).
func varca() -> void:
	_varco = 0.0
	_varco_da = cam.transform
	Suoni.suona("varco")                             # culmina a 2,2 s, quando la visuale è dentro l'anello
	Suoni.musica("", 2.0)
	Suoni.fondo("vento", 3.0, -14.0)                 # dietro il velo resta un filo di vento, finché non c'è quello del mondo
	if scelto >= 0 and scelto < _infos.size() and _infos[scelto].has("id"):
		Impostazioni.ultimo = _infos[scelto]
		Impostazioni.salva()


func _attraversa(dt: float) -> void:
	_varco = minf(1.0, _varco + dt / 2.2)
	var f := _varco * _varco * (3.0 - 2.0 * _varco)
	var arrivo := ANELLO + Vector3(0, 0.6, -3.0)
	var su := sin(f * PI) * 1.2
	cam.position = _varco_da.origin.lerp(arrivo, f * f) + Vector3(0, su, 0)
	var avanti := Transform3D(Basis.IDENTITY, cam.position)
	cam.basis = Basis(_varco_da.basis.get_rotation_quaternion().slerp(avanti.basis.get_rotation_quaternion(), minf(1.0, f * 1.8)))
	cam.fov = lerpf(cam.fov, 74.0, f * 0.2)
	luogo.varco(_varco)
	if _varco >= 1.0:
		_varco = -1.0
		varcata.emit()


# ------------------------------------------------------------------ figure
## Le figure dei personaggi dell'account, una accanto all'altra col loro equipaggiamento (`infos`: le voci del messaggio
## `chars`). Con l'inquadratura "porta" se ne vede una sola, di spalle.
func schiera(infos: Array, quale := 0) -> void:
	for p in figure:
		p.queue_free()
	figure.clear()
	_infos = infos
	for info in infos:
		var p := Entita.figura_giocatore(info, true)
		add_child(p)
		figure.append(p)
	scelto = clampi(quale, 0, figure.size() - 1) if not figure.is_empty() else -1
	for i in range(figure.size()):
		figure[i].visible = _posa == "schiera" or (_posa == "porta" and i == maxi(scelto, 0))
	_disponi(true)


func scegli(i: int) -> void:
	if i < 0 or i >= figure.size():
		return
	var cambia := i != scelto
	scelto = i
	if cambia and _infos.size() > i:
		luogo.regno(String(_infos[i].get("kd", "")))
	_disponi(false)


func _posto(i: int) -> Vector3:
	if _posa == "porta":
		return Vector3(0, 0, 0.4)
	var n := figure.size()
	var x := (i - (n - 1) * 0.5) * PASSO
	return Vector3(x, 0, (1.25 if i == scelto else 0.0) - absf(x) * 0.12)


func _disponi(subito: bool) -> void:
	luogo.schiera(figure.size() if _posa == "schiera" else 0, scelto, subito)
	for i in range(figure.size()):
		var p := figure[i]
		# ognuno col suo livello di resa, cioè con la sua luce: chi è scelto si accende, gli altri restano alla luna
		_livello(p, SogliaLuogo.POSTI[i % SogliaLuogo.POSTI.size()] if _posa == "schiera" else 1)
		p.riposo(String(RIPOSO.get(String(_infos[i].get("cls", "")), "fermo")) if _posa == "schiera" and i < _infos.size() else "fermo")
		var verso := PI if _posa == "porta" else -_posto(i).x * 0.06
		if subito:
			p.position = _posto(i)
			p.rotation.y = verso
		elif absf(angle_difference(p.rotation.y, verso)) > 0.01:
			create_tween().tween_property(p, "rotation:y", p.rotation.y + angle_difference(p.rotation.y, verso), 0.9).set_trans(Tween.TRANS_SINE)


static func _livello(p: Personaggio, quale: int) -> void:
	for n in p.find_children("*", "VisualInstance3D", true, false):
		var v := n as VisualInstance3D
		if v.layers & (1 | SogliaLuogo.SCHIERA) != 0 and not v is Light3D:
			v.layers = quale


## La figura della creazione. `info` come nel messaggio `chars` (cls, kd, sx, asp e, per l'anteprima dei gradi, b/w/h):
## si ricostruisce se cambiano corpo o vesti, altrimenti si ritocca soltanto l'aspetto.
func modella(info: Dictionary) -> void:
	var firma := ""
	for k in ["cls", "kd", "sx", "b", "w", "h", "wu", "bu", "hu"]:
		firma += str(info.get(k)) + "|"
	if firma == _firma and modella_p != null:
		aspetto(info)
		return
	_firma = firma
	_da_misurare = 0.35                              # quando l'animazione è partita: a riposo il bastone sta più in alto
	luogo.carnagione(Aspetto.carnagione(info.get("asp", {})))
	var nuova := Entita.figura_giocatore(info, true)
	nuova.da_ritoccare = true
	add_child(nuova)
	nuova.rotation.y = _giro_figura
	if modella_p != null:
		luogo.soffio(Vector3(0, 1.1, 0), Dati.colore(Dati.KINGDOMS.get(String(info.get("kd", "")), {}).get("hex", 0xffffff)))
		modella_p.queue_free()
	modella_p = nuova
	modella_p.visible = _posa in ["figura", "volto"]


## Ritocca dal vivo capelli, pelle, volto e segni della figura della creazione.
func aspetto(info: Dictionary) -> void:
	if modella_p == null:
		return
	var asp: Dictionary = info.get("asp", {})
	luogo.carnagione(Aspetto.carnagione(asp))
	var regno := Dati.stoffa_regno(info.get("kd"))
	modella_p.metti_testa(Aspetto.stile(asp), Aspetto.tinta(asp), Color(0.15, 0.15, 0.2), regno)
	Aspetto.applica(modella_p, asp, String(info.get("sx", "m")) == "f")


func togli_modella() -> void:
	if modella_p != null:
		modella_p.queue_free()
	modella_p = null
	_firma = ""


## Un gesto della classe: "attacco" (quelli della sua arma, uno dopo l'altro) o "saluto" (come si presenta chi è appena stato scelto).
func gesto(nome := "attacco") -> void:
	var da_sola := _posa in ["figura", "volto"]
	var p: Personaggio = modella_p if da_sola else (figure[scelto] if scelto >= 0 and scelto < figure.size() else null)
	if p == null:
		return
	var suo := p.gesto_di(String(SALUTO.get(String(_infos[scelto].get("cls", "")), ""))) if not da_sola and scelto < _infos.size() else ""
	if nome != "attacco" and suo != "":
		p.fai(suo)
	else:
		p.attacca()


## I colori del regno scelto (stendardi, luce, pagoda che si accende). "" = nessuno.
func regno(id: String) -> void:
	luogo.regno(id)


## L'equipaggiamento di un grado (0-4) per l'anteprima: chiavi `b` (corazza) e `w` (arma della classe).
static func vesti(classe: String, grado: int) -> Dictionary:
	var tipo := String((Dati.CLASSES.get(classe, {}).get("weapons", ["sword"]) as Array)[0])
	var o := {"b": null, "w": String(Dati.CLASSES.get(classe, {}).get("startWeapon", ""))}
	if grado <= 0:
		return o
	for id in Dati.ITEMS:
		var v: Dictionary = Dati.ITEMS[id]
		if int(v.get("tier", 0)) != grado or v.has("boss"):
			continue
		if String(v.get("type", "")) == "body" and o.b == null:
			o.b = id
		elif String(v.get("type", "")) == "weapon" and String(v.get("wt", "")) == tipo and o.w == String(Dati.CLASSES[classe].startWeapon):
			o.w = id
	return o


# ------------------------------------------------------------------ dallo schermo alle figure
## Quale figura della schiera sta sotto quel punto dello schermo (-1 nessuna).
func figura_a(punto: Vector2) -> int:
	if _posa != "schiera":
		return -1
	var migliore := -1
	var vicino := 1e9
	for i in range(figure.size()):
		var piedi := cam.unproject_position(figure[i].global_position)
		var testa := cam.unproject_position(figure[i].global_position + Vector3(0, 2.4, 0))
		var alta := piedi.y - testa.y
		if punto.y < testa.y - alta * 0.05 or punto.y > piedi.y + alta * 0.05:
			continue
		var d := absf(punto.x - (piedi.x + testa.x) * 0.5)
		if d < alta * 0.22 and d < vicino:
			vicino = d
			migliore = i
	return migliore


## Il punto dello schermo sopra la testa di una figura della schiera (per le targhette).
func sopra(i: int) -> Vector2:
	return cam.unproject_position(figure[i].global_position + Vector3(0, 2.62, 0)) if i >= 0 and i < figure.size() else Vector2(-999, -999)
