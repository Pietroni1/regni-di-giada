extends RefCounted
## Il Tempio dei Giuramenti Infranti, scolpito (Blocco 36; tools/effetti/luogo_tempio.py). Il tetto lo reggevano le mani di chi aveva giurato: ogni colonna è un braccio alzato, con la manica rimboccata e un
## bracciale suo, e in cima la mano tiene la trave sul palmo. Qualcuno ha abbassato la mano, e il resto è venuto giù. Dal muro di fondo guarda un occhio di pietra; la catena del rito, affondata nel lastricato,
## passa sotto i tre bracieri (due mani a coppa: Fuoco.braciere) e finisce all'altare. Dove le mani ci sono, il viale le ha con due dita alzate: è il giuramento.
## Quello che risponde: sotto una mano che regge, le dita si stringono e cade un filo di polvere (`Stretta`); quando il custode è desto, sul basamento in ginocchio non c'è più nessuno (`Ginocchio`).

const ACQUA := Color(0.72, 0.78, 0.42)          # la luce del giuramento: quella della fiamma del rito, lume di palude
const PIETRA := {"colore": Color(0.500, 0.468, 0.428), "rupe": Color(0.385, 0.358, 0.335), "altro": Color(0.46, 0.30, 0.12), "altro_metallo": 0.75, "altro_ruvido": 0.42,
	"muschio": 0.62, "colature": 0.9, "crepe": 0.25, "grana": 1.0, "licheni": 0.85}
const DI_CHE := {
	"tempio_regge": "tempio", "tempio_vuota": "tempio", "tempio_cede": "tempio", "tempio_rotta_alta": "tempio", "tempio_rotta_media": "tempio", "tempio_rotta_bassa": "tempio",
	"tempio_braccio_caduto": "tempio", "tempio_mano_di_fianco": "tempio", "tempio_mano_supina": "tempio", "tempio_giura": "tempio", "tempio_giura_rotta": "tempio", "tempio_giura_bassa": "tempio",
	"tempio_mano_viale": "tempio", "tempio_trave": "tempio", "tempio_trave_lunga": "tempio", "tempio_trave_caduta": "tempio", "tempio_blocco_a": "tempio", "tempio_blocco_b": "tempio", "tempio_blocco_c": "tempio",
	"tempio_coppa": "tempio_coppa", "tempio_occhio": "tempio_occhio", "tempio_muro_a": "tempio", "tempio_muro_b": "tempio", "tempio_altare": "tempio_altare", "tempio_base": "tempio_base",
	"tempio_lastra_a": "tempio_terra", "tempio_lastra_b": "tempio_terra", "tempio_lastra_c": "tempio_terra", "tempio_lastra_d": "tempio_terra",
	"tempio_anello_a": "tempio_catena", "tempio_anello_b": "tempio_catena", "tempio_anello_rotto": "tempio_catena",
}
const MATERIE := {
	"tempio": PIETRA,
	"tempio_terra": {"colore": Color(0.455, 0.430, 0.395), "muschio": 0.46, "verde": Color(0.165, 0.205, 0.095), "colature": 0.2, "crepe": 0.6, "grana": 1.0, "licheni": 0.85},
	"tempio_coppa": {"colore": Color(0.500, 0.468, 0.428), "rupe": Color(0.385, 0.358, 0.335), "altro": Color(0.20, 0.175, 0.15), "altro_metallo": 0.7, "altro_ruvido": 0.5, "muschio": 0.4, "colature": 0.6, "crepe": 0.0, "grana": 0.9, "licheni": 0.5},
	"tempio_occhio": {"colore": Color(0.485, 0.455, 0.418), "rupe": Color(0.400, 0.372, 0.345), "altro": Color(0.05, 0.075, 0.075), "altro_metallo": 0.0, "altro_ruvido": 0.22, "altro_luce": ACQUA, "forza_luce": 0.9, "luce_giorno": 0.03,
		"muschio": 0.75, "colature": 1.0, "crepe": 0.3, "grana": 1.0, "licheni": 0.8},
	"tempio_altare": {"colore": Color(0.500, 0.468, 0.428), "altro": Color(0.34, 0.31, 0.285), "altro_metallo": 0.0, "altro_ruvido": 0.30, "altro_luce": ACQUA, "forza_luce": 0.55, "luce_giorno": 0.0,
		"muschio": 0.55, "colature": 0.8, "crepe": 0.2, "grana": 1.0, "licheni": 0.7},
	"tempio_base": {"colore": Color(0.415, 0.390, 0.362), "altro": Color(0.10, 0.12, 0.115), "altro_metallo": 0.0, "altro_ruvido": 0.7, "altro_luce": ACQUA, "forza_luce": 0.8, "luce_giorno": 0.0,
		"muschio": 0.5, "colature": 0.5, "crepe": 0.0, "grana": 1.0, "licheni": 0.7},
	# la catena: ferro che piove da mille anni, e sotto il pelo del pavimento, dove sfrega sulla pietra, il giuramento fa ancora luce
	"tempio_catena": {"ferro": 1, "colore": Color(0.30, 0.27, 0.25), "altro": Color(0.10, 0.12, 0.115), "altro_metallo": 0.0, "altro_ruvido": 0.7, "altro_luce": ACQUA, "forza_luce": 0.20, "luce_giorno": 0.0,
		"muschio": 0.5, "colature": 0.0, "crepe": 0.0, "grana": 0.6},
}
const PALMO := 7.84                             # a quest'altezza le travi poggiano sulle mani
const AVANTI := 0.30                            # la trave sta un po' verso le dita, non sul polso


static func forme() -> void:
	Scolpiti.unisci("luogo_tempio", DI_CHE, MATERIE)


static func costruisci(n: Node3D, s: Node3D, l: Dictionary) -> void:
	forme()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5501
	_pavimento(n, l, rng)
	_mani(n, l)
	_travi(n)
	# i muri: quello di fondo, che guarda, e quel che resta dei due di lato
	Scolpiti.crea("tempio_occhio", n, Vector3(0, 0, -17), 0.0, 1.0, {}, 260.0)
	Scolpiti.crea("tempio_muro_a", n, Vector3(-11, 0, -11.5), -PI / 2.0, 1.0, {}, 220.0)
	Scolpiti.crea("tempio_muro_b", n, Vector3(11, 0, -14.4), -PI / 2.0, 1.0, {}, 220.0)
	_giurato(n, Vector3(float(l.statua.x), 0, float(l.statua.z)), Vector3(float(l.testa.x), 0, float(l.testa.z)))
	_altare(n, Vector3(float(l.altare.x), 0, float(l.altare.z)))
	_catena(n, l)
	_viale(n, s, l)
	_macerie(n, rng)
	# l'aria: nebbia che ristagna fra le braccia, pulviscolo, un filo di luna sul Giurato (la sagoma si deve leggere), il chiarore freddo dell'altare e quello che esce dalla pupilla
	Luoghi._nebbia(n, Vector3(0, 1.0, -1), Vector3(46, 5.5, 52), 0.034, Color(0.58, 0.60, 0.53))
	Luoghi._pulviscolo(n, Vector3(0, 1.5, -2), Vector3(9, 1.5, 13), 46, ACQUA.lightened(0.3))
	Luoghi._luce_notte(n, Vector3(float(l.statua.x) - 1.5, 5.6, float(l.statua.z) + 5.5), Color(0.86, 0.85, 0.74), 4.2, 15.0)
	Luoghi._luce_notte(n, Vector3(float(l.altare.x), 2.6, float(l.altare.z) + 1.6), ACQUA, 1.5, 14.0)
	Luoghi._luce_notte(n, Vector3(0, 5.5, -15.4), ACQUA.lightened(0.15), 1.6, 7.5)
	Scenografia.cupi.append(n.position)


# ------------------------------------------------------------------ le braccia
## Le colonne della sala: chi regge, chi è rimasto a mano aperta, chi ha ceduto. Le dita guardano sempre dentro la sala, dove si vedono.
static func _mani(n: Node3D, l: Dictionary) -> void:
	var k := 0
	for c in l.colonne:
		if c.has("viale"):
			continue
		var x := float(c.x)
		var z := float(c.z)
		var h := float(c.h)
		var dentro := -signf(x) * PI / 2.0
		var dove := Vector3(x, 0, z)
		if h < 7.0:
			Scolpiti.crea("tempio_rotta_alta" if h > 4.0 else ("tempio_rotta_media" if h > 3.0 else "tempio_rotta_bassa"), n, dove, dentro + 0.4 * sin(k * 2.1), 1.0, {}, 200.0)
		elif z < -13.0:
			_che_stringe("tempio_regge", n, dove, 0.0)          # ai due capi della trave di fondo
		elif x < 0.0 and z < -5.0:
			_che_stringe("tempio_regge", n, dove, dentro)
		elif z < 0.0:
			Scolpiti.crea("tempio_cede", n, dove, dentro, 1.0, {}, 220.0)          # due dita se ne sono andate, e la trave con loro
		else:
			_che_stringe("tempio_vuota", n, dove, dentro)
			Luoghi._posatoio(n, dove + Vector3(0, 7.92, 0))
		k += 1
	for i in range(l.rocchi.size()):
		var c: Dictionary = l.rocchi[i]
		var viale := float(c.z) > 15.0
		var dove := Vector3(float(c.x), Luoghi._quota(l, float(c.x), float(c.z)) if viale else 0.0, float(c.z))
		var giro := float(c.rot)
		if i % 2 == 0:
			Scolpiti.crea("tempio_braccio_caduto", n, dove, giro, 0.72 if viale else 1.0, {}, 150.0)
		elif viale:
			Scolpiti.crea("tempio_mano_viale", n, dove, giro - 0.3, 1.0, {}, 150.0)
		elif float(c.x) < 0.0:
			Scolpiti.crea("tempio_mano_di_fianco", n, dove, giro + 0.35, 1.0, {}, 170.0)
		else:
			var m := Scolpiti.crea("tempio_mano_supina", n, dove, giro - 0.25, 1.0, {}, 170.0)
			_acqua_piovana(m, Scolpiti.punti("tempio_mano_supina")[0])


## Una mano che si stringe quando ci si passa sotto: una materia tutta sua, perché le dita le muove lo shader (`nocche`, `stretta`).
static func _che_stringe(quale: String, n: Node3D, dove: Vector3, giro: float) -> void:
	var c := Scolpiti.crea(quale, n, dove, giro, 1.0, {}, 220.0)
	var m := Scolpiti.materia(quale).duplicate() as ShaderMaterial
	var vuota := quale == "tempio_vuota"
	m.set_shader_parameter("nocche", Vector4(7.60, 0.76, 0.0, 1.0) if vuota else Vector4(7.64, 1.30, 0.0, 0.0))
	c.material_override = m
	var st := Stretta.new()
	st.materia = m
	st.quanto = 0.42 if vuota else 0.17
	st.position = Vector3(0, PALMO, 0.6)
	c.add_child(st)
	st.polvere = polvere(st, Vector3(0, -0.1, 0.3), Vector3(0.7, 0.05, 0.5), 14, 2.4, 0.5, 1.6)


## L'acqua piovana ferma nel palmo caduto: uno specchio piccolo, scuro.
static func _acqua_piovana(m: Node3D, dove: Vector3) -> void:
	var a := MeshInstance3D.new()
	var d := CylinderMesh.new()
	d.top_radius = 0.60
	d.bottom_radius = 0.60
	d.height = 0.01
	d.radial_segments = 28
	d.rings = 0
	a.mesh = d
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.06, 0.085, 0.085, 0.86)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.04
	mat.metallic_specular = 0.8
	a.material_override = mat
	a.position = dove
	a.scale = Vector3(0.95, 1.0, 1.05)
	a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	a.visibility_range_end = 60.0
	m.add_child(a)


# ------------------------------------------------------------------ le travi
static func _travi(n: Node3D) -> void:
	Scolpiti.crea("tempio_trave_lunga", n, Vector3(0, PALMO + 0.475, -14.0 + AVANTI), 0.0, 1.0, {}, 260.0)
	Scolpiti.crea("tempio_trave", n, Vector3(-8.5 + AVANTI, PALMO + 0.425, -9.05), -PI / 2.0, 1.0, {}, 240.0)          # dal capo di quella di fondo, e oltre la seconda mano: di là non c'è più niente
	# quella che è scivolata fuori: un capo contro il braccio che non l'ha tenuta, l'altro piantato in terra
	var alto := Vector3(10.05, 5.45, -1.75)
	var basso := Vector3(12.70, 0.30, 2.35)
	var asse := (alto - basso).normalized()
	var fianco := asse.cross(Vector3.UP).normalized()
	var t := Scolpiti.crea("tempio_trave_caduta", n, (alto + basso) * 0.5, 0.0, 1.0, {}, 220.0)
	t.basis = Basis(asse, fianco.cross(asse), fianco)
	for q in [Vector3(-3.0, 8.83, -13.7), Vector3(4.2, 8.83, -13.7), Vector3(-8.2, 8.74, -6.2), Vector3(11, 4.9, -16.4)]:
		Luoghi._posatoio(n, q)


# ------------------------------------------------------------------ chi custodisce
## Il Giurato del Tempio: in ginocchio, le mani sull'elsa della spada piantata, senza testa; l'elmo è caduto più in là, mezzo affondato, e guarda chi sale dal viale (statue.glb).
static func _giurato(n: Node3D, dove: Vector3, elmo_a: Vector3) -> void:
	var giro := -0.30          # verso l'altare
	Scolpiti.crea("tempio_base", n, dove, giro, 1.0, {}, 200.0)
	var g := Ginocchio.new()
	g.position = dove + Vector3(0, 0.76, 0)
	g.rotation.y = giro
	n.add_child(g)
	var chi := Node3D.new()
	g.add_child(chi)
	g.chi_sta = chi
	var antica := {"colore": Color(0.475, 0.448, 0.418), "altro": Color(0.10, 0.16, 0.15), "altro_metallo": 0.0, "altro_luce": ACQUA, "forza_luce": 0.62, "luce_giorno": 0.10, "muschio": 0.7, "colature": 0.9, "crepe": 0.7, "grana": 0.8, "licheni": 0.6}
	Statue.crea("giurato", antica, chi, Vector3.ZERO)
	Statue.crea("giurato_spada", antica.merged({"colore": Color(0.36, 0.345, 0.335), "muschio": 0.3}, true), chi, Vector3(0, 0, 2.2))
	Edifici.scatola(Vector3(0.07, 2.8, 0.19), Vector3(0, 1.80, 2.2), Edifici.lume(ACQUA, 1.4, 0.05), chi)
	g.polvere = polvere(g, Vector3(0, 2.0, 0), Vector3(1.8, 1.8, 1.4), 40, 2.8, 1.8, 0.7)
	Luoghi._posatoio(n, dove + Vector3(0.6, 6.75, -0.9))
	var elmo := Statue.crea("giurato_elmo", antica.merged({"altro": Color(0.015, 0.015, 0.02), "altro_luce": ACQUA.darkened(0.3), "forza_luce": 0.10}, true), n, elmo_a + Vector3(0, 0.66, 0))
	elmo.rotation = Vector3(-0.42, 0.35, 0.40)


## La pietra dove si giurava: l'impronta di una mano consumata dalle mani, le candele di chi viene ancora.
static func _altare(n: Node3D, dove: Vector3) -> void:
	var a := Scolpiti.crea("tempio_altare", n, dove, 0.0, 1.0, {}, 150.0)
	var k := 0
	for p in Scolpiti.punti("tempio_altare"):
		if k % 2 == 0:          # i ceri colati sulla lastra, dove li ha lasciati chi viene ancora
			var c := Scolpiti.crea("ceri", n, a.transform * p, 0.9 + 2.2 * k, 1.25 - 0.10 * k, {"fiamma": Vector4(0, 0.24, 0, 0.6), "fiamma_colore": Color(1.0, 0.74, 0.44)}, 90.0)
			Scenografia._fiammelle(c, "ceri", 0.085)
		k += 1


# ------------------------------------------------------------------ il rito
## La catena: anelli grossi come una coscia, uno coricato e uno ritto, mezzi dentro la pietra. Fa il giro dei tre bracieri e finisce all'altare; un anello ha ceduto. Il chiarore sta sotto, dove tocca il suolo.
static func _catena(n: Node3D, l: Dictionary) -> void:
	var c := Vector3(float(l.cerchio.x), 0.10, float(l.cerchio.z))
	var r := float(l.cerchio.r)
	var coricati: Array[Transform3D] = []
	var ritti: Array[Transform3D] = []
	var rotti: Array[Transform3D] = []
	var quanti := int(round(TAU * r / 0.874 / 2.0)) * 2
	for i in range(quanti):
		var a := TAU * (i + 0.5) / quanti
		var p := c + Vector3(sin(a) * r, 0, cos(a) * r)
		var sotto := false
		for q in l.punti:
			sotto = sotto or Vector2(p.x - float(q.x), p.z - float(q.z)).length() < 0.80          # lì c'è il plinto del braciere
		if sotto:
			continue
		var b := Basis(Vector3.UP, a + 0.05 * sin(i * 2.3))
		if i == quanti / 2 + 5:
			rotti.append(Transform3D(b.rotated(Vector3.UP, 0.35), p + Vector3(sin(a), 0, cos(a)) * 0.10))
		elif i % 2 == 0:
			coricati.append(Transform3D(b, p + Vector3(0, 0.012 * sin(i * 1.7), 0)))
		else:
			ritti.append(Transform3D(b * Basis(Vector3.RIGHT, 0.22 * sin(i * 1.3)), p + Vector3(0, -0.17, 0)))
	var fine := float(l.altare.z) + 0.80          # l'anello murato sul davanti dell'altare
	var z := c.z - r - 0.70
	var i2 := 0
	while z > fine:
		var b := Basis(Vector3.UP, PI / 2.0 + 0.06 * sin(i2 * 1.9))
		if i2 % 2 == 0:
			coricati.append(Transform3D(b, Vector3(0.03 * sin(i2 * 2.0), c.y, z)))
		else:
			ritti.append(Transform3D(b, Vector3(0, c.y - 0.10, z)))
		z -= 0.874
		i2 += 1
	Scolpiti.tante("tempio_anello_a", n, coricati, {}, 110.0)
	Scolpiti.tante("tempio_anello_b", n, ritti, {}, 110.0)
	Scolpiti.tante("tempio_anello_rotto", n, rotti, {}, 110.0)
	var corre := Corrente.new()
	corre.mezzo = c + Vector3(0, 0.22, 0)
	corre.raggio = r
	corre.capo = Vector3(c.x, 0.32, fine)
	n.add_child(corre)


# ------------------------------------------------------------------ per terra
static func _pavimento(n: Node3D, l: Dictionary, rng: RandomNumberGenerator) -> void:
	var quali: Array = [[] as Array[Transform3D], [] as Array[Transform3D], [] as Array[Transform3D], [] as Array[Transform3D]]
	for ix in range(-3, 4):
		for iz in range(-5, 4):
			if rng.randf() < 0.14:
				continue          # manca: lì spunta l'erba
			var p := Vector3(ix * 3.26 + rng.randf_range(-0.03, 0.03), 0.07 + rng.randf_range(-0.025, 0.03), -1.6 + iz * 3.26 + rng.randf_range(-0.03, 0.03))
			var b := Basis.from_euler(Vector3(rng.randf_range(-0.011, 0.011), (rng.randi() % 4) * PI / 2.0 + rng.randf_range(-0.012, 0.012), rng.randf_range(-0.011, 0.011)))
			(quali[[0, 1, 1, 2, 2, 3, 3][rng.randi() % 7]] as Array[Transform3D]).append(Transform3D(b, p))
	# il viale: lastre più rade, distese sul terreno (oltre i 28 m comincia a scendere)
	for k in range(9):
		if k % 4 == 2:
			continue
		var lx := 0.25 * sin(k * 1.9)
		var lz := 15.5 + k * 3.1
		var larga := 4.6 - 0.5 * (k % 3)
		var b := Basis.from_euler(Vector3(atan2(Luoghi._quota(l, lx, lz - 1.3) - Luoghi._quota(l, lx, lz + 1.3), 2.6), 0.05 * sin(k * 2.7),
				atan2(Luoghi._quota(l, lx + larga * 0.45, lz) - Luoghi._quota(l, lx - larga * 0.45, lz), larga * 0.9)))
		(quali[1 + k % 3] as Array[Transform3D]).append(Transform3D(b * Basis.from_scale(Vector3(larga / 3.2, 1.0, 0.90)), Vector3(lx, Luoghi._quota(l, lx, lz) + 0.06, lz)))
	for i in range(4):
		Scolpiti.tante("tempio_lastra_" + "abcd"[i], n, quali[i], {}, 170.0)


## Il viale: le stesse mani, con due dita alzate. Le due statue ammantate e gli alberi morti sono quelli delle terre aperte.
static func _viale(n: Node3D, s: Node3D, l: Dictionary) -> void:
	for c in l.colonne:
		if not c.has("viale"):
			continue
		var dove := Vector3(float(c.x), Luoghi._quota(l, float(c.x), float(c.z)), float(c.z))
		var h := float(c.h)
		var g := Scolpiti.crea("tempio_giura" if h > 4.0 else ("tempio_giura_rotta" if h > 2.0 else "tempio_giura_bassa"), n, dove, -0.16 * signf(dove.x), 1.0, {}, 230.0)
		if h > 4.0:
			Luoghi._posatoio(n, g.transform * Vector3(-0.35, 7.0, -0.45))
	for lato in [-1.0, 1.0]:
		var sr := RandomNumberGenerator.new()
		sr.seed = 77 + int(lato)
		var sen := Scenografia._statua(sr)
		sen.position = Vector3(lato * 5.6, 0, 25)
		sen.rotation.y = lato * -0.35
		sen.scale = Vector3.ONE * 1.45
		s.add_child(sen)
	var k := 0
	for a in l.alberi:
		var ar := RandomNumberGenerator.new()
		ar.seed = 900 + k
		var alb := Scenografia._albero_morto(ar)
		alb.position = Vector3(float(a.x), Luoghi._quota(l, float(a.x), float(a.z)) - 0.05, float(a.z))
		alb.rotation.y = k * 1.7
		alb.scale = Vector3.ONE * float(a.s)
		s.add_child(alb)
		Scenografia.posa(alb, func(x: float, z: float) -> float: return Luoghi._quota(l, x, z))
		for pp in alb.get_meta("posatoi", []):
			Luoghi._posatoio(n, alb.transform * (pp as Vector3))
		k += 1


## Conci venuti giù: basse, non fanno ostacolo.
static func _macerie(n: Node3D, rng: RandomNumberGenerator) -> void:
	var quali: Array = [[] as Array[Transform3D], [] as Array[Transform3D], [] as Array[Transform3D]]
	for k in range(22):
		var a := rng.randf() * TAU
		var d := rng.randf_range(7.0, 24.0)
		var q := Vector3(sin(a) * d, 0, cos(a) * d * 0.9 - 2.0)
		if (absf(q.x) < 3.2 and q.z > 9.0) or Vector2(q.x, q.z - 3.0).length() < 7.4 or (absf(q.x) < 7.6 and q.z < -8.0):
			continue          # il viale, il cerchio e il fondo della sala restano sgombri
		var b := Basis.from_euler(Vector3(rng.randf_range(-0.25, 0.25), rng.randf() * TAU, rng.randf_range(-0.25, 0.25)))
		(quali[k % 3] as Array[Transform3D]).append(Transform3D(b.scaled(Vector3.ONE * rng.randf_range(0.65, 1.15)), q + Vector3(0, -0.04, 0)))
	for i in range(3):
		Scolpiti.tante("tempio_blocco_" + "abc"[i], n, quali[i], {}, 120.0)


# ------------------------------------------------------------------ ciò che si muove
## Uno sbuffo di polvere chiara, a comando (`restart`): cade piano e si allarga.
static func polvere(g: Node3D, dove: Vector3, largo: Vector3, quanti: int, dura: float, grande: float, cade: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = quanti
	p.lifetime = dura
	p.one_shot = true
	p.emitting = false
	p.explosiveness = 0.55
	p.position = dove
	p.visibility_aabb = AABB(-largo - Vector3(3, 9, 3), largo * 2.0 + Vector3(6, 12, 6))
	p.visibility_range_end = 60.0
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = largo
	m.direction = Vector3(0, -1, 0)
	m.spread = 25.0
	m.initial_velocity_min = 0.1
	m.initial_velocity_max = 0.7
	m.gravity = Vector3(0, -cade, 0)
	m.damping_min = 0.2
	m.damping_max = 0.6
	m.angle_min = -180.0
	m.angle_max = 180.0
	m.scale_min = 0.5
	m.scale_max = 1.2
	var cresce := Curve.new()
	cresce.add_point(Vector2(0, 0.35))
	cresce.add_point(Vector2(1, 1.0))
	var ct := CurveTexture.new()
	ct.curve = cresce
	m.scale_curve = ct
	var tinta := Gradient.new()
	tinta.offsets = PackedFloat32Array([0.0, 0.12, 0.5, 1.0])
	tinta.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.32), Color(1, 1, 1, 0)])
	var gt := GradientTexture1D.new()
	gt.gradient = tinta
	m.color_ramp = gt
	p.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2.ONE * grande
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color(0.62, 0.57, 0.50)
	mat.albedo_texture = Equip.sbuffo()
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.billboard_keep_scale = true
	mat.roughness = 1.0
	q.material = mat
	p.draw_pass_1 = q
	g.add_child(p)
	return p


## Sta in cima a un braccio. Quando chi gioca ci passa sotto le dita si chiudono piano, tremando, e cade la polvere: come se chi regge si fosse accorto di lui.
class Stretta extends Node3D:
	var materia: ShaderMaterial
	var polvere: GPUParticles3D
	var quanto := 0.2                 # di quanto si chiude (radianti)
	var _t := 0.0
	var _verso := 0.0
	var _guarda := 0.0

	func _process(dt: float) -> void:
		_guarda -= dt
		if _guarda <= 0.0:
			_guarda = 0.2
			var d := Vector2(Tenebra.chi.x - global_position.x, Tenebra.chi.z - global_position.z).length()
			var prima := _verso
			_verso = 1.0 if d < (4.6 if prima > 0.5 else 3.6) else 0.0
			if _verso > prima and _t < 0.15:
				polvere.restart()
				Suoni.qui("roccia", global_position, -13.0, 0.62)
		if is_equal_approx(_t, _verso):
			return
		_t = move_toward(_t, _verso, dt / (2.2 if _verso > 0.5 else 5.0))
		var s := _t * _t * (3.0 - 2.0 * _t)
		materia.set_shader_parameter("stretta", quanto * s + 0.006 * sin(Time.get_ticks_msec() * 0.043) * sin(PI * _t))


## Dove sta in ginocchio il Giurato. Quando il custode è desto la pietra si è alzata: qui resta il basamento, col segno delle ginocchia e la fessura della spada. Torna quando lui non c'è più.
class Ginocchio extends Node3D:
	var chi_sta: Node3D
	var polvere: GPUParticles3D
	var _guarda := 0.0

	func _process(dt: float) -> void:
		_guarda -= dt
		if _guarda > 0.0:
			return
		_guarda = 0.35
		if Tenebra.chi == Vector3.INF or Tenebra.chi.distance_squared_to(global_position) > 14400.0:
			return
		var via := get_tree().get_first_node_in_group("giurato_desto") != null
		if via == chi_sta.visible:
			chi_sta.visible = not via
			polvere.restart()


## Un chiarore che di notte corre lungo la catena, dall'altare al cerchio e ritorno: come se qualcuno, dall'altra parte, la tirasse.
class Corrente extends OmniLight3D:
	var mezzo := Vector3.ZERO
	var raggio := 6.0
	var capo := Vector3.ZERO
	var _t := 0.0

	func _ready() -> void:
		light_color = ACQUA
		omni_range = 2.6
		light_energy = 0.0
		light_specular = 0.3
		visible = false

	func _process(dt: float) -> void:
		var si := Tenebra.buio > 0.25 and Tenebra.chi != Vector3.INF and Tenebra.chi.distance_squared_to(global_position) < 4900.0
		if visible != si:
			visible = si
		if not si:
			return
		_t = fmod(_t + dt / 24.0, 1.0)
		var entra := 0.10          # quanta parte del giro è il tratto dall'altare al cerchio
		var nodo := mezzo + Vector3(0, 0, -raggio)
		if _t < entra:
			position = capo.lerp(nodo, _t / entra)
		elif _t > 1.0 - entra:
			position = nodo.lerp(capo, (_t - 1.0 + entra) / entra)
		else:
			var a := PI + TAU * (_t - entra) / (1.0 - 2.0 * entra)
			position = mezzo + Vector3(sin(a), 0, cos(a)) * raggio
		light_energy = 1.7 * Tenebra.buio * (0.75 + 0.25 * sin(_t * 90.0)) * smoothstep(0.0, 0.03, _t) * smoothstep(1.0, 0.97, _t)
