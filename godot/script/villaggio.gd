class_name Villaggio
extends RefCounted
## Di che è fatto il villaggio di un regno. La pianta è una sola, uguale per i tre, e la decide il server (shared/world.js, VILLAGE_LAYOUT: edifici, banchi, lanterne e mura sono anche
## ostacoli): qui a ogni pezzo si dà una forma. Un regno che ha la sua classe (`villaggio_fenice.gd`, `villaggio_tigre.gd`, `villaggio_drago.gd`) riscrive solo i pezzi che ha scolpito;
## quelli che non riscrive restano com'erano (`Edifici`). Le forme stanno in `modelli/villaggio_REGNO.glb` (tools/effetti/villaggio_REGNO.py) e si aggiungono con `Scolpiti.unisci`.
##
## Le coordinate sono quelle del villaggio: centro della piazza grande nell'origine, terra a y = 0, porta grande verso +z. Ogni pezzo guarda verso +z e chi lo chiama lo gira.
## Dove si può camminare lo decide il server: niente di nuovo sotto i due metri e mezzo fuori dagli ostacoli che ci sono già.

var regno := ""
var tetto: Color
var accento: Color
var pianta: Dictionary
var raggio := 40.0                    # dove stanno le mura
var mondo: Mondo
var radice: Node3D                    # tutto il villaggio; entra nella scena alla fine, già fuso


static func per(id: String) -> Villaggio:
	var suo := "res://script/villaggio_%s.gd" % id
	var v: Villaggio = (load(suo) as GDScript).new() if ResourceLoader.exists(suo) else Villaggio.new()
	v.regno = id
	v.tetto = Dati.colore(Dati.KINGDOMS[id].roof)
	v.accento = Dati.colore(Dati.KINGDOMS[id].hex)
	v.pianta = Dati.gioco.VILLAGE_LAYOUT
	v.raggio = float(Dati.costanti.WALL_RADIUS)
	return v


func costruisci(m: Mondo) -> void:
	mondo = m
	var f: Dictionary = Dati.gioco.villaggi[regno]
	radice = Node3D.new()
	radice.name = "Villaggio_" + regno
	radice.position = Vector3(f.x, float(Dati.costanti.VILLAGE_HEIGHT), f.z)
	radice.rotation.y = f.a
	# (la radice entra nella scena solo alla fine, già fusa: aggiungere al volo un migliaio di pezzi costa di più)
	if await _tutto():
		m.add_child(radice)
	else:
		radice.free()
	mondo = null


## Falso se intanto qualcuno ha annullato.
func _tutto() -> bool:
	prepara()
	for b in pianta.buildings:
		var ruotata := absf(absf(float(b.face)) - PI / 2.0) < 0.1
		_metti(edificio(b, b.d if ruotata else b.w, b.w if ruotata else b.d), Vector3(b.x, 0, b.z), float(b.face))
		if not await mondo.respira(0.1):
			return false
	for s in pianta.stalls:
		_metti(banco(String(s.role)), Vector3(s.x, 0, s.z))
	piazza(Vector3(pianta.well.x, 0, pianta.well.z))
	for i in range(pianta.lanterns.size()):
		_metti(lanterna(i), Vector3(pianta.lanterns[i][0], 0, pianta.lanterns[i][1]))
	# altarino, campana e albero dei desideri (VILLAGE_LAYOUT.elementi): rivolti verso la piazza
	for e in pianta.get("elementi", []):
		_metti(elemento(String(e.tipo)), Vector3(float(e.x), 0, float(e.z)), atan2(-float(e.x), -float(e.z)))
	if not await mura(Dati.gioco.mura):
		return false
	for i in range(pianta.gates.size()):
		var a := float(pianta.gates[i])
		_metti(porta(raggio * float(pianta.gateHalf) * 2.0 + 1.2, i), _sul_giro(a), a)
	# torri: ai lati di ogni porta (sui primi tratti di mura) e qualcuna lungo il giro; centrate su un tratto (raggio ≤ 2 m)
	var torri: Array = []
	for g in pianta.gates:
		for s in [-1.0, 1.0]:
			torri.append([_angolo_mura(float(g) + s * 0.25), 8.6])
	for a in [0.74, -0.74, 3.09]:
		torri.append([_angolo_mura(a), 7.4])
	for i in range(torri.size()):
		_metti(torre(torri[i][1], i), _sul_giro(torri[i][0]), torri[i][0])
	fili()
	mercato()
	mucchi()
	aiuole()
	bandiere()
	if not await mondo.respira(0.45):
		return false
	# centinaia di pezzi (travi, muri, coppi) diventano poche mesh, una per materiale
	await Edifici.fondi(radice, 330.0, mondo.respira)
	return not mondo.annulla


func _metti(n: Node3D, dove: Vector3, giro := 0.0) -> void:
	if n == null:
		return
	n.position = dove
	n.rotation.y = giro
	radice.add_child(n)


func _sul_giro(a: float) -> Vector3:
	return Vector3(sin(a) * raggio, 0, cos(a) * raggio)


## L'angolo di un tratto di mura più vicino ad «a» (le torri stanno sugli ostacoli dei tratti).
func _angolo_mura(a: float) -> float:
	var meglio := a
	var d := INF
	for m in Dati.gioco.mura:
		var x := absf(angle_difference(float(m), a))
		if x < d:
			d = x
			meglio = float(m)
	return meglio


# ------------------------------------------------------------------ gli attrezzi di chi ha forme sue
## Una forma scolpita (`Scolpiti`) nell'origine di un nodo nuovo. Se nel file c'è anche la sua copia leggera (`nome_l`: la fa tools/effetti/borgo.py), da `cambio` metri in là si vede quella, e
## da vicino è lei che fa ombra al posto della vera: i cinquantamila triangoli di una casa li paga solo chi le sta davanti. `presto`: quanto presto passa ai livelli di dettaglio di Godot;
## `vista`: oltre, non si disegna (0 = sempre).
func forma(nome: String, presto := 0.7, vista := 0.0, cambio := 26.0) -> Node3D:
	var g := Node3D.new()
	var vera := Scolpiti.crea(nome, g, Vector3.ZERO, 0.0, 1.0, {}, vista)
	vera.lod_bias = presto
	if Scolpiti.forma(nome + "_l") == null:
		return g
	vera.visibility_range_end = cambio + 0.5
	vera.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var lontana := Scolpiti.crea(nome + "_l", g, Vector3.ZERO, 0.0, 1.0, {}, vista)
	lontana.visibility_range_begin = cambio
	lontana.lod_bias = 1.0
	var ombra := Scolpiti.crea(nome + "_l", g, Vector3.ZERO, 0.0, 1.0, {}, cambio + 0.5)
	ombra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	return g


## La stessa forma scolpita tante volte con un disegno solo (MultiMesh): i lumi dei fili, i ciuffi di foglie di un albero. `dati`: quattro numeri per copia, per lo shader (INSTANCE_CUSTOM: x la luce
## dei lumi in più, y a che altezza sta il filo a cui è appesa, per chi `dondola`, z quanto sta all'aperto, w la tinta). Con `cambio` > 0 fa come `forma`: da quei metri in là, contati dal mezzo
## di tutto lo sciame, si vede la copia leggera, e da vicino è lei a fare ombra; con zero ce n'è una sola, senza ombra, e il dettaglio lo sceglie Godot dalla copia più vicina.
func sciame(nome: String, dove: Array[Transform3D], dati: PackedColorArray, cambio := 0.0, vista := 0.0) -> Node3D:
	var g := Node3D.new()
	var pieno := PackedFloat32Array()
	for i in range(dove.size()):
		var b := dove[i].basis
		var o := dove[i].origin
		pieno.append_array([b.x.x, b.y.x, b.z.x, o.x, b.x.y, b.y.y, b.z.y, o.y, b.x.z, b.y.z, b.z.z, o.z, dati[i].r, dati[i].g, dati[i].b, dati[i].a])
	for quale in (["vera", "lontana", "ombra"] if cambio > 0.0 else ["vera"]):
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = Scolpiti.forma(nome if quale == "vera" else nome + "_l")
		mm.instance_count = dove.size()
		mm.buffer = pieno
		var m := MultiMeshInstance3D.new()
		m.name = quale
		m.multimesh = mm
		m.material_override = Scolpiti.materia(nome)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visibility_range_end = vista
		if quale == "vera":
			m.lod_bias = 2.0                                   # sono cose piccole e tonde: che restino tali finché si vedono
			if cambio > 0.0:
				m.visibility_range_end = cambio + 0.5
		elif quale == "lontana":
			m.visibility_range_begin = cambio
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		elif quale == "ombra":
			m.visibility_range_end = cambio + 0.5
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		g.add_child(m)
	return g


## Quel che si posa sul lastricato (`strato` in tools/effetti/borgo.py): muschio, cenere, il cammino consumato. Un velo solo per tutto il villaggio, che il terreno comune non lo tocca.
func velo(nome: String) -> void:
	if Scolpiti.forma(nome) == null:
		return
	var s := Scolpiti.crea(nome, null, Vector3.ZERO, 0.0, 3.0, {}, 0.0)          # tre: SCALA_STRATO in borgo.py
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.material_override.render_priority = -50              # prima di ogni altra cosa trasparente: è terra
	_metti(s, Vector3(0, 0.002, 0))


## Un parametro d'istanza dello shader per una forma e le sue copie (`tinta`…).
func tingi(g: Node3D, parametro: StringName, valore: Variant) -> void:
	for s in g.get_children():
		if s is Scolpiti:
			(s as Scolpiti).set_instance_shader_parameter(parametro, valore)


## Quello che sta steso per terra non fa ombra.
func senza_ombra(g: Node3D) -> Node3D:
	for s in g.get_children():
		if s is Scolpiti:
			if (s as Scolpiti).cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
				s.free()
			else:
				(s as Scolpiti).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return g


# ------------------------------------------------------------------ i pezzi: ognuno si può riscrivere
## Prima di cominciare: chi ha forme sue le legge qui (`Scolpiti.unisci`).
func prepara() -> void:
	pass


## Un edificio; `b.kind`: pagoda (dieci metri per dieci), hall (nove per sei), forge (otto per sei), house (dieci per sette: `w` è la larghezza della facciata, `d` la profondità).
func edificio(b: Dictionary, w: float, d: float) -> Node3D:
	match String(b.kind):
		"pagoda": return Edifici.pagoda(float(b.w) - 1.0, tetto, accento)
		"forge": return Edifici.fucina(w, d, tetto, accento)
		"hall": return Edifici.casa(w, d, tetto, 3.2, 2.8, accento)
	return Edifici.casa(w, d, tetto, 2.8, 2.4, accento)


## Il banco di un mercante: `armi` o `erbe`.
func banco(ruolo: String) -> Node3D:
	var teli := {"armi": Color(0.62, 0.16, 0.14), "erbe": Color(0.20, 0.46, 0.26)}
	return Edifici.bancarella(teli.get(ruolo, accento), ruolo)


## La piazza: lastricato con cordolo e, al posto del pozzo (stesso ostacolo), un elemento diverso per regno.
func piazza(dove: Vector3) -> void:
	Edifici.piazzale(6.5, dove, radice)
	_metti(Edifici.centro_piazza(regno, accento), dove)


func lanterna(_quale: int) -> Node3D:
	return Edifici.lanterna(true)


## Il Mercato delle Lanterne (VILLAGE_LAYOUT.banchi): un filo di lanterne che va a zigzag da una parte all'altra della strada, su pali di bambù. I banchi non sono qui: sono entità, perché cambiano
## con chi ci vende (banco_mercato.gd).
func mercato() -> void:
	var banchi: Array = pianta.get("banchi", [])
	if banchi.is_empty():
		return
	var da := float(banchi[0].z) - 1.4
	var a := float(banchi[-1].z) + 2.2
	var pali: Array[Vector3] = []
	for k in 4:
		var p := Vector3(10.9 * (-1.0 if k % 2 == 0 else 1.0), 0, lerpf(da, a, k / 3.0))
		pali.append(p)
		var alto := 6.5 + 0.3 * (k % 2)          # sopra la visuale di chi passa, non davanti
		Edifici.cilindro(0.045, 0.075, alto, p + Vector3(0, alto * 0.5, 0), Edifici.mat(Color(0.34, 0.27, 0.13), 0.7), radice, 7)
		for y in [1.2, 2.4, 3.6, 4.8]:          # i nodi del bambù
			Edifici.cilindro(0.074, 0.074, 0.05, p + Vector3(0, y, 0), Edifici.mat(Color(0.24, 0.18, 0.09), 0.8), radice, 7)
	for k in 3:
		Edifici.filo_lanterne(pali[k] + Vector3(0, 6.35 + 0.3 * (k % 2), 0), pali[k + 1] + Vector3(0, 6.35 + 0.3 * ((k + 1) % 2), 0), 8,
				[Color(1.0, 0.52, 0.22), Color(1.0, 0.74, 0.38), Color(0.95, 0.30, 0.16)], radice, 0.75, 2)


## `altarino`, `campana`, `desideri`, `zoccolo` (la pietra che tiene lo stendardo di una casata, davanti alla sala grande: vuota finché non ce n'è una; gli stendardi li alza casata.gd).
func elemento(tipo: String) -> Node3D:
	if tipo == "zoccolo":
		return Vessillo.pietra()
	return Edifici.elemento(tipo, tetto, accento)


## Le mura: un tratto per ogni angolo (le porte sono i vuoti), largo un sessantaquattresimo del giro. Falso se annullata.
func mura(angoli: Array) -> bool:
	for a in angoli:
		_metti(Edifici.tratto_mura(raggio * TAU / 64.0 + 0.25, tetto), _sul_giro(a), a)
		if not await mondo.respira(0.3):
			return false
	return true


## Una porta larga `luce`; la prima è quella grande, verso il centro del mondo.
func porta(luce: float, _quale: int) -> Node3D:
	return Edifici.porta(luce, tetto, accento)


func torre(alta: float, _quale: int) -> Node3D:
	var t := Edifici.torre(alta, tetto, accento)
	for lato in [0.0, PI]:
		var faccia := Node3D.new()
		faccia.rotation.y = lato
		t.add_child(faccia)
		Edifici.stendardo(Vector3(0, alta - 1.9, 1.98), 2.6, accento, faccia)
	return t


## I fili di lanterne di carta fra le gronde delle case (sopra la testa).
func fili() -> void:
	var colori := [Edifici.CARTA, accento.lerp(Color(1, 0.95, 0.85), 0.35)]
	var case_x := 18.4
	for z in [14.0, -11.0]:
		Edifici.filo_lanterne(Vector3(-case_x + 1.2, 3.35, z), Vector3(case_x - 1.2, 3.35, z), 7, colori, radice, 0.45, 2)
	for sx in [-1.0, 1.0]:
		Edifici.filo_lanterne(Vector3(sx * (case_x - 1.0), 3.35, -5.0), Vector3(sx * (case_x - 1.0), 3.35, 8.0), 4, colori, radice, 0.35, 1)


## Casse, botti e alberi in vaso a ridosso delle mura, dentro l'ostacolo dei tratti (fra 38 e 39,2 m dal centro).
func mucchi() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(regno)
	var k := 0
	for a in [0.5, -0.5, 1.0, -1.0, 2.05, -2.05, 2.7, -2.7, 2.85, -2.85]:
		var lat := Vector3(cos(a), 0, -sin(a))
		var c := Vector3(sin(a), 0, cos(a)) * 38.75
		match k % 3:
			0:
				Edifici.cassa(c - lat * 0.55, 0.8, a + rng.randf_range(-0.2, 0.2), radice)
				Edifici.botte(c + lat * 0.5, radice)
				Edifici.cassa(c - lat * 0.55 + Vector3(0, 0.64, 0), 0.55, a + rng.randf_range(-0.5, 0.5), radice)
			1:
				Edifici.albero_vaso(c, rng.randi(), radice)
			_:
				Edifici.botte(c - lat * 0.45, radice)
				Edifici.botte(c + lat * 0.4, radice)
				Edifici.cassa(c + lat * 1.3, 0.75, a, radice)
		k += 1


## I tre colori dei fiori sotto le mura.
func tinte_fiori() -> Array[Color]:
	return [accento.lerp(Color(1, 0.6, 0.9), 0.35), Color(0.65, 0.45, 1.0), Color(0.5, 0.75, 1.0)]


## Aiuole di fiori che di notte si accendono, a ridosso delle mura (stessa fascia d'ostacolo), nei colori del regno.
func aiuole() -> void:
	var fiori := MultiMesh.new()
	fiori.transform_format = MultiMesh.TRANSFORM_3D
	fiori.use_colors = true
	fiori.mesh = Tenebra.mesh_fiori()
	var angoli := [0.36, -0.36, 0.86, -0.86, 1.2, -1.2, 1.85, -1.85, 2.25, -2.25, 2.55, -2.55, 3.0, -3.0]
	fiori.instance_count = angoli.size() * 3
	var tinte := tinte_fiori()
	for i in range(angoli.size()):
		var a: float = angoli[i]
		for j in range(3):
			var a2: float = a + (j - 1) * 0.021
			var r := 38.6 + 0.35 * sin(float(i * 3 + j) * 2.4)
			var t: Color = tinte[(i + j) % 3]
			fiori.set_instance_transform(i * 3 + j, Transform3D(Basis(Vector3.UP, float(i * 7 + j) * 1.3).scaled(Vector3.ONE * (0.8 + 0.25 * j)), Vector3(sin(a2) * r, -0.04, cos(a2) * r)))
			fiori.set_instance_color(i * 3 + j, Color(t.r, t.g, t.b, 0.35))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = fiori
	mi.material_override = Tenebra.materia_fiori()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	radice.add_child(mi)


## Gli stendardi del regno ai lati della strada che entra dalla porta grande.
func bandiere() -> void:
	for sx in [-1.0, 1.0]:
		Edifici.gonfalone(Vector3(sx * 10.5, 0, 36.5), 6.4, accento, radice, 1.15, 4.0, 0.06, 1.0, sx)
