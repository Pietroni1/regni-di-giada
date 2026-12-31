class_name Relitti
extends Node3D
## Quello che resta dei tre Esattori per chi a Tegata ha detto di no (note/finale.md): fuori dalla porta grande del villaggio, nell'erba dove aspettavano ogni tramonto, ci sono le loro cose.
## L'elmo di Omote coricato su un corno, con una delle sue facce accanto; la tavoletta di Nanashi, alta sei metri e bianca, dove la gente sta riscrivendo i nomi da sé; la campana di Kotoba,
## crepata da parte a parte. Le vede solo chi ha risposto no: le mette e le toglie Apparizioni.
## Sono anche ostacoli, ma solo per chi le vede (il server non ne sa niente: chi gioca viene spinto fuori dal suo client).

const RIGHE := {
	"elmo": "L'elmo è vuoto. Dentro ci ha fatto il nido una cornacchia.",
	"tavola": "Sulla tavoletta non c'è scritto niente. In basso, col carbone, qualcuno ha cominciato: Bo. Lin. Gao. Mei.",
	"campana": "La campana ha una crepa da parte a parte. Non suona più. I bambini ci giocano a nascondino.",
}
const NOMI := ["Bo", "Lin", "Gao", "Fu", "Mei", "Shou", "Lu"]

var gioco
var kid := ""
var _punti := {}                         # che cosa → Vector3: per la riga da leggere quando ci si avvicina
var _ostacoli: Array = []
var _occupato: Array = []
static var _lette := {}


static func crea(g, villaggio: String) -> Relitti:
	var r := Relitti.new()
	r.gioco = g
	r.kid = villaggio
	g.add_child(r)
	return r


func _ready() -> void:
	if has_meta("prova"):
		call("_" + String(get_meta("prova")), Vector3.ZERO)
		rotation.y = -float(Dati.gioco.villaggi[kid].a)
		return
	var presi: Array = []
	_campana(_posto(1.0, 30.0, 8.0, presi))
	_elmo(_posto(-1.0, 22.0, 5.5, presi))
	_tavola(_posto(1.0, 17.0, 3.0, presi))
	(Dati.gioco.ostacoli as Array).append_array(_ostacoli)
	Dati._caselle.clear()


func _exit_tree() -> void:
	for o in _ostacoli:
		(Dati.gioco.ostacoli as Array).erase(o)
	Dati._caselle.clear()


## Quello che c'è già attorno al villaggio: [x, z, quanto occupa]. Alberi e scenografia non sono ostacoli, ma una campana con un ciliegio dentro non si può guardare.
func _attorno() -> Array:
	var c := Dati.nel_villaggio(kid, 0.0, 0.0)
	var l: Array = []
	for o: Dictionary in Dati.gioco.ostacoli:
		if absf(float(o.x) - c.x) < 125.0 and absf(float(o.z) - c.y) < 125.0:
			l.append([float(o.x), float(o.z), float(o.get("r", maxf(float(o.get("hw", 1.0)), float(o.get("hd", 1.0))))) + 1.0])
	for specie in Dati.gioco.vegetazione:
		for q: Array in Dati.gioco.vegetazione[specie]:
			if absf(float(q[0]) - c.x) < 125.0 and absf(float(q[2]) - c.y) < 125.0:
				l.append([float(q[0]), float(q[2]), float({"roccia": 1.5, "cespuglio": 1.0, "bambu": 2.0}.get(specie, 3.4)) * float(q[3])])
	for q: Array in Dati.gioco.SCENOGRAFIA:
		if absf(float(q[1]) - c.x) < 125.0 and absf(float(q[2]) - c.y) < 125.0:
			l.append([float(q[1]), float(q[2]), 2.0])
	return l


## Un posto libero e in piano fuori dalla porta, da un lato della strada (`lato`), largo `r`; `largo`: a quanti metri dalla strada lo si vorrebbe.
func _posto(lato: float, largo: float, r: float, presi: Array) -> Vector3:
	if _occupato.is_empty():
		_occupato = _attorno()
	var meglio := INF
	var scelto := Vector3.ZERO
	for i in range(14):
		for j in range(12):
			var lx := lato * (13.0 + r + j * 2.6)
			var lz := 52.0 + i * 3.0
			var p := Dati.nel_villaggio(kid, lx, lz)
			var voto := absf(absf(lx) - largo) * 0.10 + absf(lz - 68.0) * 0.07
			for q: Array in _occupato:
				voto += maxf(0.0, r + float(q[2]) + 0.8 - Vector2(float(q[0]) - p.x, float(q[1]) - p.y).length()) * 2.5
			if voto > meglio:
				continue
			for q: Array in presi:
				voto += maxf(0.0, r + float(q[1]) + 5.0 - Vector2(q[0].x - p.x, q[0].z - p.y).length()) * 4.0
			var y := Dati.altezza(p.x, p.y)
			for k in range(8):
				voto += absf(Dati.altezza(p.x + sin(k * TAU / 8.0) * r, p.y + cos(k * TAU / 8.0) * r) - y) * 0.6
			if voto < meglio:
				meglio = voto
				scelto = Vector3(p.x, y, p.y)
	presi.append([scelto, r])
	return scelto


## Al banco (anteprima_esattori.gd, --relitto=elmo|tavola|campana): una cosa sola, nell'origine.
static func prova(che: String) -> Relitti:
	var r := Relitti.new()
	r.kid = "fenice"
	r.set_meta("prova", che)
	return r


func _gruppo(p: Vector3, gira: float) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.global_position = p
	n.rotation.y = float(Dati.gioco.villaggi[kid].a) + gira
	return n


func _pezzo(forma: Variant, mat: Material, dove: Node3D, p: Vector3, giri := Vector3.ZERO, k := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Esattori.forma(forma) if forma is String else forma
	mi.material_override = mat
	dove.add_child(mi)
	mi.position = p
	mi.rotation = giri
	mi.scale = k
	mi.visibility_range_end = 210.0
	return mi


func _tondo(p: Vector3, r: float) -> void:
	_ostacoli.append({"t": "circle", "x": p.x, "z": p.z, "r": r})


# ------------------------------------------------------------------ le tre cose
## Ferro e lacca, spenti: gli stessi colori di quando camminava (esattori.gd), senza la brace.
func _elmo(p: Vector3) -> void:
	var g := _gruppo(p, PI + 0.30)
	var ferro := SaleEsattori.materia_esa("esa_materia", {"tipo": 0, "colore": Color(0.052, 0.040, 0.038), "colore_b": Color(0.200, 0.085, 0.040), "terzo": Color(0.060, 0.016, 0.014), "oro": Color(0.44, 0.29, 0.11),
			"acceso": Color.BLACK, "forza": 0.0, "bordo_col": Color(0.60, 0.55, 0.50), "bordo": 0.15, "chiaro": 0.02})
	_pezzo("omote_elmo", ferro, g, Vector3(0, 0.55, 0), Vector3(-0.20, 0.15, 0.46), Vector3.ONE)          # posato sull'orlo, un corno più alto dell'altro
	var faccia := SaleEsattori.materia_esa("esa_materia", {"tipo": 1, "colore": Color(0.56, 0.51, 0.43), "colore_b": Color(0.27, 0.014, 0.012), "oro": Color(0.36, 0.23, 0.085), "terzo": Color(0.012, 0.010, 0.012),
			"acceso": Color.BLACK, "forza": 0.0, "bordo_col": Color(0.60, 0.60, 0.60), "bordo": 0.12, "misura": 2.6, "chiaro": 0.02})
	_pezzo("maschera_fanciulla", faccia, g, Vector3(4.9, 1.05, 2.4), Vector3(-0.62, -0.35, 0.16), Vector3.ONE * 2.6)
	_pezzo("maschera_okina", faccia, g, Vector3(-4.3, 0.30, 4.2), Vector3(-1.42, 0.7, -0.10), Vector3.ONE * 2.0)
	_tondo(p, 3.4)
	_punti["elmo"] = p


## Alta sei metri, piantata storta, di legno chiaro. I nomi li stanno riscrivendo in basso, dove arriva il braccio; l'ultimo è quello di chi guarda.
func _tavola(p: Vector3) -> void:
	var g := _gruppo(p, PI + 0.25)
	var legno := SaleEsattori.materia_esa("esa_materia", {"tipo": 0, "colore": Color(0.60, 0.53, 0.41), "colore_b": Color(0.40, 0.33, 0.24), "terzo": Color(0.45, 0.38, 0.28), "oro": Color(0.40, 0.32, 0.20),
			"acceso": Color.BLACK, "forza": 0.0, "bordo_col": Color(0.60, 0.60, 0.60), "bordo": 0.10, "misura": 0.4, "chiaro": 0.02})
	var tav := _nodo(g, Vector3(0, -0.5, 0), Vector3(-0.10, 0, 0.09))
	_pezzo("tavoletta", legno, tav, Vector3(0, 6.6, 0), Vector3.ZERO, Vector3(10.5, 6.6, 9.0))
	var chi: Array = NOMI.duplicate()
	if gioco != null and gioco.me != null and String(gioco.me.nome) != "":
		chi.append(String(gioco.me.nome))
	for i in range(chi.size()):
		var l := Label3D.new()
		l.text = String(chi[i])
		l.font = Stile.titoli()
		l.font_size = 96
		l.pixel_size = 0.0034 + 0.0006 * sin(i * 2.7)
		l.modulate = Color(0.05, 0.04, 0.04, 0.94)
		l.outline_size = 0
		l.shaded = true
		l.double_sided = false
		l.alpha_cut = Label3D.ALPHA_CUT_DISCARD
		l.position = Vector3((-0.52 if i % 2 == 0 else 0.46) + 0.08 * sin(i * 3.1), 3.0 - 0.36 * (i / 2) - 0.10 * (i % 2), 0.235)
		l.rotation.z = 0.10 * sin(i * 1.7)
		l.visibility_range_end = 40.0
		tav.add_child(l)
	# quelle piccole, cadute attorno: bianche anche loro
	var posti: Array = []
	var num: Array = []
	var dado := RandomNumberGenerator.new()
	dado.seed = 77
	for i in range(34):
		var a := dado.randf() * TAU
		var d := 1.6 + 3.4 * sqrt(dado.randf())
		var q := p + Vector3(sin(a) * d, 0, cos(a) * d)
		var terra := Dati.altezza(q.x, q.z) - p.y
		posti.append(Transform3D(Basis(Vector3.UP, dado.randf() * TAU) * Basis(Vector3.RIGHT, PI * 0.5 + dado.randf_range(-0.15, 0.15)) * Basis.from_scale(Vector3(1.5, 0.95, 1.5)), Vector3(sin(a) * d, terra + 0.05, cos(a) * d).rotated(Vector3.UP, -g.rotation.y)))
		num.append(Color(dado.randf(), 0.0, 1.0, dado.randf()))
	SaleEsattori.tante(g, Esattori.forma("tavoletta"), legno, posti, num)
	_tondo(p, 1.5)
	_punti["tavola"] = p


func _nodo(dove: Node3D, p: Vector3, giri: Vector3) -> Node3D:
	var n := Node3D.new()
	dove.add_child(n)
	n.position = p
	n.rotation = giri
	return n


## La campana, alta tredici metri, affondata nel prato da un lato. La crepa sale dal labbro fin quasi alla corona.
func _campana(p: Vector3) -> void:
	var g := _gruppo(p, PI - 0.35)
	var bronzo := SaleEsattori.materia_esa("esa_materia", {"tipo": 3, "chiaro": 0.02, "colore": Color(0.170, 0.112, 0.058), "colore_b": Color(0.090, 0.150, 0.110), "oro": Color(0.46, 0.31, 0.12), "acceso": Color.BLACK, "forza": 0.0,
			"bordo_col": Color(0.60, 0.60, 0.55), "bordo": 0.15, "grana": 0.7})
	var paglia := SaleEsattori.materia_esa("esa_materia", {"tipo": 7, "chiaro": 0.02, "colore": Color(0.360, 0.270, 0.150), "colore_b": Color(0.150, 0.110, 0.060), "oro": Color(0.24, 0.016, 0.012), "bordo": 0.1, "misura": 1.5, "grana": 0.6})
	var n := _nodo(g, Vector3(0, -2.5, 0), Vector3(-0.17, 0, 0.30))
	_pezzo("kotoba_campana", bronzo, n, Vector3.ZERO, Vector3.ZERO, Vector3.ONE * 0.92)
	_pezzo("corda_sacra", paglia, n, Vector3(0, -0.35, 0), Vector3(0.05, 0.4, -0.04), Vector3.ONE * 0.92)
	var nero := StandardMaterial3D.new()
	nero.albedo_color = Color(0.012, 0.010, 0.009)
	nero.roughness = 1.0
	nero.metallic_specular = 0.0
	nero.cull_mode = BaseMaterial3D.CULL_DISABLED
	var vivo := SaleEsattori.materia_esa("esa_materia", {"tipo": 0, "colore": Color(0.62, 0.43, 0.20), "colore_b": Color(0.40, 0.25, 0.10), "terzo": Color(0.5, 0.3, 0.12), "oro": Color(0.70, 0.50, 0.22), "acceso": Color.BLACK, "forza": 0.0,
			"bordo": 0.0, "chiaro": 0.05})          # il bronzo nuovo, dove si è spezzata
	_pezzo(_crepa(0.040, 0.05), vivo, n, Vector3.ZERO, Vector3.ZERO, Vector3.ONE * 0.92)
	_pezzo(_crepa(0.0, 0.09), nero, n, Vector3.ZERO, Vector3.ZERO, Vector3.ONE * 0.92)
	_tondo(p, 6.4)
	_punti["campana"] = p


## La crepa: una striscia a zig zag che segue il fianco della campana (il raggio, quota per quota, si legge dai suoi punti). `piu`: quanto è più larga; `fuori`: quanto sta staccata.
static func _crepa(piu: float, fuori: float) -> ArrayMesh:
	var v: PackedVector3Array = Esattori.forma("kotoba_campana").surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var raggi := PackedFloat32Array()
	raggi.resize(40)
	for q in v:
		var a := absf(wrapf(atan2(q.x, q.z), -PI, PI))
		if a < 0.42 and q.y >= 0.0:
			var k := mini(int(q.y / 0.35), 39)
			raggi[k] = maxf(raggi[k], Vector2(q.x, q.z).length())
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prima := []
	for i in range(25):
		var t := i / 24.0
		var y := t * 9.6
		var a := 0.05 + 0.16 * sin(i * 2.4) * (0.4 + t) + 0.10 * t
		var r := maxf(raggi[mini(int(y / 0.35), 39)], 2.0) + fuori
		var l := (0.150 * pow(1.0 - t, 1.3) + 0.014) * (0.75 + 0.5 * absf(sin(i * 5.3))) + piu * (1.0 - 0.6 * t)
		var ora := [Vector3(sin(a - l) * r, y, cos(a - l) * r), Vector3(sin(a + l) * r, y, cos(a + l) * r)]
		if i > 0:
			for q: Vector3 in [prima[0], ora[0], ora[1], prima[0], ora[1], prima[1]]:
				st.set_normal(Vector3(q.x, 0, q.z).normalized())
				st.add_vertex(q)
		prima = ora
	return st.commit()


# ------------------------------------------------------------------ leggere
func _process(_dt: float) -> void:
	if gioco == null or gioco.me == null:
		return
	for che in _punti:
		if _lette.has(che):
			continue
		var p: Vector3 = _punti[che]
		if Vector2(p.x - gioco.me.x, p.z - gioco.me.z).length() < (10.5 if che == "campana" else 7.0):
			_lette[che] = true
			gioco.hud.momenti.passo(String(RIGHE[che]))
			gioco.hud.riga_chat(String(RIGHE[che]), Color(0.86, 0.80, 0.66))
