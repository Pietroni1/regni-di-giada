class_name Ombre
extends RefCounted
## I morti velati nello stile antico (1 gennaio): chi non ha avuto sepoltura, o nessuno che lo ricordi. Scolpiti in tools/effetti/creature_ombre.py, che racconta anche di che cosa è fatto ognuno.
##   ombra_cripta    la Velata: il sudario annodato sopra il capo e chiuso alla rovescia, le costole nude, una maschera senza bocca con un occhio solo aperto
##   velo_spore      una sposa che nessuno è venuto a prendere: il velo è micelio, il cappuccio ha messo le lamelle, e dov'era il cuore c'è ancora un lume
##   anima_miraggio  chi è morto di sete: fasce avvolte sul niente, e dalla cappa vuota esce sabbia
##   dama_luna       Lian, che ha detto di no: la maschera rotta, i capelli, il pezzo di luna che manca alla Porta, e i nomi cuciti sotto l'orlo
## E le armi dei caduti dell'Altopiano (`CADUTI`): le muove `Famiglie.ArmaErrante`, qui c'è di che cosa sono fatte.
## Stanno sospesi, e si muovono per quello che gli resta indietro: ogni stoffa è una `Sciolta`, un peso appeso che ricade quando il braccio si alza e arriva tardi quando la figura scatta.

const FILE := "creature_ombre"
const STOFFA := "res://shader/creatura_antica_ombre.gdshader"
const CHI := {
	"ombra_cripta": {
		"forma": "cripta", "molla": 46.0, "aria": 7.0, "tiene": [-0.85, 0.12, -0.78, 0.16], "cima": 2.24,
		"veste": {"prima": [Color("74716a"), 0.0, 0.0, 0.0, 6], "seconda": [Color("b49c70"), 0.0, 0.0, 0.0, 5], "terza": [Color("8a6a34"), 0.7, 0.2, 0.0, 0], "macchia": Color("2a2118"), "macchie": 0.35, "marcio": 0.8, "strappi": 0.55, "sventola": 0.025},
		"capo": {"prima": [Color("74716a"), 0.0, 0.0, 0.0, 6], "seconda": [Color("d0bc94"), 0.0, 0.3, 0.0, 7], "terza": [Color("9a50ff"), 0.0, 0.0, 2.2, 9], "macchia": Color("2e2016"), "macchie": 0.4, "marcio": 0.8, "strappi": 0.5, "sventola": 0.02},
	},
	"velo_spore": {
		"forma": "spore", "molla": 30.0, "aria": 6.5, "tiene": [-0.80, 0.10, -0.72, 0.14], "cima": 2.12,
		"veste": {"prima": [Color("8c8a74"), 0.0, 0.0, 0.0, 6], "seconda": [Color("9a7448"), 0.0, 0.0, 0.0, 0], "terza": [Color("2cb096"), 0.0, 0.0, 1.0, 9], "macchia": Color("2c2c1e"), "macchie": 0.25, "marcio": 0.7, "strappi": 0.55, "sventola": 0.03},
		"capo": {"prima": [Color("a8a48c"), 0.0, 0.0, 0.0, 6], "seconda": [Color("9a7448"), 0.0, 0.0, 0.0, 0], "terza": [Color("2cb096"), 0.0, 0.0, 1.0, 9], "macchia": Color("30301f"), "macchie": 0.3, "marcio": 0.5, "strappi": 0.5, "sventola": 0.03},
		"braccia": {"prima": [Color("8c8a74"), 0.0, 0.0, 0.0, 6], "seconda": [Color("7a6444"), 0.0, 0.0, 0.0, 3], "terza": [Color("8a1810"), 0.0, 0.0, 0.0, 1], "macchia": Color("2c2c1e"), "macchie": 0.25, "marcio": 0.6, "strappi": 0.55, "sventola": 0.03},
	},
	"anima_miraggio": {
		"forma": "miraggio", "molla": 60.0, "aria": 8.0, "tiene": [-1.20, 0.10, -0.50, 0.20], "cima": 2.12,
		"veste": {"prima": [Color("a08860"), 0.0, 0.0, 0.0, 6], "seconda": [Color("a05a30"), 0.7, 0.3, 0.0, 0], "terza": [Color("d0964c"), 0.0, 0.0, 0.5, 9], "macchia": Color("3a2818"), "macchie": 0.3, "marcio": 0.35, "strappi": 0.6, "sventola": 0.05, "svelto": 3.0, "cade": 1.1},
		"braccia": {"prima": [Color("a08860"), 0.0, 0.0, 0.0, 6], "seconda": [Color("6a4a30"), 0.0, 0.0, 0.0, 5], "terza": [Color("d0964c"), 0.0, 0.0, 0.5, 9], "macchia": Color("3a2818"), "macchie": 0.3, "marcio": 0.35, "strappi": 0.6, "sventola": 0.05, "svelto": 3.0, "cade": 1.1},
	},
	"dama_luna": {
		"forma": "dama", "molla": 13.0, "aria": 4.2, "tiene": [-0.98, 0.26, -0.50, 0.54], "cima": 2.56, "fondo": -2.75,
		"veste": {"prima": [Color("303f7c"), 0.0, 0.2, 0.0, 6], "seconda": [Color("8595c2"), 0.0, 0.0, 0.0, 6], "terza": [Color("701422"), 0.0, 0.0, 0.0, 6], "macchia": Color("0c0f1c"), "macchie": 0.3, "marcio": 0.35, "strappi": 0.45, "sventola": 0.035, "svelto": 0.35, "cade": 0.9, "fitto": 93.0},
		"manto": {"prima": [Color("303f7c"), 0.0, 0.2, 0.0, 6], "seconda": [Color("8595c2"), 0.0, 0.0, 0.0, 6], "terza": [Color("701422"), 0.0, 0.0, 0.0, 6], "macchia": Color("0c0f1c"), "macchie": 0.3, "marcio": 0.45, "strappi": 0.55, "sventola": 0.045, "svelto": 0.35, "cade": 0.9, "fitto": 93.0, "lune": 15.0},
		"capo": {"prima": [Color("2e2c42"), 0.0, 0.5, 0.0, 6], "seconda": [Color("d8e0f4"), 0.0, 0.4, 0.0, 5], "terza": [Color("8cb8ff"), 0.0, 0.0, 2.0, 9], "macchia": Color("14131c"), "macchie": 0.3, "marcio": 0.0, "strappi": 0.5, "sventola": 0.04, "svelto": 0.35, "fitto": 93.0},
		"pietra": {"prima": [Color("98a8d8"), 0.0, 0.3, 0.0, 0], "seconda": [Color("d8a040"), 0.7, 0.3, 0.0, 0], "terza": [Color("8cb8ff"), 0.0, 0.0, 1.6, 9], "macchia": Color("20243a"), "macchie": 0.5, "strappi": 0.0, "fitto": 93.0},
		"mani": {"prima": [Color("98a8d8"), 0.0, 0.5, 0.0, 2], "seconda": [Color("d8e0f4"), 0.0, 0.4, 0.0, 5], "macchia": Color("15171f"), "macchie": 0.6, "strappi": 0.0, "fitto": 93.0},
	},
}

## Le armi dei caduti. Una mesh per l'asta col suo elmo, una per tutto quello che ci hanno appeso o piantato (telo, traversa, frecce, piastrine, fasce), una per lama; e la mano che non ha mollato.
const CADUTI := {
	"ferro": {"prima": [Color("84868c"), 0.7, 0.3, 0.0, 0], "seconda": [Color("80664c"), 0.0, 0.0, 0.0, 6], "terza": [Color("3f7cff"), 0.0, 0.0, 2.2, 9], "macchia": Color("1c130c"), "macchie": 0.2, "marcio": 0.3, "strappi": 0.5, "sventola": 0.02, "fitto": 54.0},
	"ferro_rosso": {"prima": [Color("84868c"), 0.7, 0.3, 0.0, 0], "seconda": [Color("80664c"), 0.0, 0.0, 0.0, 6], "terza": [Color("ff4418"), 0.0, 0.0, 2.2, 9], "macchia": Color("1c130c"), "macchie": 0.2, "marcio": 0.3, "strappi": 0.5, "sventola": 0.02, "fitto": 54.0},
	"mano": {"prima": [Color("c4b084"), 0.0, 0.0, 0.0, 5], "seconda": [Color("80664c"), 0.0, 0.0, 0.0, 6], "terza": [Color("3f7cff"), 0.0, 0.0, 2.2, 9], "macchia": Color("1c130c"), "macchie": 0.2, "marcio": 0.3, "strappi": 0.5, "sventola": 0.02, "fitto": 54.0},
	"asta": {"prima": [Color("787a80"), 0.7, 0.3, 0.0, 0], "seconda": [Color("c4b084"), 0.0, 0.0, 0.0, 5], "terza": [Color("ff4418"), 0.0, 0.0, 2.4, 9], "macchia": Color("18100a"), "macchie": 0.5, "strappi": 0.0, "fitto": 48.0},
	"telo": {"prima": [Color("963a28"), 0.0, 0.0, 0.0, 6], "seconda": [Color("b09a74"), 0.0, 0.0, 0.0, 6], "terza": [Color("8a6840"), 0.0, 0.0, 0.0, 3], "macchia": Color("180c08"), "macchie": 0.3, "marcio": 0.75, "strappi": 0.6, "sventola": 0.07, "svelto": 1.1, "fitto": 48.0, "rovescio": 0.8,
			"stemma": Vector3(0.0, 2.10, 0.56), "arde": Color("ff5a1c")},
}


## Chi non ha una ricetta sua (un `model: 'shade'` nuovo nei dati) è una Velata della Cripta.
static func crea(ty: String, scala: float) -> Personaggio:
	if not CHI.has(ty):
		ty = "ombra_cripta"
	var p: Velata = Dama.new() if ty == "dama_luna" else Velata.new()
	p.monta(ty, CHI[ty], scala)
	return p


static func stoffa(nome: String, r: Dictionary) -> ShaderMaterial:
	var m := CreatureAntiche.materia(nome, r, true)
	m.shader = load(STOFFA)
	return m


static func caduto(forma: String, materia: String, dove: Node3D, ombra := true) -> MeshInstance3D:
	return CreatureAntiche.metti(FILE, forma, stoffa("caduti:" + materia, CADUTI[materia]), dove, Vector3.ZERO, Vector3.ZERO, ombra)


static var _fredda: ShaderMaterial

## Il fuoco fatuo al posto del braccio: la fiamma del gioco, tinta nei vertici. Parte dall'origine ed è alta quanto la scala del nodo.
static func fatuo(c: Color) -> MeshInstance3D:
	var k := "ombre:fatuo:" + c.to_html()
	if not Mostri._mesh.has(k):
		var d := QuadMesh.new().get_mesh_arrays()
		var l := c.srgb_to_linear()
		d[Mesh.ARRAY_COLOR] = PackedColorArray([l, l, l, l])
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, d)
		Mostri._mesh[k] = m
	var f := MeshInstance3D.new()
	f.mesh = Mostri._mesh[k]
	if _fredda == null:
		_fredda = Antico.fiamma().duplicate()
		_fredda.set_shader_parameter("forza", 1.0)
		_fredda.set_shader_parameter("cuore", 0.12)          # fredda e fonda: il mezzo resta blu
	f.material_override = _fredda
	f.extra_cull_margin = 1.0
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return f


# ------------------------------------------------------------------ quello che resta indietro
## Una stoffa (o una ciocca, una catena) appesa a un nodo: il suo fondo è un peso legato con una molla, che l'aria trattiene. Il risultato va allo shader (`tira`), che sposta ogni punto quanto è sciolto.
class Sciolta:
	var mesh: MeshInstance3D
	var giu := Vector3.DOWN          # da che parte pende com'è scolpita
	var lunga := 1.0                 # quanto è lunga la parte che pende, in metri della forma
	var molla := 46.0
	var aria := 7.0
	var da := Vector3.ZERO           # dov'è appesa, se non è l'origine della mesh
	var pesa := 1.0                  # 0: è posata in terra, non pende più
	var _era := Vector3.ZERO
	var _resta := Vector3.ZERO
	var _va := Vector3.ZERO
	var _nata := false

	func _init(m: MeshInstance3D, quanto: float, molla_: float, aria_: float, verso := Vector3.DOWN) -> void:
		mesh = m
		lunga = quanto
		molla = molla_
		aria = aria_
		giu = verso
		m.extra_cull_margin = quanto

	func muovi(dt: float) -> void:
		var tr := Ombre.posto(mesh)
		var base := tr.basis.orthonormalized().transposed()
		var taglia := tr.basis.get_scale().y
		mesh.set_instance_shader_parameter("tira", (base * Vector3.DOWN - giu) * lunga * pesa + base * indietro(tr * (da + giu * lunga * 0.6), taglia, dt) / taglia * pesa)

	## Quanto è rimasto indietro il peso (nel mondo), con l'attacco arrivato in `dove`.
	func indietro(dove: Vector3, taglia: float, dt: float) -> Vector3:
		var passo := dove - _era
		_era = dove
		if not _nata or passo.length() > 1.6 * taglia:          # appena nata, o portata altrove: non si tira dietro mezza mappa
			_nata = true
			_resta = Vector3.ZERO
			_va = Vector3.ZERO
			return _resta
		var d := minf(dt, 0.05)
		_resta -= passo
		_va += (_resta * -molla - _va * aria) * d
		_resta = (_resta + _va * d).limit_length(0.55 * lunga * taglia)
		return _resta


## Dove sta un nodo, anche prima che la figura sia nel mondo.
static func posto(n: Node3D) -> Transform3D:
	if n.is_inside_tree():
		return n.global_transform
	var t := n.transform
	var su := n.get_parent_node_3d()
	while su != null:
		t = su.transform * t
		su = su.get_parent_node_3d()
	return t


# ------------------------------------------------------------------ la figura
class Velata:
	extends Mostri.Fluttuante
	const SPALLA := Vector3(0.27, 1.42, 0.0)
	const COLLO := Vector3(0, 1.66, 0.02)
	const ARTIGLI := Vector3(0, -0.8, 0)
	const LATI := ["destra", "sinistra"]
	var figura: Node3D
	var capo: Node3D                     # dove il collo si china
	var braccia: Array[Node3D] = []      # le spalle: destra, sinistra
	var sciolte: Array[Sciolta] = []
	var tiene := [-0.55, 0.15, -0.55, 0.15]          # come tiene le braccia: avanti e in fuori, destra e sinistra
	var fondo := -1.9                    # quanto giù la porta il suolo, quando muore
	var _acceso := 1.0
	var _molla := 46.0
	var _aria := 7.0

	func monta(ty: String, r: Dictionary, sc: float) -> void:
		scala = sc
		quota = 0.15 * sc
		altezza = 2.05 * sc
		set_meta("cima", float(r.cima) * sc)
		tiene = r.tiene
		fondo = r.get("fondo", fondo)
		_molla = r.molla
		_aria = r.aria
		perno = Node3D.new()
		add_child(perno)
		figura = Node3D.new()
		figura.scale = Vector3.ONE * sc
		perno.add_child(figura)
		capo = Node3D.new()
		capo.position = COLLO
		figura.add_child(capo)
		for s in [-1.0, 1.0]:
			var spalla := Node3D.new()
			spalla.position = SPALLA * Vector3(s, 1, 1)
			figura.add_child(spalla)
			braccia.append(spalla)
		_vesti(ty, r)
		CreatureAntiche.imposta(self, "fase", fase / TAU)
		anima(0.0)

	func _vesti(ty: String, r: Dictionary) -> void:
		var veste := Ombre.stoffa(ty, r.veste)
		var maniche := Ombre.stoffa(ty + ":braccia", r.braccia) if r.has("braccia") else veste
		_appendi(r.forma + "_corpo", veste, figura, 0.95)
		_appendi(r.forma + "_testa", Ombre.stoffa(ty + ":capo", r.capo) if r.has("capo") else veste, capo, 0.60, 1.2)
		for i in range(2):
			_appendi(r.forma + "_" + LATI[i], maniche, braccia[i], float(r.get("manica", 0.34)), 1.6, Vector3(0, 0, -1), false)

	## Un pezzo che ha qualcosa di sciolto: `lunga` quanto pende, `tesa` quanto torna svelto al suo posto.
	func _appendi(nome: String, mat: Material, su: Node3D, lunga: float, tesa := 1.0, giu := Vector3.DOWN, ombra := true) -> void:
		sciolte.append(Sciolta.new(CreatureAntiche.metti(FILE, nome, mat, su, Vector3.ZERO, Vector3.ZERO, ombra), lunga, _molla * tesa, _aria * sqrt(tesa), giu))

	func punta() -> Vector3:
		# gli artigli: quelli della destra, o in mezzo alle due mani se colpisce con entrambe
		var q := braccia[0].transform * ARTIGLI
		if gesto != "attacco":
			q = (q + braccia[1].transform * ARTIGLI) * 0.5
		return perno.transform * figura.transform * q

	func anima(dt: float) -> void:
		_atteggia()
		for s in sciolte:
			s.muovi(dt)
		var lume := 1.0 - smoothstep(0.0, 0.7, fine)          # chi muore si spegne prima di sparire
		if lume != _acceso:
			_acceso = lume
			CreatureAntiche.imposta(self, "desta", lume)

	func _atteggia() -> void:
		var su := sin(t * 1.5 + fase) * 0.08 * scala
		var corre := clampf(vel / 6.0, 0.0, 1.0)
		if morto:
			# le braccia ricadono, la testa si china e il suolo la inghiotte
			perno.transform = _da.interpolate_with(Transform3D(Basis.from_scale(Vector3(1.2, 0.8, 1.2)), Vector3(_da.origin.x, fondo * scala, _da.origin.z)), fine * fine)
			capo.rotation.x = lerpf(capo.rotation.x, 0.7, minf(1.0, fine * 1.5))
			for i in range(2):
				braccia[i].rotation.x = lerpf(braccia[i].rotation.x, -0.1, minf(1.0, fine * 1.5))
				braccia[i].rotation.z = lerpf(braccia[i].rotation.z, -0.12 if i == 0 else 0.12, minf(1.0, fine * 1.5))
			return
		var alza := 0.0
		var avanza := 0.0
		var china := 0.0
		var torce := 0.0
		var testa := 0.0
		# braccia: a riposo avanti, con gli artigli che si muovono piano. [destra, sinistra]: su e giù, in fuori
		var avanti := [0.0, 0.0]
		var fuori := [0.0, 0.0]
		for i in range(2):
			avanti[i] = float(tiene[i * 2]) - corre * 0.4 + sin(t * 2.0 + fase + i) * 0.08
			fuori[i] = float(tiene[i * 2 + 1]) + 0.1 * sin(t * 1.3 + i)
		match gesto:
			"attacco":
				# l'artigliata: la destra sale dietro la spalla torcendo il busto, poi strappa dall'alto fin oltre il fianco opposto
				alza = 0.16 * carica - 0.12 * affondo
				avanza = -0.28 * carica + 0.7 * affondo
				china = -0.2 * carica + 0.5 * affondo + 0.12 * oscilla
				torce = -0.5 * carica + 0.55 * affondo
				testa = 0.15 * carica - 0.25 * affondo
				avanti[0] = _tre(avanti[0], -3.0, -1.75) + 1.2 * segue
				fuori[0] = _tre(fuori[0], 0.4, -0.15) - 0.45 * segue
				avanti[1] = _tre(avanti[1], -1.05, 0.35)
				fuori[1] = _tre(fuori[1], 0.1, 0.5)
			"attacco_2":
				# la tenaglia: si alza spalancando le braccia, poi le richiude davanti a sé
				alza = 0.26 * carica - 0.1 * affondo
				avanza = -0.2 * carica + 0.75 * affondo
				china = -0.28 * carica + 0.42 * affondo + 0.1 * oscilla
				testa = -0.3 * carica + 0.1 * affondo
				for i in range(2):
					avanti[i] = _tre(avanti[i], -1.3, -1.45)
					fuori[i] = _tre(fuori[i], 1.55, -0.42)
			"lancio":
				# l'invocazione: le mani al cielo, il capo rovesciato, sale piano; poi abbatte le braccia
				var p := _attesa()
				alza = (0.15 + 0.35 * p) * carica - 0.16 * affondo
				avanza = 0.35 * affondo
				china = -0.16 * carica + 0.5 * affondo + 0.12 * oscilla
				testa = -0.55 * carica + 0.3 * affondo
				for i in range(2):
					avanti[i] = _tre(avanti[i], -2.75, -0.8) + 0.05 * carica * p * sin(t * 38.0 + i * 2.0)
					fuori[i] = _tre(fuori[i], 0.5 + 0.12 * sin(t * 2.2), 0.3)
		perno.scale = Vector3.ONE
		perno.position = Vector3(0, quota + su + alza * scala, (avanza - 0.12 * urto) * scala)
		perno.rotation = Vector3(corre * 0.3 + china - urto * 0.3, torce, urto * 0.2 * urto_lato)
		capo.rotation.x = testa + sin(t * 0.7 + fase) * 0.05 - urto * 0.25
		for i in range(2):
			braccia[i].rotation.x = avanti[i]
			braccia[i].rotation.z = (-1.0 if i == 0 else 1.0) * (float(fuori[i]) + 0.25 * urto)


# ------------------------------------------------------------------ Lian, la Dama della Luna
## Gli stessi gesti, ma tutto le va dietro piano, come quando era nell'acqua: gli strati, le maniche che arrivano in terra, i capelli. Le mani stanno dentro le maniche ed escono solo per colpire;
## la falce la segue con un po' di ritardo, e il pezzo rotto si stacca mentre si prepara e torna al suo posto col colpo.
class Dama:
	extends Velata
	const LUNA := Vector3(0, 1.735, -0.30)          # il mezzo della falce, e dove sta il pezzo staccato (creature_ombre.py: FALCE, SCHEGGIA)
	const PEZZO := Vector3(0.205, 0.560, 0.0)
	const DENTRO := 0.34                            # quanto le mani rientrano nelle maniche
	const NUCA := Vector3(0, 0.05, -0.13)           # da dove scendono i capelli
	var falce: Node3D
	var scheggia: Node3D
	var mani: Array[Node3D] = []
	var _nuca: Node3D
	var _segue: Sciolta

	func _vesti(ty: String, r: Dictionary) -> void:
		var veste := Ombre.stoffa(ty, r.veste)
		var testa := Ombre.stoffa(ty + ":capo", r.capo)
		var pietra := Ombre.stoffa(ty + ":pietra", r.pietra)
		_appendi("dama_veste", veste, figura, 1.0, 1.5)
		_appendi("dama_manto", Ombre.stoffa(ty + ":manto", r.manto), figura, 1.3)
		_appendi("dama_testa", testa, capo, 0.6, 1.6)
		_nuca = Node3D.new()
		_nuca.position = NUCA
		capo.add_child(_nuca)
		_appendi("dama_chioma", testa, _nuca, 1.45, 0.9)
		sciolte[-1].mesh.position = -NUCA
		falce = Node3D.new()
		falce.position = LUNA
		figura.add_child(falce)
		_segue = Sciolta.new(CreatureAntiche.metti(FILE, "dama_falce", pietra, falce, -LUNA), 0.5, 34.0, 6.0)
		scheggia = CreatureAntiche.metti(FILE, "dama_scheggia", pietra, falce, PEZZO, Vector3.ZERO, false)
		for i in range(2):
			_appendi("dama_manica_" + LATI[i], veste, braccia[i], 0.94, 1.3, Vector3(0, 0, -1), false)
			mani.append(CreatureAntiche.metti(FILE, "dama_mano_" + LATI[i], Ombre.stoffa(ty + ":mani", r.mani), braccia[i], Vector3(0, DENTRO, 0), Vector3.ZERO, false))

	func anima(dt: float) -> void:
		_nuca.rotation.x = -0.85 * capo.rotation.x          # il capo si rovescia, i capelli restano posati sullo strascico
		super.anima(dt)
		var tr := Ombre.posto(figura)
		var base := tr.basis.orthonormalized().transposed()
		var resta := base * _segue.indietro(tr * LUNA, scala, dt) / scala
		falce.position = LUNA + (resta * 0.45).limit_length(0.16)
		falce.rotation = Vector3(resta.z * 0.5, resta.x * 0.4, 0.05 * sin(t * 0.43 + fase) - resta.x * 0.5 + (0.9 * fine if morto else 0.0))
		# il pezzo: un palmo fuori posto quando è quieta, lontano mentre si carica, di colpo a casa quando arriva a segno; se muore cade per conto suo
		var via := 0.03 + 0.012 * sin(t * 1.1 + fase) + 0.34 * carica - 0.03 * affondo + 0.5 * fine
		scheggia.position = PEZZO + PEZZO.normalized() * via + Vector3(0.10 * carica, -0.9 * fine * fine, 0.10 * carica)
		scheggia.rotation = Vector3(0.5 * carica + 2.0 * fine, 0.9 * carica, 0.05 * sin(t * 0.9) - 0.7 * carica + 1.5 * fine)
		for i in range(2):
			var esce := _tre(0.0, 1.0, 1.0) * (1.0 if i == 0 or gesto != "attacco" else 0.45)
			mani[i].position.y = DENTRO * (1.0 - esce)
