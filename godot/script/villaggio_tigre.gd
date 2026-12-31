class_name VillaggioTigre
extends Villaggio
## La Rocca dei Bambù (regno della Tigre Bianca), scolpita: la tigre non si vede finché non si muove. Una palizzata di canne giganti che da lontano è un fianco a strisce, la porta fra le fauci,
## gli occhi appesi alle canne che si voltano verso chi passa. Le forme vengono da modelli/villaggio_tigre.glb (tools/effetti/villaggio_tigre.py); dove una forma manca resta il pezzo comune.
## I colori stanno in shader/rocca.gdshader; qui si dice dove va ogni cosa e dove sono le luci vere.

const LUME := Color(1.0, 0.72, 0.30)              # l'ambra degli occhi, per le luci vere
const FORME: Array[String] = ["tigre_porta", "tigre_porta_lato", "tigre_mura_a", "tigre_mura_b", "tigre_mura_c", "tigre_torre", "tigre_lanterna", "tigre_bandiera",
	"tigre_casa_cacciatore", "tigre_casa_falegname", "tigre_casa_nonna", "tigre_pagoda", "tigre_pagoda_orecchio", "tigre_sala", "tigre_fucina", "tigre_banco_armi", "tigre_banco_erbe", "tigre_selciato",
	"tigre_campana", "tigre_altarino", "tigre_desideri", "tigre_mucchio_a", "tigre_mucchio_b", "tigre_mucchio_c", "tigre_filo_a", "tigre_filo_b"]
## Le quattro case, nell'ordine della pianta. Quella che si ripete sta dalla parte opposta della piazza, allo specchio e con un'altra mano di calce: insieme non si vedono mai.
const CASE: Array[Array] = [["tigre_casa_falegname", 1.0, 0.0], ["tigre_casa_cacciatore", 1.0, 1.0], ["tigre_casa_nonna", 1.0, 0.0], ["tigre_casa_falegname", -1.0, 2.0]]
const MATERIE := {
	"rocca": {"shader": preload("res://shader/rocca.gdshader")},
	# le foglie di bambù: gli stessi ciuffi in MultiMesh delle altre chiome, dal verde cupo dell'ombra al giallo di quelle che stanno per cadere
	"rocca_foglie": {"shader": preload("res://shader/borgo_foglie.gdshader"), "tinta_0": Color(0.150, 0.285, 0.105), "tinta_1": Color(0.255, 0.440, 0.150), "tinta_2": Color(0.420, 0.585, 0.215),
		"tinta_3": Color(0.690, 0.660, 0.300), "tinta_verde": Color(0.340, 0.520, 0.170), "ramo": Color(0.380, 0.480, 0.220), "passa_sole": 0.75, "vento": 1.25},
}

var _occhi: Occhi
var _case := 0
var _ciuffi: Dictionary = {}                      # settore del giro → [posti, dati]: le foglie in cima alle canne, tutte insieme
var _in_ombra: Dictionary = {}                    # copia leggera → le cose uguali che fanno ombra tutte insieme (`_ombre`)


func prepara() -> void:
	var di_che := {"tigre_ciuffo": "rocca_foglie", "tigre_ciuffo_l": "rocca_foglie", "tigre_terra": "rocca_terra", "tigre_cadute": "rocca", "tigre_lume": "rocca"}
	var materie := MATERIE.duplicate()                 # quel che si posa per terra ha una materia sua, che rilegge le pietre del terreno
	materie["rocca_terra"] = {"shader": preload("res://shader/rocca_terra.gdshader"), "strati": Mondo.strati_terreno()}
	for nome in FORME:
		di_che[nome] = "rocca"
		di_che[nome + "_l"] = "rocca"
	Scolpiti.unisci("villaggio_tigre", di_che, materie)
	_occhi = Occhi.new()
	_occhi.name = "Occhi"
	radice.add_child(_occhi)


## La mesh di una `forma` che si vede da vicino (quella con le palpebre che si muovono).
func _vera(g: Node3D) -> Scolpiti:
	return g.get_child(0) as Scolpiti


## I ciuffi di foglie annotati su una forma (a tre a tre: dove nasce, verso dove cresce, e luce dei lumi · quanto sta all'aperto · tinta), da mettere con quelli del vicinato.
func _foglie(nome: String, dove: Vector3, giro: float, settore: int) -> void:
	var nuove := _ciuffi_di(nome, Transform3D(Basis(Vector3.UP, giro), dove))
	if not _ciuffi.has(settore):
		_ciuffi[settore] = nuove
		return
	var g: Array = _ciuffi[settore]
	(g[0] as Array[Transform3D]).append_array(nuove[0])
	var c: PackedColorArray = g[1]
	c.append_array(nuove[1])
	g[1] = c


## I ciuffi annotati di una forma, messi dove sta lei: [posti, dati] per `sciame`.
func _ciuffi_di(nome: String, qui: Transform3D) -> Array:
	var posti: Array[Transform3D] = []
	var dati := PackedColorArray()
	var p := Scolpiti.punti(nome, "ciuffi")
	for i in range(0, p.size(), 3):
		var su := p[i + 1].normalized()
		var x := su.cross(Vector3(0.3, 0.1, 1.0)).normalized().rotated(su, 0.8 * i)
		posti.append(qui * Transform3D(Basis(x, su, x.cross(su)) * p[i + 1].length(), p[i]))
		dati.append(Color(p[i + 2].x, 0.0, p[i + 2].y, p[i + 2].z))
	return [posti, dati]


## Le ombre di tante cose uguali in un disegno solo: `nome` è una copia grossolana, che si vede soltanto come ombra. Erano un terzo dei disegni del villaggio (due per pezzo: il sole ha due mappe).
func _ombre(nome: String, dove: Array[Transform3D]) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Scolpiti.forma(nome)
	mm.instance_count = dove.size()
	for i in range(dove.size()):
		mm.set_instance_transform(i, dove[i])
	var m := MultiMeshInstance3D.new()
	m.name = "Ombre"
	m.multimesh = mm
	var scura := StandardMaterial3D.new()                        # (senza lo shader delle materie: qui conta solo la sagoma)
	scura.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.material_override = scura
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	radice.add_child(m)


## Né una forma né uno sciame fanno più ombra da soli (come `senza_ombra`, che guarda solo le forme).
func _via_ombra(g: Node3D) -> Node3D:
	for s in g.get_children():
		if s is GeometryInstance3D:
			if (s as GeometryInstance3D).cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
				s.free()
			else:
				(s as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return g


## Si segna una cosa che farà ombra insieme alle sue uguali, quando tutto sarà al suo posto.
func _insieme(g: Node3D, nome: String) -> Node3D:
	(_in_ombra.get_or_add(nome, []) as Array).append(g)
	return g


## Quel che è lontano non fa ombra: da vicino ci pensa la copia che si vede solo come ombra.
func _ombra_da_vicino(g: Node3D) -> Node3D:
	for s in g.get_children():
		if s is GeometryInstance3D and (s as GeometryInstance3D).cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
			(s as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return g


func _fumo(nome: String, g: Node3D, taglia: float, specchio := 1.0) -> void:
	for p in Scolpiti.punti(nome, "fumo"):
		var f := Fuoco._fumo(taglia)
		f.amount = 14
		f.position = p * Vector3(specchio, 1, 1)
		g.add_child(f)


## Le case sono tigri accovacciate; fuma la coda. La fucina è una tana col fuoco in fondo alla gola, la sala la tigre che dorme, la pagoda quella che ascolta: le sue due orecchie si voltano verso
## chi cammina (`Occhi.ascolta`).
func edificio(b: Dictionary, w: float, d: float) -> Node3D:
	match String(b.kind):
		"house":
			var c: Array = CASE[_case % CASE.size()]
			_case += 1
			var g := forma(c[0], 0.8, 0.0, 28.0)
			tingi(g, &"tinta", c[2])
			for s: Node3D in g.get_children():
				s.scale.x = c[1]
			_fumo(c[0], g, 0.28, c[1])
			Edifici.luce_notte(Vector3(0, 1.8, 4.9), LUME, 2.6, 8.0, g)                    # dalla porta aperta, sulla soglia (poca: le finestre-occhio devono restare più chiare del muro)
			return g
		"hall":
			var g := forma("tigre_sala", 0.8, 0.0, 30.0)
			Edifici.luce_notte(Vector3(-0.9, 1.7, 4.2), LUME, 1.9, 8.0, g)
			return g
		"forge":
			var g := forma("tigre_fucina", 0.8, 0.0, 28.0)
			Edifici.luce_notte(Vector3(0, 1.5, 2.6), LUME.lerp(Color(1.0, 0.45, 0.12), 0.4), 6.5, 11.0, g)
			_fumo("tigre_fucina", g, 0.24)
			_foglie("tigre_fucina", Vector3(b.x, 0, b.z), float(b.face), 30)
			return g
		"pagoda":
			var g := forma("tigre_pagoda", 0.9, 0.0, 46.0)
			Edifici.luce_notte(Vector3(0, 2.9, 6.2), LUME, 3.4, 13.0, g)                   # dal portico, sul tamburo e sui gradini
			for p in Scolpiti.punti("tigre_pagoda", "orecchie"):
				var o := forma("tigre_pagoda_orecchio", 1.0, 0.0, 46.0)
				o.position = p
				for c: Node3D in o.get_children():                         # la sinistra è la destra allo specchio
					c.scale.x = signf(p.x)
				g.add_child(o)
				_occhi.ascolta(o)
			return g
	return super(b, w, d)


## Le armi su una pelle tesa fra due zanne, le erbe in canne segate, appese in fila come un flauto; e sopra la merce un occhio, che si apre quando ci si ferma.
func banco(ruolo: String) -> Node3D:
	var g := forma("tigre_banco_" + ruolo, 0.8, 0.0, 22.0)
	_occhi.metti(_vera(g), Edifici.luce_notte(Vector3(0, 2.0, 0.5), LUME, 4.0, 7.5, g), false, 7.0)
	return g


## La campana appesa a due canne vive piegate, la tigre-madre col lume in bocca, il ciuffo di bambù dove si incidono i desideri. Dove c'è un occhio appeso, si allarga per chi si ferma lì.
func elemento(tipo: String) -> Node3D:
	var nome := "tigre_" + tipo
	if Scolpiti.forma(nome) == null:
		return super(tipo)                  # quello che non è scolpito qui (lo zoccolo dello stendardo di una casata) resta il pezzo comune
	var g := forma(nome, 0.8, 0.0, 24.0)
	match tipo:
		"campana":
			_occhi.metti(_vera(g), null, false, 7.0)                              # (senza luce vera: con questa sarebbero ventidue)
		"desideri":
			_occhi.metti(_vera(g), Edifici.luce_notte(Vector3(-0.2, 1.9, 1.75), LUME, 3.6, 8.5, g), false, 7.0)
		"altarino":
			Edifici.luce_notte(Vector3(0, 1.25, 1.05), LUME, 2.6, 6.5, g)
	var foglie := _ciuffi_di(nome, Transform3D.IDENTITY)
	if not (foglie[0] as Array).is_empty():
		g.add_child(sciame("tigre_ciuffo", foglie[0], foglie[1], 24.0))
	return g


## Il fianco della tigre, steso per terra: attorno alla statua le lastre sono vere (`tigre_selciato`), il resto lo dipinge il velo sulle pietre del terreno. E dove non passa nessuno, le foglie cadute.
func piazza(dove: Vector3) -> void:
	_metti(senza_ombra(forma("tigre_selciato", 0.8, 0.0, 26.0)), dove)
	velo("tigre_terra")                                 # (senza livelli di dettaglio: è scritto nel .import del modello. Una cosa piatta, per Godot, si può sempre ridurre a niente)
	var posti: Array[Transform3D] = []
	var dati := PackedColorArray()
	for p in Scolpiti.punti("tigre_terra", "foglie"):
		posti.append(Transform3D(Basis(Vector3.UP, posti.size() * 2.4) * p.z, Vector3(p.x, 0, p.y)))
		dati.append(Color(0, 0, 0, 0))
	radice.add_child(sciame("tigre_cadute", posti, dati, 0.0, 45.0))
	_metti(Edifici.centro_piazza(regno, accento), dove)


## Da una casa all'altra, legate alle orecchie di calce sui tetti: corde con strisce di stoffa bianca, canne che suonano, e musetti di carta nera. Di giorno sono lanterne buffe; di notte la carta sparisce e
## restano gli occhi. Nessuna luce vera.
func fili() -> void:
	var dove: Array[Transform3D] = []
	var dati := PackedColorArray()
	var canne := PackedVector3Array()
	# nel file una forma sta in sedici metri dal suo mezzo: i fili si allungano qui
	for filo: Array in [["a", Vector3(0, 5.05, 11.7), 0.0, 1.232], ["a", Vector3(0, 5.05, -13.3), 0.0, 1.232], ["b", Vector3(-18.46, 5.05, 1.5), PI / 2.0, 1.2], ["b", Vector3(18.46, 5.05, 1.5), PI / 2.0, 1.2]]:
		var nome := "tigre_filo_%s" % filo[0]
		var misura: float = filo[3]
		var g := forma(nome, 0.8, 0.0, 24.0)
		for s: GeometryInstance3D in g.get_children():
			s.scale = Vector3.ONE * misura
			s.extra_cull_margin = 0.5
		tingi(g, &"dondola", 1.0)
		_metti(_ombra_da_vicino(g), filo[1], filo[2])
		# i musetti appesi a questo filo (x lungo il filo, y sotto, misura): dondolano con lui perché sanno a che altezza sta
		var teso := Transform3D(Basis(Vector3.UP, filo[2]), filo[1])
		for p in Scolpiti.punti(nome, "appesi"):
			dove.append(teso * Transform3D(Basis(Vector3.UP, 0.7 * sin(dove.size() * 2.3)) * (p.z * misura), Vector3(p.x, p.y, 0) * misura))
			dati.append(Color(0, -p.y / p.z, 0, 0))
			if dove.size() % 3 == 1:
				canne.append(dove[-1].origin)
	_occhi.suonano(canne)
	var lumi := sciame("tigre_lume", dove, dati)
	for m: GeometryInstance3D in lumi.get_children():
		m.set_instance_shader_parameter(&"dondola", 1.0)
		m.extra_cull_margin = 0.5
	_metti(lumi, Vector3.ZERO)


## Quel che sta appoggiato alle mura: le canne tagliate, l'angolo di chi ridipinge le strisce (il gatto ha pestato l'inchiostro), il bersaglio di paglia.
func mucchi() -> void:
	var angoli := [0.5, -0.5, 1.0, -1.0, 2.05, -2.05, 2.7, -2.7, 2.85, -2.85]
	for i in range(angoli.size()):
		var a: float = angoli[i]
		_metti(_ombra_da_vicino(forma("tigre_mucchio_" + ["a", "b", "c"][i % 3], 0.7, 60.0, 18.0)), Vector3(sin(a), 0, cos(a)) * 38.5, a + PI)


func tinte_fiori() -> Array[Color]:
	return [Color(0.94, 0.96, 1.0), Color(0.55, 0.70, 1.0), Color(1.0, 0.76, 0.34)]


## Le canne: otto per tratto. Le strisce vanno via dalla porta grande, cioè dalla testa: a sinistra i tratti sono girati, e se ne vede l'altra faccia. A spicchi di cinque o sei tratti, due forme per
## spicchio, tutte insieme: un disegno per forma invece di uno per tratto.
func mura(angoli: Array) -> bool:
	const COPPIE := [["tigre_mura_a", "tigre_mura_b"], ["tigre_mura_c", "tigre_mura_a"], ["tigre_mura_b", "tigre_mura_c"]]
	var spicchi := {}                                                    # quale spicchio e quale forma → dove
	var tutte: Array[Transform3D] = []
	for k in range(angoli.size()):
		var a := wrapf(float(angoli[k]), -PI, PI)
		var spicchio := int(floor((a + PI) / TAU * 12.0))
		var nome: String = COPPIE[spicchio % 3][k % 2]
		var volta := a if a > 0.0 else a + PI
		var posti: Array[Transform3D] = spicchi.get_or_add([spicchio, nome], [] as Array[Transform3D])
		posti.append(Transform3D(Basis(Vector3.UP, volta), _sul_giro(a)))
		tutte.append(posti[-1])
		_foglie(nome, _sul_giro(a), volta, spicchio / 2)
	for s: Array in spicchi:
		var posti: Array[Transform3D] = spicchi[s]
		var dati := PackedColorArray()
		dati.resize(posti.size())
		dati.fill(Color(0, 0, 0, 0))
		var g := sciame(s[1], posti, dati, 28.0)
		(g.get_child(0) as GeometryInstance3D).lod_bias = 0.8
		radice.add_child(_via_ombra(g))
	_ombre("tigre_mura_ombra", tutte)
	if not await mondo.respira(0.3):
		return false
	return true


func porta(_luce: float, quale: int) -> Node3D:
	if quale == 0:
		var g := forma("tigre_porta", 1.0, 0.0, 48.0)
		Edifici.luce_notte(Vector3(0, 5.0, 7.6), LUME, 4.2, 14.0, g)                   # quello che gli occhi mandano sulla strada (dietro, la pedana ha i suoi lumi scritti nei punti)
		_occhi.metti(_vera(g), null, false)
		return g
	var l := forma("tigre_porta_lato", 0.9, 0.0, 40.0)
	_occhi.metti(_vera(l), null, false)
	return l


func torre(_alta: float, _quale: int) -> Node3D:
	return _insieme(_via_ombra(forma("tigre_torre", 0.8, 0.0, 34.0)), "tigre_torre_l")


## Da che parte guarda un occhio appeso finché non passa nessuno: quelli lungo la strada guardano la strada, quelli della piazza la statua.
func _guarda(quale: int) -> float:
	var p := Vector3(float(pianta.lanterns[quale][0]), 0, float(pianta.lanterns[quale][1]))
	return atan2(-p.x, 0.0) if p.z > 12.0 else atan2(-p.x, -7.0 - p.z)


func lanterna(quale: int) -> Node3D:
	var fuori := Node3D.new()                                            # (il giro lo azzera chi la mette al suo posto)
	var g := _insieme(_via_ombra(forma("tigre_lanterna", 1.2, 120.0, 20.0)), "tigre_lanterna_l")
	g.rotation.y = _guarda(quale)
	fuori.add_child(g)
	_occhi.metti(_vera(g), Edifici.luce_notte(Vector3(0, 1.62, 0), LUME, 6.5, 10.0, g))
	g.add_child(Edifici.falene(Vector3(0, 1.7, 0)))
	return fuori


func bandiere() -> void:
	for sx in [-1.0, 1.0]:
		var dove := Vector3(sx * 10.6, 0, 36.2)
		_metti(forma("tigre_bandiera", 1.0, 0.0, 30.0), dove, sx * -0.35)
		_foglie("tigre_bandiera", dove, sx * -0.35, 4 if sx > 0.0 else 3)
	for i in range(pianta.lanterns.size()):
		_foglie("tigre_lanterna", Vector3(float(pianta.lanterns[i][0]), 0, float(pianta.lanterns[i][1])), _guarda(i), 20 + i / 4)
	for k in _ciuffi:
		radice.add_child(_ombra_da_vicino(sciame("tigre_ciuffo", _ciuffi[k][0], _ciuffi[k][1], 30.0)))
	_ciuffi.clear()
	for nome: String in _in_ombra:                                       # (tutto è al suo posto: si raccolgono le ombre)
		var dove: Array[Transform3D] = []
		for n: Node3D in _in_ombra[nome]:
			dove.append(n.transform if n.get_parent() == radice else (n.get_parent() as Node3D).transform * n.transform)
		_ombre(nome, dove)
	_in_ombra.clear()
