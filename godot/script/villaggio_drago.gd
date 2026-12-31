class_name VillaggioDrago
extends Villaggio
## L'Approdo delle Nebbie, scolpito (tools/effetti/villaggio_drago.py): le mura sono il drago, che dorme acciambellato attorno al pozzo, e la gente del fiume ci ha tirato su le case dentro.
## Una forma è un disegno solo: tutte le materie stanno nello shader dell'approdo, e la luce dei lumi è già scritta nei punti. Il drago respira (lo shader: due onde girano attorno al
## villaggio) e, se qualcuno gli passa davanti al muso, apre un occhio (`DragoDorme`).

const APPRODO := preload("res://shader/approdo.gdshader")
# il corpo del drago: la luce che gli arriva addosso è quella delle perle, color d'acqua
const DRAGO: Array[String] = ["drago_testa", "drago_collo", "drago_giro_a", "drago_giro_b", "drago_arco", "drago_zampa", "drago_coda", "drago_palpebra", "drago_occhio", "drago_lanterna", "drago_corda"]
# quello che ci ha costruito la gente: lumi di casa, caldi
const PAESE: Array[String] = ["drago_garitta", "drago_casa_scriba", "drago_casa_pescatori", "drago_casa_maga"]
# le case nell'ordine della pianta (a sinistra e a destra in fondo, a sinistra e a destra vicino alla porta): forma, 1 o -1 allo specchio, smalto del tetto (0 verde acqua, 1 blu del fiume,
# 2 verde delle canne). Quelle vicine alla porta rompono l'onda verso chi arriva
const CASE: Array[Array] = [["drago_casa_maga", 1.0, 1.0], ["drago_casa_scriba", -1.0, 0.0], ["drago_casa_scriba", 1.0, 2.0], ["drago_casa_pescatori", 1.0, 0.0]]
const PERLA := Color(0.30, 1.0, 0.86)
const LUME := Color(1.0, 0.72, 0.38)
const PASSO := TAU / 64.0
const FINE_COLLO := 0.6136          # dove il collo diventa la prima spira, e l'ultima la coda (tools/effetti/villaggio_drago.py: A_COLLO, SERPE)


var _case := 0


func prepara() -> void:
	var qui := Vector2(radice.position.x, radice.position.z)
	var materie := {"approdo": {"shader": APPRODO, "centro": qui}, "approdo_drago": {"shader": APPRODO, "centro": qui, "lume_colore": Color(0.62, 0.96, 0.90)}}
	var di_che := {}
	for nome in DRAGO:
		di_che[nome] = "approdo_drago"
		di_che[nome + "_l"] = "approdo_drago"
	for nome in PAESE:
		di_che[nome] = "approdo"
		di_che[nome + "_l"] = "approdo"
	Scolpiti.unisci("villaggio_drago", di_che, materie)


## Dalla testa alla coda: il collo, una spira, l'arco sopra la porta di lato, quattro spire dietro, l'altro arco, l'ultima spira, la coda che si avvolge accanto alla porta grande.
func mura(_angoli: Array) -> bool:
	_metti(_testa(), Vector3(-10.77, 0, 38.42), 1.0996)
	_spira("drago_collo", -(0.3567 + FINE_COLLO) / 2.0)
	var porta_lato := PI / 2.0 - 3.5 * PASSO
	_spira("drago_giro_a", -(FINE_COLLO + porta_lato) / 2.0)
	_spira("drago_giro_b", (FINE_COLLO + porta_lato) / 2.0)
	var giro := (TAU - 2.0 * (PI / 2.0 + 3.5 * PASSO)) / 4.0
	for i in range(4):
		_spira("drago_giro_" + ["b", "a"][i % 2], PI + giro * (1.5 - i))
	if not await mondo.respira(0.3):
		return false
	for lato in [-1.0, 1.0]:
		_spira("drago_arco", lato * PI / 2.0)
		# i gomiti: due zampe per arco, una dentro e una fuori; davanti (verso la testa) quelle della porta di sinistra, dietro quelle di destra
		var a: float = lato * (PI / 2.0 - 9.8 / raggio)
		for fuori in [1.0, -1.0]:
			var z := forma("drago_zampa", 0.7, 0.0, 26.0)
			for s: Node3D in z.get_children():
				s.scale = Vector3(lato, 1, fuori)
			_metti(z, _sul_giro(a), a)
	_spira("drago_coda", 0.42)
	_metti(forma("drago_corda", 0.8, 0.0, 40.0), Vector3(-1.385, 4.48, 37.03))
	# le garitte, fra una spina e l'altra: (angolo, da che parte guarda, quanto pende)
	for g: Array in [[-FINE_COLLO, 0.35, 0.0], [FINE_COLLO, -0.25, 0.05], [PI, 0.12, -0.04], [-1.9144, -0.2, 0.05], [1.9144, 0.3, -0.05]]:
		var n := forma("drago_garitta", 0.7, 0.0, 26.0)
		_metti(n, _sul_giro(g[0]) + Vector3(0, 4.25, 0), g[0])
		for s: Node3D in n.get_children():
			s.rotation.z = g[2]
	return await mondo.respira(0.3)


func _spira(nome: String, a: float) -> void:
	_metti(forma(nome, 0.7, 0.0, 34.0), _sul_giro(a), a)


## La testa, e chi la tiene addormentata.
func _testa() -> Node3D:
	var g := forma("drago_testa", 0.8, 0.0, 36.0)
	var occhi := Scolpiti.punti("drago_testa", "occhi")
	if not occhi.is_empty() and Scolpiti.forma("drago_palpebra") != null:
		var d := DragoDorme.new()
		d.name = "Dorme"
		g.add_child(d)
		var p := Scolpiti.punti("drago_testa", "assi_occhio")
		d.metti(occhi, Basis(p[0], p[1], p[2]), Scolpiti.punti("drago_testa", "narici"))
	return g


func edificio(b: Dictionary, w: float, d: float) -> Node3D:
	if String(b.kind) == "house":
		var c: Array = CASE[_case % CASE.size()]
		_case += 1
		if Scolpiti.forma(c[0]) != null:
			var g := forma(c[0], 0.7, 0.0, 28.0)
			tingi(g, &"tinta", c[2])
			for s: Node3D in g.get_children():
				s.scale.x = c[1]
			_lume(c[0], g, 5.5, 9.0, c[1])
			_vapore(c[0], g, 0.34, c[1])
			return g
	return super(b, w, d)


## La luce vera di un edificio: una sola (il primo punto annotato), le altre sono scritte nei punti. `specchio`: -1 se la forma è posata allo specchio.
func _lume(nome: String, g: Node3D, energia: float, lontano: float, specchio := 1.0) -> void:
	var p := Scolpiti.punti(nome, "lumi")
	if not p.is_empty():
		Edifici.luce_notte(p[0] * Vector3(specchio, 1, 1), LUME, energia, lontano, g)


## Dal camino della maga non esce fumo: un filo di nebbia azzurra.
func _vapore(nome: String, g: Node3D, taglia: float, specchio := 1.0) -> void:
	for p in Scolpiti.punti(nome, "fumo"):
		var f := Fuoco._fumo(taglia)
		f.amount = 14
		f.color = Color(0.62, 0.95, 1.0)
		f.position = p * Vector3(specchio, 1, 1)
		g.add_child(f)


## Le porte sono il drago: il varco fra il muso e la coda, e le due spire inarcate. Qui niente.
func porta(_luce: float, _quale: int) -> Node3D:
	return null


## Le torri sono le garitte, e stanno in `mura`: sul dorso, dove una spira finisce e comincia l'altra.
func torre(_alta: float, _quale: int) -> Node3D:
	return null


## Una zampa che esce dal selciato, col palmo in su, e tiene una perla.
func lanterna(quale: int) -> Node3D:
	var g := forma("drago_lanterna", 0.8, 140.0, 18.0)
	for s in g.get_children():
		s.rotation.y = quale * 2.1
		s.scale = Vector3.ONE * 1.25
	Edifici.luce_notte(Vector3(0, 1.75, 0), PERLA, 5.0, 10.0, g)
	g.add_child(Edifici.falene(Vector3(0, 1.7, 0)))
	return g


## Contro la pancia del drago non si appoggia niente di pesante: quello che c'è è scolpito con lei.
func mucchi() -> void:
	pass


## Niente stendardi accanto al muso.
func bandiere() -> void:
	pass


## Bianchi, acquamarina e lilla, come ninfee.
func tinte_fiori() -> Array[Color]:
	return [Color(0.55, 1.0, 0.90), Color(0.92, 0.96, 1.0), Color(0.78, 0.66, 1.0)]
