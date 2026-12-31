class_name VillaggioFenice
extends Villaggio
## Il Borgo delle Braci, scolpito (tools/effetti/villaggio_fenice.py): la fenice ha fatto il nido qui, e la gente ci abita dentro. Una forma è un disegno solo: tutte le materie stanno
## nello shader del borgo, e la luce dei lumi di casa è già scritta nei punti. Qui si mettono al loro posto le forme, le poche luci vere e quello che si muove.
## Le copie uguali (mura, lanterne, viottoli) sono una `forma` per ognuna, non un MultiMesh: Godot le disegna insieme lo stesso, e ognuna passa da sé alla copia leggera.

const MATERIE := {"borgo_fenice": {"shader": preload("res://shader/borgo.gdshader")}}
const FORME: Array[String] = ["fenice_casa_a", "fenice_casa_b", "fenice_casa_c", "fenice_sala", "fenice_fucina", "fenice_pagoda", "fenice_ventaglio", "fenice_fregio", "fenice_lanterna", "fenice_selciato",
	"fenice_viottolo_a", "fenice_viottolo_b", "fenice_viottolo_c", "fenice_mura_a", "fenice_mura_b", "fenice_mura_c", "fenice_porta", "fenice_porta_lato", "fenice_torre", "fenice_piuma",
	"fenice_banco_armi", "fenice_banco_erbe", "fenice_campana", "fenice_altarino", "fenice_desideri", "fenice_mucchio_a", "fenice_mucchio_b", "fenice_mucchio_c", "fenice_filo_a", "fenice_filo_b", "fenice_lume", "fenice_ronda", "fenice_bandiera"]
# le quattro case, nell'ordine della pianta: il tegolaio che si sta rifacendo il tetto, la covata grande allo specchio, la covata grande, il fornaio. L'ultimo numero è lo smalto del tetto
# (0 vino, 1 carbone, 2 verde del rame)
const CASE: Array[Array] = [["fenice_casa_b", 1.0, 1.0], ["fenice_casa_a", -1.0, 2.0], ["fenice_casa_a", 1.0, 0.0], ["fenice_casa_c", 1.0, 0.0]]
const LUME := Color(1.0, 0.62, 0.26)

var _case := 0
var _uova: Uova


func prepara() -> void:
	var di_che := {}
	for nome in FORME:
		di_che[nome] = "borgo_fenice"
		di_che[nome + "_l"] = "borgo_fenice"
	# le foglie e quel che si posa per terra hanno una materia loro
	var materie := MATERIE.duplicate()
	materie["foglie_fenice"] = {"shader": preload("res://shader/borgo_foglie.gdshader")}
	materie["erbe_fenice"] = {"shader": preload("res://shader/borgo_foglie.gdshader"), "tinta_verde": Color(0.265, 0.415, 0.130), "tinta_3": Color(0.440, 0.520, 0.165), "passa_sole": 0.28}
	materie["terra_fenice"] = {"shader": preload("res://shader/borgo_terra.gdshader"), "strati": Mondo.strati_terreno(), "brace_accesa": 1.0}
	di_che["fenice_ciuffo"] = "foglie_fenice"
	di_che["fenice_ciuffo_l"] = "foglie_fenice"
	di_che["fenice_erbetta"] = "erbe_fenice"
	di_che["fenice_terra"] = "terra_fenice"
	Scolpiti.unisci("villaggio_fenice", di_che, materie)
	_uova = Uova.new()
	_uova.name = "Uova"
	radice.add_child(_uova)


## La luce vera di un edificio: una sola (il primo punto annotato), le altre sono scritte nei punti. `specchio`: -1 se la forma è posata allo specchio.
func _lume(nome: String, g: Node3D, energia: float, lontano: float, specchio := 1.0) -> void:
	var p := Scolpiti.punti(nome, "lumi")
	if not p.is_empty():
		Edifici.luce_notte(p[0] * Vector3(specchio, 1, 1), LUME, energia, lontano, g)


func _fumo(nome: String, g: Node3D, taglia: float, specchio := 1.0) -> void:
	for p in Scolpiti.punti(nome, "fumo"):
		var f := Fuoco._fumo(taglia)
		f.amount = 14
		f.position = p * Vector3(specchio, 1, 1)
		g.add_child(f)


## Il fregio col collo a S: solo sulle case che contano (sala, pagoda, fucina).
func _fregio(nome: String, g: Node3D, grande := 1.0) -> void:
	for p in Scolpiti.punti(nome, "testa"):
		var f := forma("fenice_fregio", 0.7, 0.0, 30.0)
		f.position = p
		f.scale = Vector3.ONE * grande
		g.add_child(f)


func edificio(b: Dictionary, w: float, d: float) -> Node3D:
	match String(b.kind):
		"house":
			var c: Array = CASE[_case % CASE.size()]
			_case += 1
			var g := forma(c[0])
			tingi(g, &"tinta", c[2])
			for s: Node3D in g.get_children():
				s.scale.x = c[1]
			_lume(c[0], g, 6.0, 9.0, c[1])
			_fumo(c[0], g, 0.30, c[1])
			return g
		"hall":
			var g := forma("fenice_sala")
			tingi(g, &"tinta", 2.0)
			_lume("fenice_sala", g, 6.5, 10.0)
			_fregio("fenice_sala", g)
			return g
		"pagoda":
			var g := forma("fenice_pagoda", 0.8, 0.0, 32.0)
			_lume("fenice_pagoda", g, 6.5, 12.0)
			_fregio("fenice_pagoda", g, 1.35)
			var v := forma("fenice_ventaglio", 0.8)
			tingi(v, &"gira", 1.0)
			for s: GeometryInstance3D in v.get_children():
				s.extra_cull_margin = 3.0
			v.position = Scolpiti.punti("fenice_pagoda", "ventaglio")[0]
			g.add_child(v)
			return g
		"forge":
			var g := forma("fenice_fucina")
			tingi(g, &"tinta", 1.0)
			_lume("fenice_fucina", g, 9.0, 11.0)
			_fumo("fenice_fucina", g, 0.55)
			_fregio("fenice_fucina", g)
			return g
	return super(b, w, d)


## Il banco è di rami intrecciati e il tetto è un'ala tesa ad asciugare: di cuoio rosso le armi, di tela chiara le erbe.
func banco(ruolo: String) -> Node3D:
	var nome := "fenice_banco_" + ruolo
	if Scolpiti.forma(nome) == null:
		return super(ruolo)
	var g := forma(nome, 0.8, 0.0, 22.0)
	_lume(nome, g, 5.0, 7.5)
	return g


## La campana nell'uovo di rami, l'uovo che non si è mai schiuso, l'albero del primo nido. La campana ha solo i lumi scritti nei punti: le luci vere sono contate (ventuno).
func elemento(tipo: String) -> Node3D:
	var nome := "fenice_" + tipo
	if Scolpiti.forma(nome) == null:
		return super(tipo)
	var g := forma(nome, 0.8, 0.0, 24.0)
	if tipo != "campana":
		_lume(nome, g, 5.0, 8.0)
	if tipo == "desideri":
		_chioma(nome, g)
		_faville(nome, g)
	return g


## Le foglie: duecento ciuffi uguali attaccati ai rametti, ognuno girato, ingrandito e colorato a modo suo. I punti annotati vanno a tre a tre: dove nasce, verso dove cresce (lungo quanto è
## la misura), e la luce del nido che gli arriva, quanto sta all'aperto, la tinta.
func _chioma(nome: String, g: Node3D) -> void:
	var p := Scolpiti.punti(nome, "ciuffi")
	if p.is_empty() or Scolpiti.forma("fenice_ciuffo") == null:
		return
	var dove: Array[Transform3D] = []
	var dati := PackedColorArray()
	for i in range(0, p.size(), 3):
		var su := p[i + 1].normalized()
		var x := su.cross(Vector3(0.3, 0.1, 1.0)).normalized().rotated(su, 0.8 * i)
		dove.append(Transform3D(Basis(x, su, x.cross(su)) * p[i + 1].length(), p[i]))
		dati.append(Color(p[i + 2].x, 0.0, p[i + 2].y, p[i + 2].z))
	g.add_child(sciame("fenice_ciuffo", dove, dati, 24.0))


## Dalla metà bruciata, ogni tanto, si stacca una favilla.
func _faville(nome: String, g: Node3D) -> void:
	var da := Scolpiti.punti(nome, "faville")
	if da.is_empty():
		return
	var f := Equip.particelle(g, 14, 0.042, 2.8, Color(1.0, 0.52, 0.14), Color(0.95, 0.16, 0.03), 0.95)
	f.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	f.emission_points = PackedVector3Array(da)
	f.direction = Vector3.UP
	f.spread = 40.0
	f.initial_velocity_min = 0.10
	f.initial_velocity_max = 0.42
	f.gravity = Vector3(0.10, 0.32, 0.05)
	f.preprocess = 2.8
	f.visibility_range_end = 45.0


func piazza(dove: Vector3) -> void:
	for giro in [0.0, PI]:                               # la ruota è fatta di due metà uguali
		var meta := senza_ombra(forma("fenice_selciato", 0.8))
		tingi(meta, &"cenere", 5.2)                       # attorno al braciere le pietre sono annerite
		_metti(meta, dove, giro)
	velo("fenice_terra")
	_erbetta()
	_metti(Edifici.centro_piazza(regno, accento), dove)
	# ogni tanto cade una piuma, ancora calda
	for p: Vector3 in [Vector3(4.6, 0, 1.5), Vector3(-6.2, 0, -12.5)]:
		var u := senza_ombra(forma("fenice_piuma", 1.0, 70.0))
		tingi(u, &"cade", 11.0)
		for s: GeometryInstance3D in u.get_children():
			s.extra_cull_margin = 12.0
		_metti(u, p)
	# le strade sono tre penne lunghe, a tratti, dentro i ciottoli: portano al fuoco dalla porta grande e dalle due laterali
	for i in range(6):
		_viottolo(Vector3(0, 0, 31.35 - 5.45 * i), PI, i, i == 5)
	for lato in [-1.0, 1.0]:
		var da := Vector3(lato * 34.5, 0, 1.0)
		var verso: Vector3 = (Vector3(lato * 7.0, 0, -5.7) - da).normalized()
		for i in range(5):
			_viottolo(da + verso * (2.72 + 5.45 * i), atan2(verso.x, verso.z), i + 1, i == 4)


## Le pianticelle fra le pietre, dove c'è muschio: basse e a foglia larga, in un disegno solo.
func _erbetta() -> void:
	var p := Scolpiti.punti("fenice_terra", "erbetta")
	if p.is_empty() or Scolpiti.forma("fenice_erbetta") == null:
		return
	var dove: Array[Transform3D] = []
	var dati := PackedColorArray()
	for i in range(p.size()):
		dove.append(Transform3D(Basis(Vector3.UP, 2.4 * i) * p[i].z, Vector3(p[i].x, 0, p[i].y)))
		dati.append(Color(0, 0, 0.85, 1.0))
	_metti(sciame("fenice_erbetta", dove, dati), Vector3.ZERO)


func _viottolo(dove: Vector3, giro: float, k: int, punta: bool) -> void:
	_metti(senza_ombra(forma("fenice_viottolo_" + ("c" if punta else ["a", "b"][k % 2]), 0.7, 90.0, 20.0)), dove, giro)


func lanterna(quale: int) -> Node3D:
	var g := forma("fenice_lanterna", 0.8, 120.0, 18.0)
	for s in g.get_children():
		s.rotation.y = quale * 2.1
	var luce := Edifici.luce_notte(Vector3(0, 1.95, 0), LUME, 7.5, 11.0, g)
	g.add_child(Edifici.falene(Vector3(0, 1.75, 0)))
	_uova.metti(g.get_child(0) as Scolpiti, luce)
	return g


## Tre tratti diversi, e di ognuno anche il rovescio: lo stesso pezzo di mura si ripete ogni sei.
func mura(angoli: Array) -> bool:
	var quali := ["fenice_mura_a", "fenice_mura_b", "fenice_mura_c"]
	for i in range(angoli.size()):
		var a := float(angoli[i])
		var g := forma(quali[(i * 2 + int(i / 3.0)) % 3], 0.6, 0.0, 22.0)
		if (i * 5) % 7 < 3:
			for s in g.get_children():
				s.rotation.y = PI
		_metti(g, _sul_giro(a), a)
	return await mondo.respira(0.3)


## La porta grande sono due ali che si sfiorano; le laterali un'ala sola, piegata (di là è lo specchio).
func porta(_luce: float, quale: int) -> Node3D:
	var nome := "fenice_porta" if quale == 0 else "fenice_porta_lato"
	var g := forma(nome, 0.8, 0.0, 30.0)
	if quale == 2:
		for s in g.get_children():
			s.rotation.y = PI
	if quale == 0:
		_lume(nome, g, 7.0, 13.0)
	return g


func torre(alta: float, quale: int) -> Node3D:
	var g := forma("fenice_torre", 0.7)
	for s in g.get_children():
		s.rotation.y = 0.45 * sin(quale * 2.4)            # la scala sta dentro le mura
		s.scale.y = alta / 8.6
	return g


## I fili fra una casa e l'altra: corda vera, che pende e dondola, coi lumi a uovo e le penne di stoffa. Nessuna luce vera: di notte la carta fa luce da sé.
func fili() -> void:
	var dove: Array[Transform3D] = []
	var dati := PackedColorArray()
	# nel file una forma sta in sedici metri dal suo mezzo: i fili lunghi ne fanno trentasei, e si ingrandiscono qui
	for filo: Array in [["a", Vector3(0, 4.75, 14.0), 0.0, 1.2], ["a", Vector3(0, 4.75, -11.0), 0.0, 1.2], ["b", Vector3(-17.3, 3.75, 1.5), PI / 2.0, 1.0], ["b", Vector3(17.3, 3.75, 1.5), PI / 2.0, 1.0]]:
		var nome := "fenice_filo_%s" % filo[0]
		var misura: float = filo[3]
		var g := forma(nome, 0.8, 0.0, 24.0)
		for s: GeometryInstance3D in g.get_children():
			s.scale = Vector3.ONE * misura
			s.extra_cull_margin = 0.5
		tingi(g, &"dondola", 1.0)
		_metti(g, filo[1], filo[2])
		# i lumi appesi a questo filo (x lungo il filo, y sotto, misura): dondolano con lui perché sanno a che altezza sta
		var teso := Transform3D(Basis(Vector3.UP, filo[2]), filo[1])
		for p in Scolpiti.punti(nome, "appesi"):
			dove.append(teso * Transform3D(Basis() * (p.z * misura), Vector3(p.x, p.y, 0) * misura))
			dati.append(Color(0, -p.y / p.z, 0, 0))
	if dove.is_empty():
		return
	var lumi := sciame("fenice_lume", dove, dati)
	for m: GeometryInstance3D in lumi.get_children():
		m.set_instance_shader_parameter(&"dondola", 1.0)
		m.extra_cull_margin = 0.5
	_metti(lumi, Vector3.ZERO)


## Quel che sta appoggiato alle mura: tegole di ricambio, la legna salvata dall'incendio, le giare dell'acqua. Lungo le mura, vicino alle torri, il sentiero di ronda; e fra i rami, ogni tanto,
## una penna vera lunga un metro, che nessuno ha voluto togliere.
func mucchi() -> void:
	var angoli := [0.5, -0.5, 1.0, -1.0, 2.05, -2.05, 2.7, -2.7, 2.85, -2.85]
	for i in range(angoli.size()):
		var a: float = angoli[i]
		_metti(forma("fenice_mucchio_" + ["a", "b", "c"][i % 3], 0.7, 60.0, 18.0), Vector3(sin(a), 0, cos(a)) * 38.62, a + PI)
	var passo := TAU / 64.0
	for a: float in [0.25 + passo, 0.25 + passo * 2, -0.25 - passo, -0.25 - passo * 2, 0.74 - passo, 0.74 + passo, -0.74 + passo, -0.74 - passo, 3.09 - passo, 3.09 + passo, PI / 2 - 0.25 - passo, -PI / 2 + 0.25 + passo, PI / 2 + 0.25 + passo, -PI / 2 - 0.25 - passo]:
		var qui := _angolo_mura(a)
		_metti(forma("fenice_ronda", 0.7, 0.0, 22.0), _sul_giro(qui), qui)
	var k := 0
	for a: float in [0.62, -0.62, 1.12, -1.12, 1.98, -1.98, 2.42, -2.42, 2.95]:
		var qui := _angolo_mura(a) + 0.02
		var p := senza_ombra(forma("fenice_piuma", 1.0, 60.0))
		for s: Node3D in p.get_children():
			s.scale = Vector3.ONE * 1.7
			s.rotation = Vector3(-1.15 - 0.2 * sin(k * 2.1), 0.5 * sin(k * 1.7), 0.35 * cos(k * 2.9))
		_metti(p, Vector3(sin(qui), 0, cos(qui)) * 39.55 + Vector3(0, 2.1 + 0.55 * absf(sin(k * 1.3)), 0), qui + PI)
		k += 1


## Le insegne: una penna di stoffa lunga quattro metri, ricamata dalle due parti, che pende verso la strada.
func bandiere() -> void:
	for sx in [-1.0, 1.0]:
		_metti(forma("fenice_bandiera", 0.8), Vector3(sx * 10.6, 0, 36.6), 0.0 if sx < 0.0 else PI)


## Rossi, aranci e un crema: nel nido non crescono fiori azzurri.
func tinte_fiori() -> Array[Color]:
	return [Color(0.95, 0.30, 0.16), Color(1.0, 0.62, 0.22), Color(1.0, 0.82, 0.58)]
