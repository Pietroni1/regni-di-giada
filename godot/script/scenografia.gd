class_name Scenografia
extends RefCounted
## Scenografia del mondo aperto (shared/scenografia.js → gioco.json `SCENOGRAFIA`: [tipo, x, z, rot, scala]): gli oggetti
## sparsi che danno l'atmosfera. Alberi morti, ceppi, lapidi storte, ossa e carcasse, colonne e archi in rovina, statue
## consumate con la ciotola del fuoco, pietre con le rune che di notte si accendono, spaventapasseri, edicole con le
## candele, lanterne appese ai pali lungo le strade, gabbie di ferro, carri abbandonati, stendardi laceri; sull'Altopiano
## le spade giganti e le lance infisse del vecchio campo di battaglia.
## Le forme sono scolpite (Scolpiti, Statue): ognuna è una mesh a sé, coi suoi livelli di dettaglio, e le copie uguali si disegnano insieme. Quel che resta
## fatto da codice con gli attrezzi di Edifici si fonde per materiale, zolla per zolla (64 m). Tutto sparisce oltre `VISTA`.
## Gli ostacoli li mette il server dalle stesse voci (SCENA_TIPI). `posatoi`: dove si posano i corvi.
## Le estrazioni di `rng` non si toccano, nemmeno quelle che non servono più (`_salta`): nelle Vestigia un generatore solo serve tutti gli oggetti in fila, e
## una in meno sposterebbe quelli dopo. Il caso che serve in più viene da `_a_parte`.

const VISTA := 190.0
const ZOLLA := 64.0
const FONDO := 0.6                # al più quanto si affonda un oggetto per posarlo su un pendio, in metri: meglio una radice in aria che un albero sepolto
const MANICHE: Array[Vector3] = [Vector3(-0.42, 1.625, -0.01), Vector3(-0.61, 1.515, -0.005), Vector3(0.42, 1.72, 0.015), Vector3(0.62, 1.685, 0.03)]      ## dentro l'orlo delle maniche dello spaventapasseri
const GIACE := [1.0, 0.85]         # la "posa" di chi è sdraiato a terra
const GANCIO := Vector3(0.013, 3.045, 0.98)      # il cappio del palo (Scolpiti "palo"): lì si appendono lanterne e gabbie

static var posatoi: Array[Vector3] = []          # punti alti dove i corvi stanno appollaiati (corvi.gd)
static var cupi: Array[Vector3] = []             # i posti più cupi (carcasse, archi, statue): sopra ci girano gli stormi


## `respira` (facoltativa, Mondo.respira): chiamata ogni tanto con la parte già fatta; se torna falso si smette.
static func crea(mondo: Node3D, respira := Callable()) -> void:
	posatoi.clear()
	cupi.clear()
	var zolle := {}
	var n := 0
	var tutti: Array = Dati.gioco.get("SCENOGRAFIA", [])
	for v in tutti:
		n += 1
		if respira.is_valid() and not await respira.call(0.5 * n / tutti.size()):
			for chiave in zolle:
				zolle[chiave].free()
			return
		var x := float(v[1])
		var z := float(v[2])
		var chiave := Vector2i(floori(x / ZOLLA), floori(z / ZOLLA))
		if not zolle.has(chiave):
			var radice := Node3D.new()
			radice.name = "Scena_%d_%d" % [chiave.x, chiave.y]
			zolle[chiave] = radice
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("%s%d" % [v[0], n])
		var ogg := _fai(String(v[0]), rng)
		if ogg == null:
			continue
		var y := Dati.altezza_terreno(x, z)
		ogg.position = Vector3(x, y - 0.06, z)
		ogg.rotation.y = float(v[3])
		ogg.scale = Vector3.ONE * float(v[4])
		(zolle[chiave] as Node3D).add_child(ogg)
		posa(ogg, Dati.altezza_terreno)
		if Scolpiti.neve(x, z) > 0.45:
			for q in ogg.find_children("*", "MeshInstance3D", true, false):
				(q as MeshInstance3D).material_override = Scolpiti.innevata((q as MeshInstance3D).material_override)
		# le luci vere e le falene restano fuori dalla fusione (non sono mesh): qui si annotano i posatoi dei corvi
		for p in ogg.get_meta("posatoi", []):
			posatoi.append(ogg.transform * (p as Vector3))
		if ogg.has_meta("cupo"):
			cupi.append(Vector3(x, y, z))
	var fatte := 0
	for chiave in zolle:
		var radice: Node3D = zolle[chiave]
		Edifici.fondi(radice, VISTA)
		mondo.add_child(radice)
		fatte += 1
		if respira.is_valid() and not await respira.call(0.5 + 0.5 * fatte / zolle.size()):
			for altra in zolle.values().slice(fatte):
				altra.free()
			return


## Posa un oggetto sul terreno vero, quando è già al suo posto: `quota(x, z)` è l'altezza del terreno in quelle coordinate. Ogni forma sa dove tocca terra (Scolpiti,
## punti "piede"): affonda finché quei punti toccano, così in pendenza non se ne vede il sotto.
##   meta "posa"      [quanto si piega col pendio (0 = resta dritto, 1 = giace, come le ossa), quanta parte dei suoi punti deve toccare, al più quanto affonda (metri)];
##                    chi non ce l'ha: [0, 1, FONDO]
##   meta "a_terra"   i pezzi sparsi (le lapidi di un gruppo, i blocchi caduti): ognuno si posa per conto suo sul terreno che ha sotto, con la sua "posa"
static func posa(ogg: Node3D, quota: Callable) -> void:
	var sopra: float = ogg.position.y - float(quota.call(ogg.position.x, ogg.position.z))
	var sparsi: Array = ogg.get_meta("a_terra", [])
	ogg.transform = _adagia(ogg.transform, _piede(ogg, sparsi), ogg.get_meta("posa", [0.0, 1.0]), quota)
	var pos: Array = ogg.get_meta("posatoi", [])
	for pezzo: Node3D in sparsi:
		var prima := pezzo.transform
		var t := ogg.transform * prima
		t.origin.y = float(quota.call(t.origin.x, t.origin.z)) + sopra + prima.origin.y * ogg.scale.y
		pezzo.transform = ogg.transform.affine_inverse() * _adagia(t, _piede(pezzo, []), pezzo.get_meta("posa", [0.0, 1.0]), quota)
		for i: int in pezzo.get_meta("posatoi_suoi", []):          # i posatoi che stanno su questo pezzo si spostano con lui
			pos[i] = pezzo.transform * (prima.affine_inverse() * (pos[i] as Vector3))


## I punti con cui un nodo tocca terra, nel suo spazio: quelli della sua forma e delle forme che porta con sé, meno i pezzi sparsi e ciò che è posato su altro (i ceri sui
## gradini dell'edicola).
static func _piede(nodo: Node3D, sparsi: Array, qui := Transform3D.IDENTITY) -> Array[Vector3]:
	var r: Array[Vector3] = []
	if nodo is Scolpiti and qui.origin.y < 0.1:
		for p in Scolpiti.punti((nodo as Scolpiti).quale, "piede"):
			r.append(qui * p)
	for f in nodo.get_children():
		if f is Node3D and not f in sparsi:
			r.append_array(_piede(f, sparsi, qui * (f as Node3D).transform))
	return r


## Piega e affonda: `come` è la meta "posa".
static func _adagia(t: Transform3D, piede: Array[Vector3], come: Array, quota: Callable) -> Transform3D:
	if float(come[0]) > 0.0:
		var alza := t.origin.y - float(quota.call(t.origin.x, t.origin.z))
		var piano := _pendio(t, piede, quota)
		t.basis = Basis.IDENTITY.slerp(piano[0], float(come[0])) * t.basis
		if float(come[0]) >= 1.0:
			t.origin.y = float(piano[1]) + alza
	var stacchi: Array[float] = []
	for p in piede:
		var w := t * p
		stacchi.append(w.y - float(quota.call(w.x, w.z)))
	if not stacchi.is_empty():
		stacchi.sort()
		t.origin.y -= clampf(stacchi[roundi(float(come[1]) * (stacchi.size() - 1))] + 0.01, 0.0, float(come[2]) if come.size() > 2 else FONDO)
	return t


## Il terreno sotto un oggetto, come piano: [di quanto è inclinato (al più quaranta gradi), quant'è alto all'origine]. Passa in mezzo ai punti d'appoggio; per chi non ne ha,
## la pendenza che c'è attorno.
static func _pendio(t: Transform3D, piede: Array[Vector3], quota: Callable, passo := 0.9) -> Array:
	var punti: Array[Vector3] = []
	for p in (piede if piede.size() > 5 else ([Vector3(passo, 0, 0), Vector3(-passo, 0, 0), Vector3(0, 0, passo), Vector3(0, 0, -passo)] as Array[Vector3])):
		var w := t * p - t.origin
		punti.append(Vector3(w.x, float(quota.call(t.origin.x + w.x, t.origin.z + w.z)), w.z))
	# il piano y = a x + b z + c che sbaglia meno
	var m := Vector3.ZERO
	for p in punti:
		m += p / float(punti.size())
	var xx := 0.0
	var zz := 0.0
	var xz := 0.0
	var xy := 0.0
	var zy := 0.0
	for p in punti:
		var d := p - m
		xx += d.x * d.x
		zz += d.z * d.z
		xz += d.x * d.z
		xy += d.x * d.y
		zy += d.z * d.y
	var det := xx * zz - xz * xz
	if det < 0.000001:
		return [Basis.IDENTITY, m.y]
	var a := (xy * zz - zy * xz) / det
	var b := (zy * xx - xy * xz) / det
	var n := Vector3(-a, 1.0, -b).normalized()
	var asse := Vector3.UP.cross(n)
	return [Basis.IDENTITY if asse.length() < 0.001 else Basis(asse.normalized(), minf(Vector3.UP.angle_to(n), 0.7)), m.y - a * m.x - b * m.z]


## Un generatore che dipende da `rng` ma non gli toglie estrazioni.
static func _a_parte(rng: RandomNumberGenerator) -> RandomNumberGenerator:
	var suo := RandomNumberGenerator.new()
	suo.seed = hash(rng.state)
	return suo


## Le estrazioni che prendevano le forme di prima (vedi in testa).
static func _salta(rng: RandomNumberGenerator, quante: int) -> void:
	for i in range(quante):
		rng.randf()


static func _fai(tipo: String, rng: RandomNumberGenerator) -> Node3D:
	match tipo:
		"albero_morto": return _albero_morto(rng)
		"ceppo": return _ceppo(rng)
		"tombe": return _tombe(rng)
		"ossa": return _ossa(rng)
		"carcassa": return _carcassa(rng)
		"colonne": return _colonne(rng)
		"arco": return _arco(rng)
		"statua": return _statua(rng)
		"pietra_runica": return _pietra_runica(rng)
		"spaventapasseri": return _spaventapasseri(rng)
		"edicola": return _edicola(rng)
		"lanterna_palo": return _lanterna_palo(rng)
		"gabbia": return _gabbia(rng)
		"carro": return _carro(rng)
		"stendardo": return _stendardo(rng)
		"spada_gigante": return _spada_gigante(rng)
		"lance": return _lance(rng)
	return null


# ------------------------------------------------------------------ materiali
static func _legno_vecchio() -> Material: return Edifici.legno(Color(0.26, 0.2, 0.15))
static func _sasso() -> Material: return Edifici.pietra(Color(0.36, 0.36, 0.38))
static func _sasso_scuro() -> Material: return Edifici.pietra(Color(0.25, 0.25, 0.28))
static func _ruggine() -> Material: return Edifici.mat(Color(0.34, 0.24, 0.19), 0.75, 0.2)
static func _straccio(c: Color) -> Material: return Edifici.mat(c, 0.95)
static func _muschio() -> Material: return Edifici.mat(Color(0.14, 0.24, 0.12), 0.95)


static func _sfera(r: float, pos: Vector3, m: Material, g: Node3D, schiaccia := 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sf := SphereMesh.new()
	sf.radius = r
	sf.height = r * 2.0 * schiaccia
	sf.radial_segments = 8
	sf.rings = 4
	mi.mesh = sf
	mi.material_override = m
	mi.position = pos
	g.add_child(mi)
	return mi


static func _ruota(mi: MeshInstance3D, rot: Vector3) -> MeshInstance3D:
	mi.rotation = rot
	return mi


static func _senza_ombra(mi: MeshInstance3D) -> MeshInstance3D:
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


# ------------------------------------------------------------------ gli oggetti
## Albero morto: contorto, spaccato dal fulmine, o piegato dal vento con una corda che pende (Scolpiti). Allo specchio e un po' stirati le tre forme diventano sei.
static func _albero_morto(rng: RandomNumberGenerator) -> Node3D:
	var g := Node3D.new()
	var suo := _a_parte(rng)
	var alto := rng.randf_range(4.2, 6.5)
	_salta(rng, 10)
	var quanti := rng.randi_range(5, 7)
	_salta(rng, quanti * 5)
	var nome := "albero_corda" if rng.randf() < 0.3 else ("albero_fulmine" if suo.randf() < 0.42 else "albero_storto")
	var k := alto / 4.9
	var largo := k * suo.randf_range(0.94, 1.10)
	var al := Scolpiti.crea(nome, g, Vector3.ZERO, suo.randf() * TAU, Vector3(largo * (-1.0 if suo.randf() < 0.5 else 1.0), k, largo), {}, VISTA)
	var pos: Array = []
	for p in Scolpiti.punti(nome).slice(0, 3):
		pos.append(al.transform * p)
	g.set_meta("posatoi", pos)
	g.set_meta("posa", [0.4, 0.9])
	return g


## Il ceppo di un albero abbattuto; a volte c'è ancora l'ascia piantata.
static func _ceppo(rng: RandomNumberGenerator) -> Node3D:
	var g := Node3D.new()
	var suo := _a_parte(rng)
	var k := rng.randf_range(0.35, 0.55) / 0.45
	var c := Scolpiti.crea("ceppo", g, Vector3.ZERO, suo.randf() * TAU, k, {}, VISTA)
	_salta(rng, 4)
	if rng.randf() < 0.4:
		Scolpiti.crea("ascia", g, c.transform * Vector3(0.04, 0.478, 0.12), suo.randf() * TAU, 1.0, {}, 90.0)
	g.set_meta("posa", [0.85, 0.9])
	return g


## Gruppetto di lapidi storte che si danno le spalle: una tonda, un cippo col tetto e la candela nella nicchia, una spezzata, una pietra di fiume. Davanti alla
## prima c'è ancora il tumulo di sassi, davanti a un'altra qualcuno ha acceso i ceri.
static func _tombe(rng: RandomNumberGenerator) -> Node3D:
	var g := Node3D.new()
	var suo := _a_parte(rng)
	var quante := rng.randi_range(3, 5)
	var pezzi: Array = []
	for i in range(quante):
		var a := TAU * i / quante + rng.randf_range(-0.5, 0.5)
		var d := remap(rng.randf_range(0.5, 1.7), 0.5, 1.7, 0.95, 1.85)
		var p := Vector3(cos(a) * d, 0, sin(a) * d)
		var alta := rng.randf_range(0.55, 1.15)
		rng.randf()
		var storta := rng.randf_range(-0.2, 0.2)
		var giro := rng.randf() - 0.5
		var pende := rng.randf_range(-0.22, 0.22)
		var nome: String = ["lapide_tonda", "lapide_tetto", "lapide_spezzata"][i % 3]
		if i > 0 and suo.randf() < (0.35 if i < 3 else 0.6):
			nome = "lapide_rozza"
		var fuori := PI / 2.0 - a + giro * 0.9          # la faccia scritta guarda fuori dal gruppo: da qualunque parte si arrivi se ne vede una
		var pietra := {} if i % 2 == 0 else {"colore": Color(0.37, 0.365, 0.385)}
		if nome == "lapide_tetto":
			pietra = pietra.merged({"fiamma": Vector4(0.0, 0.79, 0.10, 0.85), "fiamma_colore": Color(1.0, 0.74, 0.44)})
		var l := Scolpiti.crea(nome, g, p, 0.0, remap(alta, 0.55, 1.15, 0.86, 1.24), pietra, VISTA)
		l.rotation = Vector3(storta * (0.35 if nome == "lapide_tetto" else 0.8), fuori, pende * (0.35 if nome == "lapide_tetto" else 0.8))
		if nome == "lapide_tetto":
			_fiammelle(l, nome, 0.085, Vector3.BACK)
		elif nome == "lapide_spezzata":          # la metà caduta giace: il gruppo segue la pendenza
			l.set_meta("posa", [0.8, 0.85])
		pezzi.append(l)
	# il tumulo davanti alla prima, i ceri davanti a una delle altre (la luce che gettano rischiara la scritta)
	var prima: Node3D = pezzi[0]
	var verso := Basis(Vector3.UP, prima.rotation.y)
	var tumulo := Scolpiti.crea("tumulo", g, prima.position + verso * Vector3(0, 0, 1.12), prima.rotation.y, 0.86, {}, 110.0)
	tumulo.set_meta("posa", GIACE)
	var altra: Node3D = pezzi[1]
	var davanti := altra.position + Basis(Vector3.UP, altra.rotation.y) * Vector3(rng.randf_range(-0.4, 0.4) * 0.5, 0.0, 0.52 + rng.randf_range(-0.4, 0.4) * 0.2)
	var ceri := Scolpiti.crea("ceri", g, davanti, suo.randf() * TAU, 1.0, {"fiamma": Vector4(0, 0.24, 0, 0.5), "fiamma_colore": Color(1.0, 0.74, 0.44)}, 70.0)
	_fiammelle(ceri, "ceri", 0.085)
	ceri.add_child(_luce(Vector3(0, 0.42, 0), Color(1.0, 0.8, 0.6), 0.9, 3.6))
	g.set_meta("a_terra", pezzi + [tumulo, ceri])
	prima.set_meta("posatoi_suoi", [0])
	g.set_meta("posatoi", [prima.transform * Vector3(0, 1.10, 0)])
	return g


## Una fiammella su ogni stoppino di una forma scolpita. `davanti`: da che parte è aperta la nicchia, se ci stanno dentro (Statue.alone).
static func _fiammelle(nodo: Node3D, nome: String, alta: float, davanti := Vector3.ZERO, colore := Color(1.0, 0.70, 0.36)) -> void:
	var mezzo := Vector3.ZERO
	var punti := Scolpiti.punti(nome, "fiamme")
	for p in punti:
		Statue.lingua(colore, nodo, p - Vector3(0, alta * 0.08, 0), alta, 70.0, p.x * 31.0 + p.z * 17.0)
		mezzo += p / float(punti.size())
	if not punti.is_empty():
		Statue.alone(Color(1.0, 0.52, 0.20), nodo, mezzo + Vector3(0, alta * 0.4, 0), 0.55 + 0.12 * punti.size(), 70.0, davanti)


## Ossa mezze sepolte: una bestia con la lama che l'ha uccisa ancora nella fronte, oppure un guerriero col suo elmo e la spada spezzata.
static func _ossa(rng: RandomNumberGenerator) -> Node3D:
	var g := Node3D.new()
	var suo := _a_parte(rng)
	_salta(rng, 22)
	var uomo := rng.randf() < 0.5
	Scolpiti.crea("ossa_guerriero" if uomo else "ossa_bestia", g, Vector3(0, 0.05 if uomo else 0.0, 0), suo.randf() * TAU, suo.randf_range(0.95, 1.2), {}, VISTA)
	g.set_meta("posa", GIACE)
	return g


## Una bestia enorme caduta sul dorso: le costole stanno su come le ordinate di una barca, fra due è rimasta la pelle.
static func _carcassa(rng: RandomNumberGenerator) -> Node3D:
	var g := Node3D.new()
	var lunga := rng.randf_range(3.2, 4.6)
	for i in range(6):
		rng.randf()
		for sx in range(2):
			rng.randf()
	var c := Scolpiti.crea("carcassa", g, Vector3.ZERO, 0.0, lunga / 3.9, {}, VISTA)
	g.set_meta("posatoi", Scolpiti.punti("carcassa").slice(0, 1).map(func(p: Vector3) -> Vector3: return c.transform * p))
	g.set_meta("posa", [1.0, 0.9, 0.9])
	g.set_meta("cupo", true)
	return g


## Colonne di un tempio caduto: tre in fila, ognuna rotta a un'altezza sua (l'edera su una), un fusto a terra col capitello, tre blocchi sparsi.
static func _colonne(rng: RandomNumberGenerator) -> Node3D:
	var g := Node3D.new()
	var suo := _a_parte(rng)
	var pos: Array = []
	var a_terra: Array = []
	var con_edera := suo.randf() < 0.7
	for i in range(3):
		var p := Vector3(-1.5 + i * 1.5, 0, rng.randf_range(-0.3, 0.3))
		var alta := rng.randf_range(1.0, 3.4)
		var nome := "colonna_alta" if alta > 2.6 else ("colonna_rotta" if alta > 1.6 else "colonna_bassa")
		var misura := Vector3.ONE * remap(alta, 2.6, 3.4, 0.84, 1.0)
		if nome == "colonna_rotta":
			misura = Vector3(1.0, remap(alta, 1.6, 2.6, 0.85, 1.25), 1.0)
		elif nome == "colonna_bassa":
			misura = Vector3(1.0, remap(alta, 1.0, 1.6, 0.80, 1.30), 1.0)
		var c := Scolpiti.crea(nome, g, p, 0.0, misura, {}, VISTA)
		c.rotation = Vector3(rng.randf_range(-0.05, 0.05), suo.randi() % 4 * PI / 2.0, rng.randf_range(-0.05, 0.05))
		if nome == "colonna_rotta" and con_edera:
			Scolpiti.crea("colonna_edera", c, Vector3.ZERO, 0.0, 1.0, {}, 110.0)
			con_edera = false
		if nome == "colonna_alta":
			c.set_meta("posatoi_suoi", [pos.size()])
			pos.append(c.transform * Scolpiti.punti(nome)[0])
		a_terra.append(c)
	var caduto := Scolpiti.crea("fusto_caduto", g, Vector3(0.4, 0.0, 1.5), rng.randf_range(0.6, 1.2) - PI / 2.0, 1.0, {}, VISTA)
	caduto.set_meta("posa", GIACE)
	a_terra.append(caduto)
	for k in range(3):
		var b := Scolpiti.crea("concio", g, Vector3(rng.randf_range(-1.8, 1.8), 0.0, rng.randf_range(-1.6, -0.8)), 0.0, suo.randf_range(0.8, 1.05), {}, VISTA)
		b.rotation = Vector3(rng.randf_range(-0.2, 0.2), rng.randf() * TAU, rng.randf_range(-0.2, 0.2))
		a_terra.append(b)
	g.set_meta("a_terra", a_terra)
	g.set_meta("posatoi", pos)
	return g


## Arco in rovina: il pilastro intero coi conci fino alla chiave, che sporge nel vuoto e di notte ha il segno acceso; l'altro è un moncone, e i conci mancanti sono a
## terra. L'edera sale dal pilastro e pende dalla frattura.
static func _arco(rng: RandomNumberGenerator) -> Node3D:
	var g := Node3D.new()
	var suo := _a_parte(rng)
	var k := (rng.randf_range(3.6, 4.6) + 0.55) / 4.6
	_salta(rng, 9)
	var a := Scolpiti.crea("arco", g, Vector3.ZERO, 0.0, k, {}, VISTA)
	Scolpiti.crea("arco_edera", a, Vector3.ZERO, 0.0, 1.0, {}, 130.0)
	var a_terra: Array = []
	for v in [[1.30, 0.95, 1.18, 0.7], [0.55, 1.45, 1.02, 2.1], [0.20, -1.20, 1.12, 1.9], [2.05, -0.80, 0.80, 0.3]]:
		var b := Scolpiti.crea("concio", g, Vector3(v[0], 0.0, v[1]), 0.0, float(v[2]), {}, VISTA)
		b.rotation = Vector3(suo.randf_range(-0.25, 0.25), float(v[3]) + suo.randf_range(-0.5, 0.5), suo.randf_range(-0.30, 0.30))
		a_terra.append(b)
	g.set_meta("a_terra", a_terra)
	var pos: Array = []
	for p in Scolpiti.punti("arco"):
		pos.append(a.transform * p)
	g.set_meta("posatoi", pos)
	g.set_meta("posa", [0.0, 0.9, 1.4])
	g.set_meta("cupo", true)
	return g


## La dolente: una figura velata senza volto (scolpita: statue.glb), con una ciotola in cui arde una fiamma fredda. Una su tre ha perso la testa.
static func _statua(rng: RandomNumberGenerator) -> Node3D:
	var g := Node3D.new()
	Edifici.scatola(Vector3(1.3, 0.5, 1.3), Vector3(0, 0.25, 0), _sasso_scuro(), g)
	Edifici.scatola(Vector3(1.0, 0.25, 1.0), Vector3(0, 0.62, 0), _sasso(), g)
	var senza_testa := rng.randf() < 0.35
	var freddo: Color = [Color(0.4, 0.85, 1.0), Color(0.55, 1.0, 0.7), Color(0.75, 0.55, 1.0)][rng.randi() % 3]
	# il buio dentro il cappuccio e la ciotola prendono appena il colore della fiamma
	var pietra := {"colore": Color(0.37, 0.37, 0.40), "altro": Color(0.03, 0.03, 0.045), "altro_metallo": 0.0, "altro_luce": freddo, "forza_luce": 0.05, "muschio": 0.75,
		"fiamma": Vector4(0, 1.86, 0.62, 1.35), "fiamma_colore": freddo}
	if senza_testa:
		Statue.crea("dolente_rotta", pietra, g, Vector3(0, 0.75, 0), 0.0, 1.0, VISTA)
		Statue.crea("dolente_testa", pietra, g, Vector3(0.74, 0.22, 0.78), 0.0, 1.0, VISTA).rotation = Vector3(-1.15, 0.7, 0.35)
	else:
		Statue.crea("dolente", pietra, g, Vector3(0, 0.75, 0), 0.0, 1.0, VISTA)
	Statue.fiammella(freddo, g, Vector3(0, 0.75 + 1.74, 0.55), 0.62, 130.0)
	Edifici.scatola(Vector3(1.34, 0.08, 0.5), Vector3(0, 0.5, -0.42), _muschio(), g)
	g.set_meta("posatoi", [Vector3(0, 3.5 if not senza_testa else 2.95, 0)])
	g.set_meta("cupo", true)
	return g


## Pietra eretta, storta, coi glifi incisi (Scolpiti): di giorno solchi scuri, di notte la luce sta dentro il solco e rischiara appena la pietra attorno.
static func _pietra_runica(rng: RandomNumberGenerator) -> Node3D:
	var g := Node3D.new()
	var suo := _a_parte(rng)
	var alta := rng.randf_range(2.2, 3.6)
	var storta := Vector3(rng.randf_range(-0.14, 0.14), 0, rng.randf_range(-0.14, 0.14))
	var tinta: Color = [Color(0.4, 0.85, 1.0), Color(0.7, 0.5, 1.0), Color(0.45, 1.0, 0.75)][rng.randi() % 3]
	for lato in range(2):
		var y := alta * 0.28
		while y < alta * 0.9:
			rng.randi() % 4
			y += 0.42
	_salta(rng, 6)
	var nome: String = ["runica_alta", "runica_forata", "runica_rotta"][suo.randi() % 3]
	var k := alta / (2.6 if nome == "runica_forata" else 2.95)
	Scolpiti.crea(nome, g, Vector3.ZERO, 0.0, k, {"altro_luce": tinta}, VISTA).rotation = storta * 0.7
	if nome == "runica_rotta":          # la cima caduta lì accanto
		var cima := Scolpiti.crea("runica_cima", g, Vector3(1.02, 0, 0.36) * k, 0.0, k, {"altro_luce": tinta}, VISTA)
		cima.set_meta("posa", GIACE)
		g.set_meta("a_terra", [cima])
	g.set_meta("posa", [0.35, 0.95])
	return g


## Spaventapasseri: una giacca a brandelli infilata su una croce di pali, la testa di sacco cucita con gli occhi che di notte ardono, il cappello sfondato, la paglia
## che esce da ogni parte. Gli stracci appesi alle maniche e all'orlo sono stoffa vera e si muovono (Drappo).
static func _spaventapasseri(rng: RandomNumberGenerator) -> Node3D:
	var g := Node3D.new()
	var perno := Node3D.new()
	perno.rotation = Vector3(rng.randf_range(-0.1, 0.1), 0, rng.randf_range(-0.16, 0.16))
	g.add_child(perno)
	_salta(rng, 1)
	var tinta: Color = [Color(0.30, 0.225, 0.165), Color(0.20, 0.21, 0.29), Color(0.34, 0.12, 0.095)][rng.randi() % 3]
	Scolpiti.crea("spaventa_legno", perno, Vector3.ZERO, 0.0, 1.0, {}, VISTA)
	Scolpiti.crea("spaventa_panni", perno, Vector3.ZERO, 0.0, 1.0, {"colore": tinta}, VISTA)
	var brandello := Color.from_hsv(tinta.h, minf(tinta.s * 1.55, 0.85), tinta.v * 1.12)          # (il telo logoro stinge: qui si parte più carichi, sennò sulla giacca marrone erano grigi)
	for sx in [-1.0, 1.0]:
		for k in range(3):
			var lungo := rng.randf_range(0.25, 0.6)
			if k < 2:
				Drappo.crea(perno, MANICHE[k if sx < 0.0 else k + 2], 0.13 + 0.03 * k, lungo + 0.12, brandello, 0.8, -1.0, sx * (0.3 + 0.5 * k), 110.0)
	for k in range(5):
		var lungo := rng.randf_range(0.2, 0.5)
		if k % 2 == 0:
			Drappo.crea(perno, Vector3(-0.22 + k * 0.11, 0.98, 0.17 - 0.10 * absf(k - 2.0)), 0.15, lungo + 0.15, brandello, 0.8, -1.0, 0.5 * (k - 2), 110.0)
	g.set_meta("posatoi", [perno.transform * Scolpiti.punti("spaventa_legno")[0]])
	return g


## Edicola di strada: la nicchia di pietra col tetto a tegole, la figuretta velata che veglia, le offerte e i ceri di chi passa.
static func _edicola(_rng: RandomNumberGenerator) -> Node3D:
	var g := Node3D.new()
	var caldo := Color(1.0, 0.74, 0.44)
	Scolpiti.crea("edicola", g, Vector3.ZERO, 0.0, 1.0, {"fiamma": Vector4(0.0, 1.38, 0.17, 0.95), "fiamma_colore": Color(0.62, 0.42, 0.22)}, VISTA)       # (dimezzata: la nicchia si sbiancava)
	for v in [[Vector3(0.03, 1.213, 0.185), 0.5, 0.56], [Vector3(0.28, 0.312, 0.325), 2.3, 0.66], [Vector3(-0.42, 0.165, 0.42), 4.0, 0.74]]:          # il primo mazzetto è nella nicchia
		var c := Scolpiti.crea("ceri", g, v[0], v[1], v[2], {"fiamma": Vector4(0, 0.24, 0, 0.5), "fiamma_colore": caldo}, 80.0)
		_fiammelle(c, "ceri", 0.085, c.basis.inverse() * Vector3.BACK if (v[0] as Vector3).y > 1.0 else Vector3.ZERO)
	g.add_child(_luce(Vector3(0, 1.25, 1.0), Color(1.0, 0.8, 0.6), 1.4, 6.0))          # davanti, non addosso: a due palmi dalla pietra la bruciava
	return g


## I sassi che rincalzano il piede di un palo.
static func _sassi(g: Node3D, giro: float, misura: float) -> void:
	var s := Scolpiti.crea("sassi", g, Vector3.ZERO, giro, misura, {}, 90.0)
	s.set_meta("posa", GIACE)
	g.set_meta("a_terra", [s])


## Il palo storto delle strade, col braccio legato e la lanterna di carta che dondola: la luce si muove con lei.
static func _lanterna_palo(rng: RandomNumberGenerator) -> Node3D:
	var g := Node3D.new()
	var suo := _a_parte(rng)
	var perno := Node3D.new()
	perno.rotation = Vector3(rng.randf_range(-0.06, 0.06), 0, rng.randf_range(-0.1, 0.1))
	g.add_child(perno)
	Scolpiti.crea("palo", perno, Vector3.ZERO, 0.0, 1.0, {}, VISTA)
	_sassi(g, suo.randf() * TAU, 1.0)
	var l := Scolpiti.crea("lanterna", g, perno.transform * GANCIO, 0.0, 1.0, {}, VISTA)
	l.dondola = 0.075
	Statue.alone(Color(1.0, 0.58, 0.24), l, Vector3(0, -0.40, 0), 1.7, 120.0)
	l.add_child(_luce(Vector3(0, -0.52, 0), Color(1.0, 0.8, 0.6), 2.8, 9.5))
	g.add_child(Edifici.falene(l.position - Vector3(0, 0.40, 0)))
	return g


## Gabbia di ferro appesa a un palo: lo sportello è aperto, ma dentro ci sono ancora un teschio, qualche osso e un moccolo acceso.
static func _gabbia(_rng: RandomNumberGenerator) -> Node3D:
	var g := Node3D.new()
	Scolpiti.crea("palo", g, Vector3.ZERO, 0.0, 1.22, {}, VISTA)
	_sassi(g, 0.0, 1.25)
	var c := Scolpiti.crea("gabbia", g, GANCIO * 1.22, 0.0, 1.0, {}, VISTA)
	c.dondola = 0.03
	_fiammelle(c, "gabbia", 0.085)
	g.set_meta("posatoi", [Vector3(0.06, 3.99, 0.36)])
	return g


## Carro da mercante finito nel fosso: ha perso una ruota e si è seduto da quella parte. Il carico è scivolato: una cassa è ancora su, una è per terra, la botte è
## rotolata dietro.
static func _carro(rng: RandomNumberGenerator) -> Node3D:
	var g := Node3D.new()
	var storto := remap(rng.randf_range(0.12, 0.22), 0.12, 0.22, 0.29, 0.335)
	var perno := Node3D.new()
	perno.rotation = Vector3(0.13, 0, storto)
	var asse := Vector3(0.93, -0.15, -0.30)          # dov'è la ruota rimasta: tocca terra lei, dall'altra parte tocca il mozzo nudo
	perno.position.y = 0.58 - (perno.basis * asse).y
	g.add_child(perno)
	Scolpiti.crea("carro", perno, Vector3.ZERO, 0.0, 1.0, {}, VISTA)
	Scolpiti.crea("ruota", perno, asse, PI / 2.0, 1.0, {}, VISTA)
	var persa := Scolpiti.crea("ruota", g, Vector3(-1.62, 0.12, 0.75), 0.0, 1.0, {}, VISTA)
	persa.basis = Basis.from_euler(Vector3(0.17, 0.4, 0.08)) * Basis(Vector3.RIGHT, -PI / 2.0)
	Scolpiti.crea("cassa", perno, Vector3(0.36, 0.028, 0.62), 1.75, 0.92, {}, VISTA)
	var caduta := Scolpiti.crea("cassa", g, Vector3(1.75, 0.02, 1.35), 0.0, 1.0, {}, VISTA)
	caduta.rotation = Vector3(0.05, 1.1, -0.07)
	var botte := Scolpiti.crea("botte", g, Vector3(-0.55, 0.315, -1.95), 0.0, 1.0, {}, VISTA)
	botte.basis = Basis(Vector3.UP, 0.35) * Basis(Vector3.BACK, PI / 2.0) * Basis(Vector3.UP, 0.5)
	g.set_meta("a_terra", [persa, caduta, botte])
	g.set_meta("posatoi", [perno.transform * Vector3(0.36, 0.47, 0.62)])
	g.set_meta("posa", GIACE)
	return g


## Asta con uno stendardo lacero: strisce di stoffa di lunghezze diverse, il colore mangiato dal tempo.
static func _stendardo(rng: RandomNumberGenerator) -> Node3D:
	var g := Node3D.new()
	var legno := _legno_vecchio()
	var alta := rng.randf_range(4.2, 5.6)
	var perno := Node3D.new()
	perno.rotation = Vector3(rng.randf_range(-0.12, 0.12), 0, rng.randf_range(-0.12, 0.12))
	g.add_child(perno)
	Edifici.cilindro(0.045, 0.07, alta, Vector3(0, alta * 0.5, 0), legno, perno, 6)
	Edifici.scatola(Vector3(1.0, 0.06, 0.06), Vector3(0.42, alta - 0.25, 0), legno, perno)
	Edifici.cilindro(0.0, 0.07, 0.3, Vector3(0, alta + 0.15, 0), _ruggine(), perno, 5)
	var tinta: Color = [Color(0.36, 0.07, 0.07), Color(0.1, 0.1, 0.16), Color(0.28, 0.2, 0.08), Color(0.2, 0.08, 0.24)][rng.randi() % 4]
	for k in range(5):
		rng.randf_range(1.2, 2.9)          # (i numeri che prendevano le vecchie strisce: gli oggetti dopo restano dov'erano)
		rng.randf_range(-0.03, 0.03)
	Drappo.crea(perno, Vector3(0.44, alta - 0.28, 0.02), 0.96, 3.0, tinta.lightened(0.10), 0.62, 0.0, 0.0, VISTA)
	# il segno dello stendardo: un disco pallido mezzo cancellato
	_senza_ombra(_ruota(Edifici.cilindro(0.26, 0.26, 0.02, Vector3(0.42, alta - 0.85, 0.02), _straccio(tinta.lightened(0.45)), perno, 10), Vector3(PI / 2.0, 0, 0)))
	for k in range(3):
		_sfera(0.15, Vector3(cos(k * 2.1) * 0.25, 0.05, sin(k * 2.1) * 0.25), _sasso_scuro(), g, 0.7)
	g.set_meta("posatoi", [Vector3(0.9, alta - 0.15, 0)])
	return g


## Spada gigante del campo di battaglia, piantata di sbieco: una lama dritta legata con la catena o una sciabola coi cerchi nel dorso; oppure spezzata, con l'altra
## metà caduta lì accanto.
static func _spada_gigante(rng: RandomNumberGenerator) -> Node3D:
	var g := Node3D.new()
	var perno := Node3D.new()
	perno.rotation = Vector3(rng.randf_range(-0.3, 0.3), 0, rng.randf_range(-0.35, 0.35))
	g.add_child(perno)
	var lunga := rng.randf_range(4.0, 6.5)
	var larga := clampf(rng.randf_range(0.55, 0.8) / 0.66, 0.88, 1.15)
	var spezzata := rng.randf() < 0.45
	var mio := _a_parte(rng)
	if spezzata:
		var s := (lunga * 0.6 - 0.4) / 2.62
		_pianta("spada_moncone", perno, Vector3(larga, 1.0, larga) * s, Vector2(-0.95, 0.25))
		# l'altra metà a terra poco lontano, di traverso (mai addosso al moncone)
		var dove := Vector3(rng.randf_range(1.6, 2.4), 0.04, rng.randf_range(-1.0, 1.0))
		var gira := rng.randf()
		var pezzo := Scolpiti.crea("spada_elsa", g, dove, atan2(dove.x, dove.z) + PI / 2.0 + (gira - 0.5) * 1.3 + (PI if mio.randf() < 0.5 else 0.0), Vector3(larga, 1.0, larga) * s)
		pezzo.set_meta("posa", GIACE)
		g.set_meta("a_terra", [pezzo])
	else:
		var s := (lunga - 0.4) / 4.4
		var curva := mio.randf() < 0.36
		var lama := _pianta("sciabola" if curva else "spada_intera", perno, Vector3(larga, 1.0, larga) * s, Vector2(-0.9, 0.35) if curva else Vector2(0.9, 0.43))
		# stracci legati alle corna della guardia (o all'anello del pomo): pendono dritti anche se la lama è storta
		var posa_ := perno.transform * lama.transform
		var appesi := [Vector3(-0.60, 4.50, 0.09), Vector3(0.50, 4.46, 0.10), Vector3(0.12, 5.86, 0.03)] if not curva else [Vector3(-0.30, 5.27, 0.04), Vector3(-0.22, 5.31, -0.04), Vector3(-0.36, 5.33, 0.0)]
		for k in range(3):
			Drappo.crea(g, posa_ * (appesi[k] as Vector3), 0.17 + 0.03 * k, rng.randf_range(0.6, 1.3) * s, Color(0.42, 0.10, 0.09), 0.75, -1.0, posa_.basis.get_euler().y + 0.3 * (k - 1), 110.0)
		g.set_meta("posatoi", [posa_ * Scolpiti.punti("sciabola" if curva else "spada_intera")[0]])
	for k in range(4):
		rng.randf_range(0.2, 0.36)
	g.set_meta("posa", [0.0, 0.9])
	return g


## Una forma piantata su un perno storto, girata in modo da pendere dalla parte `verso` (x, z della forma): lì ha la catena, che così finisce sotto terra.
static func _pianta(nome: String, perno: Node3D, misura: Vector3, verso: Vector2) -> Scolpiti:
	var giu := -(perno.basis.inverse() * Vector3.UP)
	return Scolpiti.crea(nome, perno, Vector3.ZERO, atan2(giu.x, giu.z) - atan2(verso.x, verso.y), misura)


## Quel che resta di una schiera: le lance infisse dove sono cadute, e una piantata a rovescio con l'elmo sul calcio e lo scudo al piede. Qualcuno è tornato per lui.
static func _lance(rng: RandomNumberGenerator) -> Node3D:
	var g := Node3D.new()
	var suo := _a_parte(rng)
	var quante := rng.randi_range(4, 7)
	var pezzi: Array = []
	var ingombri: Array = []                 # l'elmo e lo scudo: le altre aste ci girano attorno
	for i in range(quante):
		var perno := Node3D.new()
		perno.position = Vector3(rng.randf_range(-1.0, 1.0), 0, rng.randf_range(-1.0, 1.0))
		perno.rotation = Vector3(rng.randf_range(-0.4, 0.4), rng.randf() * TAU, rng.randf_range(-0.4, 0.4))
		g.add_child(perno)
		pezzi.append(perno)
		var s := (rng.randf_range(2.0, 3.0) + 0.04) / 2.76
		if i == 0:
			# quella del compagno sepolto: la punta in giù, quasi dritta
			var fuori := atan2(perno.position.x, perno.position.z)
			perno.rotation = Vector3(suo.randf_range(-0.05, 0.05), fuori, suo.randf_range(-0.07, 0.07))
			Scolpiti.crea("lancia", perno, Vector3(0, 1.60, 0), 0.0, 0.72, {}, VISTA).rotation.x = PI
			Scolpiti.crea("elmo", perno, Vector3(0.0, 1.775, 0.0), 0.0, 1.0, {}, VISTA).rotation = Vector3(0.10, suo.randf_range(-0.5, 0.5), 0.13)
			Scolpiti.crea("scudo", perno, Vector3(0.03, 0.36, 0.17), 0.0, 1.0, {}, VISTA).rotation = Vector3(-0.24, suo.randf_range(-0.3, 0.3), suo.randf() * TAU)
			_nastro(perno, Vector3(0.03, 1.60, 0.04), 0.15, 0.62, 0.4)
			ingombri = [[perno.transform * Vector3(0.0, 1.80, 0.0), 0.36], [perno.transform * Vector3(0.03, 0.40, 0.19), 0.62]]
			continue
		for giro in range(3):
			for o in ingombri:
				var su := perno.basis.y
				var vicino: Vector3 = perno.position + su * clampf(((o[0] as Vector3) - perno.position).dot(su), 0.0, 2.75 * s)
				var via := vicino - (o[0] as Vector3)
				if via.length() < float(o[1]):
					var fuori := Vector3(via.x, 0, via.z)
					perno.position += (fuori.normalized() if fuori.length() > 0.02 else perno.basis.x) * (float(o[1]) - via.length() + 0.03)
		Scolpiti.crea("lancia", perno, Vector3.ZERO, 0.0, Vector3(lerpf(1.0, s, 0.5), s, lerpf(1.0, s, 0.5)), {}, VISTA)
		if i % 3 == 0:
			_nastro(perno, Vector3(0.0, 2.13 * s, 0.0), 0.14, 0.60, 0.7)
	g.set_meta("a_terra", pezzi)
	return g


## Una striscia di stoffa rossa legata a un'asta: pende dritta anche se l'asta è storta.
static func _nastro(perno: Node3D, dove: Vector3, largo: float, lungo: float, giro: float) -> void:
	Drappo.crea(perno, dove, largo, lungo, Color(0.36, 0.07, 0.06), 0.75, -1.0, 0.0, 110.0).transform.basis = perno.basis.inverse() * Basis(Vector3.UP, giro) * Basis.from_scale(Vector3(largo, lungo, 1.0))


## Luce vera di notte (gruppo luci_notte: tenebra.gd la tiene quasi spenta di giorno), che si spegne da lontano.
static func _luce(pos: Vector3, colore: Color, energia: float, raggio: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = colore
	l.light_energy = energia
	l.omni_range = raggio
	l.shadow_enabled = false
	l.distance_fade_enabled = true
	l.distance_fade_begin = 42.0
	l.distance_fade_length = 14.0
	l.position = pos
	l.set_meta("energia", energia)
	l.add_to_group("luci_notte")
	return l
