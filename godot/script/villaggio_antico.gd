class_name VillaggioAntico
extends Villaggio
## Il telaio dei villaggi nello stile antico: la pianta è quella di sempre (la decide il server), i pezzi si tirano su a mattoni (`Cantiere`) invece di essere scolpiti a uno a uno. Chi ha un villaggio
## suo riscrive i pezzi in fondo: ognuno riceve il cantiere già messo al suo posto e girato (x a destra di chi guarda, y in alto, z verso chi guarda) e ci aggiunge quello che vuole.
##
## Una casa è un disegno solo: niente fusione, niente livelli di dettaglio. Il fuoco di tutto il villaggio è un disegno; le luci vere stanno nel gruppo `luci_notte`.
## Vale la regola di sempre: sotto i due metri e mezzo niente di nuovo fuori dagli ostacoli che il server conosce.

const VISTA := 330.0

var _aperti: Array = []                # [cantiere, fino a quando si vede, fa ombra, sta per terra]


## Quello che un cantiere di questo villaggio ha di suo: stoffe, formelle, colmi, colore del fuoco (i campi in cima a `Cantiere`).
func _vesti(_c: Cantiere) -> void:
	pass


## Le mesh di un file di forme scolpite, per nome.
static func forme(percorso: String) -> Dictionary:
	var o := {}
	var tutte := (load(percorso) as PackedScene).instantiate()
	for q in tutte.find_children("*", "MeshInstance3D", true, false):
		o[String(q.name)] = (q as MeshInstance3D).mesh
	tutte.free()
	return o


## Un cantiere nuovo nel villaggio. `vista`: da quanti metri in là non si disegna.
func apri(dove := Vector3.ZERO, giro := 0.0, vista := VISTA, ombra := true, terra := false) -> Cantiere:
	var c := Cantiere.new()
	c.casa = Transform3D(Basis(Vector3.UP, giro), dove)
	c.caso.seed = hash(regno) + _aperti.size() * 77
	_vesti(c)
	c.qui()
	_aperti.append([c, vista, ombra, terra])
	return c


func _tutto() -> bool:
	prepara()
	for b in pianta.buildings:
		var ruotata := absf(absf(float(b.face)) - PI / 2.0) < 0.1
		_edificio(apri(Vector3(b.x, 0, b.z), float(b.face)), b, b.d if ruotata else b.w, b.w if ruotata else b.d)
		if not await mondo.respira(0.1):
			return false
	for s in pianta.stalls:
		_banco(apri(Vector3(s.x, 0, s.z), 0.0, 160.0), String(s.role))
	_piazza(apri(Vector3(pianta.well.x, 0, pianta.well.z)))
	var lampioni := apri(Vector3.ZERO, 0.0, 140.0)
	for i in range(pianta.lanterns.size()):
		_lampione(lampioni.qui(Vector3(pianta.lanterns[i][0], 0, pianta.lanterns[i][1])), i)
	var zoccoli := apri(Vector3.ZERO, 0.0, 110.0)
	for e in pianta.get("elementi", []):
		var p := Vector3(float(e.x), 0, float(e.z))
		if String(e.tipo) == "zoccolo":
			_zoccolo(zoccoli.qui(p, atan2(-p.x, -p.z)))
		else:
			_elemento(apri(p, atan2(-p.x, -p.z), 200.0), String(e.tipo))
	if not await mondo.respira(0.1):
		return false
	# le mura: otto tratti per cantiere, sennò sono cinquantacinque disegni
	var angoli: Array = Dati.gioco.mura
	for k in range(0, angoli.size(), 8):
		var c := apri()
		for i in range(k, mini(k + 8, angoli.size())):
			_tratto(c.qui(_sul_giro(angoli[i]), angoli[i]), raggio * TAU / 128.0 + 0.10, i)
		if not await mondo.respira(0.1):
			return false
	for i in range(pianta.gates.size()):
		_porta(apri(_sul_giro(float(pianta.gates[i])), float(pianta.gates[i])), raggio * float(pianta.gateHalf) + 0.6, i)
	var torri: Array = []
	for g in pianta.gates:
		for s in [-1.0, 1.0]:
			torri.append([_angolo_mura(float(g) + s * 0.25), 8.6])
	for a in [0.74, -0.74, 3.09]:
		torri.append([_angolo_mura(a), 7.4])
	for i in range(torri.size()):
		_torre(apri(_sul_giro(torri[i][0]), torri[i][0]), torri[i][1], i)
		if not await mondo.respira(0.05):
			return false
	_mercato(apri())
	_vita(apri(Vector3.ZERO, 0.0, 170.0))
	_strade(apri(Vector3.ZERO, 0.0, VISTA, false, true))
	return await _chiudi()


## I cantieri diventano mesh, i fuochi un disegno solo, i lumi luci vere.
func _chiudi() -> bool:
	var fuochi: Array = []
	for a: Array in _aperti:
		var c: Cantiere = a[0]
		fuochi.append_array(c.fuochi)
		for l: Array in c.lumi:
			Edifici.luce_notte(l[0], l[3], l[1], l[2], radice)
		c.nodo(radice, Antico.villaggio(bool(a[3])), a[1], a[2])
		if not await mondo.respira(0.05):
			return false
	_aperti.clear()
	if not fuochi.is_empty():
		var q := QuadMesh.new()
		q.size = Vector2.ONE
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = q
		mm.instance_count = fuochi.size()
		for i in range(fuochi.size()):
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * float(fuochi[i][1])), fuochi[i][0]))
			mm.set_instance_color(i, fuochi[i][2])
		var mi := MultiMeshInstance3D.new()
		mi.name = "fuochi"
		mi.multimesh = mm
		mi.material_override = Antico.fiamma()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		radice.add_child(mi)
	return not mondo.annulla


# ------------------------------------------------------------------ i pezzi: chi ha un villaggio suo li riscrive
## `b.kind`: pagoda (dieci metri per dieci), hall (nove per sei), forge (otto per sei), house (dieci di facciata per sette). `w` e `d` sono la facciata e la profondità.
func _edificio(_c: Cantiere, _b: Dictionary, _w: float, _d: float) -> void:
	pass


## Il banco di un mercante: `armi` o `erbe`. Chi vende sta dietro, a un metro e sette.
func _banco(_c: Cantiere, _ruolo: String) -> void:
	pass


## In mezzo alla piazza, al posto del pozzo: un ostacolo tondo di un metro e trenta.
func _piazza(_c: Cantiere) -> void:
	pass


func _lampione(_c: Cantiere, _quale: int) -> void:
	pass


## La pietra davanti alla sala grande che tiene lo stendardo di una casata (Vessillo «sala»: l'asta parte da 46 centimetri): finché è vuota si vede il manicotto di ferro, con la sua corda.
func _zoccolo(c: Cantiere) -> void:
	c.scatola(Vector3(0, 0.07, 0), Vector3(1.02, 0.14, 1.02), Cantiere.LASTRE)
	c.scarpa(0.66, 0.66, 0.14, 0.40, 0.09, Cantiere.PIETRA, false, 1)
	c.scatola(Vector3(0, 0.43, 0), Vector3(0.74, 0.08, 0.74), Cantiere.LASTRE)
	c.palo(Vector3(0, 0.46, 0), Vector3(0, 0.68, 0), 0.15, 0.115, Cantiere.FERRO, 8, -1, true)
	for k in 8:
		var a := TAU * k / 8.0
		var b := TAU * (k + 1) / 8.0
		c.palo(Vector3(sin(a) * 0.17, 0.55 + 0.02 * (k % 2), cos(a) * 0.17), Vector3(sin(b) * 0.17, 0.55 + 0.02 * ((k + 1) % 2), cos(b) * 0.17), 0.028, 0.028, Cantiere.PAGLIA, 5)
	c.carta(Vector3(-0.09, 0.55, 0.20), 0.10, 0.30, 0)
	c.carta(Vector3(0.10, 0.55, 0.20), 0.10, 0.24, 1)


## `altarino`, `campana` (la corda pende dal mezzo, da due metri e mezzo in giù: campana.gd), `desideri`.
func _elemento(_c: Cantiere, _tipo: String) -> void:
	pass


## Un tratto di mura lungo due volte `l`; z va in fuori.
func _tratto(_c: Cantiere, _l: float, _quale: int) -> void:
	pass


## Una porta: `l` è mezza luce. La prima è quella grande.
func _porta(_c: Cantiere, _l: float, _quale: int) -> void:
	pass


func _torre(_c: Cantiere, _alta: float, _quale: int) -> void:
	pass


## La strada del mercato: quello che le sta sopra.
func _mercato(_c: Cantiere) -> void:
	pass


## Quello che sta contro le mura e quello che pende fra le case.
func _vita(_c: Cantiere) -> void:
	pass


## Quello che sta per terra (non fa ombra e non si apre davanti a chi gioca).
func _strade(_c: Cantiere) -> void:
	pass
