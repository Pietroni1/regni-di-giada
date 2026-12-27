class_name Sbalzo
extends RefCounted
## Il colpo che uccide porta via il corpo. Quanto lontano, lo dicono la tecnica (un colpo base sposta, un finale scaraventa), chi colpisce e quanto pesa chi cade: un lupo vola, un orso si accascia,
## un boss resta dov'è. Ogni classe a modo suo: la Lama spinge avanti, la Montagna solleva, la falce porta di lato, i pugnali quasi niente (chi è colpito dall'Ombra crolla e basta).
##   Sbalzo.di(sk, s)      quanti metri vale quel colpo, per un uomo (gioco.gd lo segna su chi lo prende: `Entita.spinta`)
##   Sbalzo.lancia(e)      il volo, quando va giù (Entita._giu)
## È solo da vedere: il server i caduti li ha già tolti dal conto. I guerrieri vuoti vanno in cocci (cocci.gd), e i cocci volano con la stessa forza.

const RUOLO := {"accumulo": 1.7, "medio": 2.2, "potente": 3.6}
## Per classe (o Via): [quanto, di lato in radianti, quanto si alza]
const COME := {
	"lama": [1.0, 0.0, 1.0], "montagna": [1.15, 0.0, 1.9],
	"ombra": [0.35, 0.3, 0.5], "arco": [0.95, 0.0, 0.7],
	"mietitore": [1.05, 0.95, 0.9], "salasso": [0.9, 0.7, 0.8],
	"negromante": [0.6, 0.0, 1.3],
}


static func di(sk: Dictionary, s: Entita) -> Array:
	var chi := String(sk.get("cls", s.info.get("cls", "")))
	var via := String(sk.get("via", s.info.get("via", "")))
	var come: Array = COME.get(via, COME.get(chi, [0.7, 0.0, 1.0]))
	var forza := 1.2                                   # l'attacco normale
	if not sk.is_empty():
		forza = 4.8 if sk.get("sup", false) else 2.8 if sk.get("scatto", false) else float(RUOLO.get(String(sk.get("ruolo", "")), 1.5))
	return [forza * float(come[0]), float(come[1]), float(come[2])]


## Quanto cede questo corpo: 1 un uomo, di più i piccoli, poco i grossi.
static func leggero(e: Entita) -> float:
	var d: Dictionary = Dati.MOBS.get(String(e.info.get("ty", "")), {})
	if d.get("boss", false) or d.get("stone", false) or d.get("dummy", false):
		return 0.0
	return clampf(pow(2.2 / maxf(0.7, e.corpo.altezza * e.corpo.scale.y * e.scale.y), 1.6), 0.12, 1.25)


static func lancia(e: Entita) -> void:
	var c := e.corpo
	if e.tipo != "m" or c == null or not e.is_inside_tree() or c.cavo != "" or e.spinta.is_empty() or c.colpito_da == Vector3.INF:
		return
	var quanto := float(e.spinta[0]) * leggero(e) * randf_range(0.85, 1.15)
	var via := e.global_position - c.colpito_da
	via.y = 0.0
	if quanto < 0.15 or via.length() < 0.05:
		return
	via = via.normalized().rotated(Vector3.UP, float(e.spinta[1]) * randf_range(0.7, 1.2))
	var meta := _fin_dove(e, via, quanto)
	var strada := Vector2(meta.x - e.global_position.x, meta.z - e.global_position.z).length()
	if strada < 0.15:
		return
	var dentro := e.global_basis.inverse()
	var base := c.position
	var lungo := dentro * Vector3(meta.x - e.global_position.x, 0.0, meta.z - e.global_position.z)
	var salto := (dentro * Vector3(0, clampf(0.24 * strada * float(e.spinta[2]), 0.06, 1.1), 0)).y
	var dislivello := (dentro * Vector3(0, meta.y - e.global_position.y, 0)).y
	var giro := c.basis
	var asse := (dentro * via.cross(Vector3.UP)).normalized()      # si rovescia all'indietro, i piedi staccano per primi
	var piega := clampf(0.34 * strada, 0.0, 1.05)
	# il gesto con cui muoiono cade in avanti: girandosi mentre volano finiscono distesi con la testa lontana da chi li ha colpiti
	var gira := (PI * smoothstep(0.3, 1.3, strada) + randf_range(-0.5, 0.5)) * (1.0 if randf() < 0.5 else -1.0)
	var dura := 0.26 + 0.075 * strada
	c.crolla(clampf(1.0 + 0.32 * strada, 1.0, 1.9))
	var t := c.create_tween()
	t.tween_method(func(u: float) -> void:
		var x := 1.0 - pow(1.0 - u, 1.9)                         # parte di scatto e striscia fino a fermarsi
		c.position = base + lungo * x + Vector3(0, dislivello * x + salto * sin(PI * minf(1.0, u / 0.72)), 0)
		c.basis = Basis(asse, -piega * sin(PI * pow(u, 0.8))) * Basis(Vector3.UP, gira * x) * giro, 0.0, 1.0, dura)
	if strada > 1.3:
		var fx := e.get_parent().get("fx") as Effetti
		if fx != null:
			t.parallel().tween_callback(func() -> void: fx.fumo(meta + Vector3(0, 0.15, 0), Color(0.24, 0.19, 0.13), 5, 0.45, 0.55, 0.7, 0.25)).set_delay(dura * 0.70)


## Il punto dove si ferma: davanti al primo muro (Prove, case, alberi grossi), sulla terra di lì.
static func _fin_dove(e: Entita, via: Vector3, quanto: float) -> Vector3:
	var qui := e.global_position
	var cripta = e.get_parent().get("cripta")
	var meta := qui
	for k in [0.25, 0.5, 0.75, 1.0]:
		var p: Vector3 = qui + via * quanto * float(k)
		if cripta != null:
			if not cripta.calpestabile(p.x, p.z, 0.4):
				break
		else:
			var u := Dati.risolvi_urti(p.x, p.z, 0.4)
			if Vector2(u.x - p.x, u.y - p.z).length() > 0.05:
				break
		meta = p
	return Vector3(meta.x, Dati.altezza(meta.x, meta.z), meta.z)
