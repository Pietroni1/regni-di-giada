class_name DragoFedele
extends Node3D
## Il drago di chi è arrivato in cima (livello 65: shared/ultimo.js, note/crescita.md). A ogni livello la carpa passa la porta, diventa drago e se ne va (salita.gd); l'ultima volta resta: piccolo e d'oro,
## gira piano sopra la testa, più in alto dei segni della Via, e non copre la schiena. Quando parte la Suprema lascia il suo posto e cala a spirale sul nemico (`scende`); poi torna.
## È lo stesso di Tecniche.Drago, che gira in tondo senza fine (`ciclo`).

const ORO := Color(1.0, 0.70, 0.20)
const CREMA := Color(1.0, 0.95, 0.78)
const SU := 0.62               # metri sopra la testa
const LARGO := 0.74            # raggio del giro
const VISTA := 46.0

var chi: Entita
var _d: Tecniche.Drago
var _m: ShaderMaterial
var _arriva := 1.0             # 1 lontano, in cielo … 0 al suo posto
var _via := 0.0                # secondi in cui è altrove: è sceso sul nemico
var _alto := -1.0
var _aspetta := 0.0            # secondi prima di mostrarsi: è ancora quello grande che scende (salita.gd)


## Lo mette (o lo toglie) secondo il livello. Lo chiama Entita ogni volta che arriva lo stato: chi sale davanti agli altri lo riceve in quel momento.
static func cura(e: Entita) -> void:
	var c_e := e.get_node_or_null("DragoFedele") as DragoFedele
	if e.lvl >= int(Dati.gioco.ULTIMO.lvl) and not e.morto and not Guardaroba.di(e.info).has("dr"):          # (chi gioca può nasconderlo: il Guardaroba)
		if c_e == null:
			var n := DragoFedele.new()
			n.name = "DragoFedele"
			n.chi = e
			e.add_child(n)
	elif c_e != null:
		c_e.queue_free()


## Chi sta salendo adesso al 65: il suo drago è ancora quello grande, e questo si vede fra `sec` secondi. (Lo stato può arrivare prima o dopo il messaggio: vale in tutti e due i casi.)
static func aspetta(e: Entita, sec: float) -> void:
	e.set_meta("drago_quando", Gesti.ora() + int(sec * 1000.0))
	var suo := e.get_node_or_null("DragoFedele") as DragoFedele
	if suo != null:
		suo._attendi(sec)


func _attendi(sec: float) -> void:
	_aspetta = sec
	_arriva = 0.30
	visible = false


func _ready() -> void:
	_m = Tecniche.mat(ORO, CREMA, 0.70, 1.35, 1.6, 0.66)
	_d = Tecniche._drago(_m, 0.125, 0.56, 0.035, 4.0)
	_d.ciclo = true
	_d.raggio = LARGO
	_d.alto = 0.0
	_d.durata = 5.2
	_d.t = randf() * 5.0
	add_child(_d)
	for q in _d.find_children("*", "GeometryInstance3D", true, false):
		(q as GeometryInstance3D).visibility_range_end = VISTA
	var fra := (int(chi.get_meta("drago_quando", 0)) - Gesti.ora()) / 1000.0
	if fra > 0.0:
		_attendi(fra)
	_posa(0.0)


func _process(dt: float) -> void:
	if chi == null or not is_instance_valid(chi):
		return
	_posa(dt)


func _posa(dt: float) -> void:
	if _aspetta > 0.0:
		_aspetta -= dt
		return
	_via = maxf(0.0, _via - dt)
	_arriva = move_toward(_arriva, 1.0 if _via > 0.6 else 0.0, dt * (4.0 if _via > 0.6 else 0.55))
	var su := chi.cima().y - chi.global_position.y + SU
	_alto = su if _alto < 0.0 else lerpf(_alto, su, 1.0 - exp(-dt * 7.0))          # sale e scende piano con chi monta in sella
	var k := _arriva * _arriva
	position.y = (_alto + 7.0 * k) / maxf(chi.scale.y, 0.1)
	scale = Vector3.ONE * (1.0 + 1.6 * k)
	visible = not chi.morto and _arriva < 0.98
	_m.set_shader_parameter("fase", lerpf(0.22, 1.0, smoothstep(0.35, 1.0, _arriva)))          # (a zero lo shader non lo disegna ancora)


## La Suprema di chi è in cima: il drago, grande, cala a spirale dal cielo e arriva dopo `ms`. A segno: lampo, scaglie, e la terra che si apre.
static func scende(fx: Effetti, da: Entita, dove: Vector3, ms: float) -> void:
	if da != null:
		var suo := da.get_node_or_null("DragoFedele") as DragoFedele
		if suo != null:
			suo._via = ms / 1000.0 + 1.5
	const CADE := 10.5
	var m := Tecniche.mat(ORO, CREMA, 0.66, 1.5, 1.8, 0.7)
	var d := Tecniche._drago(m, 0.62, 0.62, 0.16, 5.0)
	d.raggio = 4.4
	d.alto = -CADE                          # la strada di Drago.punto, percorsa in giù
	d.giri = 1.15
	d.durata = maxf(0.3, ms / 1000.0)
	fx.add_child(d)
	d.global_position = dove + Vector3(0, CADE + 0.7, 0)
	d.rotation.y = randf() * TAU
	fx._anima(m, ms / 1000.0 + 0.55, d)
	Suoni.qui("lotta/drago_ruggito", dove + Vector3(0, 4, 0), -3.0, 1.12, 3)
	fx._dopo(ms / 1000.0, _segno.bind(fx, dove))


static func _segno(fx: Effetti, dove: Vector3) -> void:
	var petto := dove + Vector3(0, 0.9, 0)
	fx.lampo(petto, Color(1.0, 0.84, 0.52), 8.0, 13.0, 0.7)
	fx.bagliore(petto, CREMA, 2.6, 0.22)
	fx.crepe(dove, ORO, 4.6, 2.4)
	fx.lastre(dove, 3.0, 7, 1.3, 0.9, ORO)
	fx.petali(petto, ORO, 34, 1.6, 1.8, -0.7, Vector2(0.13, 0.16), false, CREMA)          # le scaglie
	fx.scintille(petto, CREMA, 26, 9.0, 0.7, -9.0, 0.2)
	fx.schianto_polvere(dove, 3.4)
	fx.scuoti(0.7)
	Suoni.qui("lotta/scossa_3", dove, 0.0, 0.84, 3)
