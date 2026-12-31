class_name RiquadroArena
extends Control
## Nell'Arena, a destra sotto la minimappa: i propri abbattuti e cadute, la serie, la classifica di chi sta combattendo. Senza
## finestra, come il riquadro delle Prove: scritte con l'orlo sopra il mondo.

const LARGA := 300.0

var gioco
var dati: Dictionary = {}              # ultimo messaggio `arena`, {} fuori dall'arena


func _init() -> void:
	custom_minimum_size = Vector2(LARGA, 0)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func metti(m: Dictionary) -> void:
	dati = m
	var n := mini((m.get("cl", []) as Array).size(), 6)
	size = Vector2(LARGA, 106.0 + maxf(1.0, n) * 21.0)
	queue_redraw()


func _process(_dt: float) -> void:
	if gioco == null or gioco.me == null:
		return
	visible = not dati.is_empty() and Mappe.in_arena(gioco.me.x, gioco.me.z)
	if visible:
		var hud = gioco.hud
		position = Vector2(hud.radice.size.x - LARGA - Hud.BORDO, hud.minimappa.position.y + hud.minimappa.fondo() + 8.0)


func _draw() -> void:
	if dati.is_empty():
		return
	Pezzi.ombra_destra(self, Rect2(64.0, 0.0, LARGA + Hud.BORDO - 64.0, size.y))
	var io: Dictionary = dati.get("io", {})
	var x := LARGA
	var y := 16.0
	var n := int(dati.get("n", 0))
	Pezzi.scrivi(self, Vector2(x, y), "%d combattent%s" % [n, "e" if n == 1 else "i"], 15, Stile.TESTO_2.lightened(0.2), 1)
	# i miei numeri, grandi
	y += 36.0
	var serie := int(io.get("s", 0))
	for v in [[int(io.get("m", 0)), "cadute", Color(1.0, 0.62, 0.55)], [int(io.get("u", 0)), "abbattuti", Color(0.62, 0.96, 0.66)]]:
		var l := maxf(Pezzi.larga(v[1], 15), 40.0)
		Pezzi.scrivi(self, Vector2(x - l * 0.5, y), str(v[0]), 34, v[2], 0, Stile.titoli(), 7)
		Pezzi.scrivi(self, Vector2(x - l * 0.5, y + 19.0), v[1], 15, Stile.TESTO_2.lightened(0.2), 0)
		x -= l + 26.0
	if serie > 0:
		Pezzi.scrivi(self, Vector2(x, y - 2.0), "serie di %d" % serie, 20, Stile.ORO_CHIARO, 1, Stile.titoli(), 6)
		Pezzi.scrivi(self, Vector2(x, y + 19.0), "migliore %d" % int(io.get("b", 0)), 15, Stile.TESTO_2.lightened(0.2), 1)
	y += 46.0
	x = LARGA
	var cl: Array = dati.get("cl", [])
	if cl.is_empty():
		Pezzi.scrivi(self, Vector2(x, y), "Nessuno è ancora caduto.", 15, Stile.TESTO_2.lightened(0.2), 1)
		return
	for i in range(mini(cl.size(), 6)):
		var r: Dictionary = cl[i]
		var mio: bool = gioco.me != null and String(r.n) == gioco.me.nome
		var col := Stile.regno(String(r.get("kd", "")), true)
		var conto := "%d / %d" % [int(r.u), int(r.m)]
		Pezzi.scrivi(self, Vector2(x, y), conto, 15, Stile.ORO_CHIARO if mio else Stile.TESTO, 1)
		var a := x - 58.0
		if int(r.get("s", 0)) >= 3:
			a -= Pezzi.scrivi(self, Vector2(a, y), "serie %d" % int(r.s), 15, Color(1.0, 0.70, 0.40), 1) + 8.0
		a -= Pezzi.scrivi(self, Vector2(a, y), String(r.n), 16 if not mio else 17, col if not mio else col.lerp(Color.WHITE, 0.4), 1) + 8.0
		Pezzi.scrivi(self, Vector2(a, y), "%d" % (i + 1), 15, Stile.TESTO_2.lightened(0.2), 1)
		y += 21.0
