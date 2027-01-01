class_name Serpi
extends RefCounted
## Le serpi delle zone alte, nello stile antico: Serpe delle Dune, Sputabraci e Cobra dell'Eclissi (élite) nella Distesa; Serpe del Lago e Serpente del Sonno Leggero (élite) nel Lago.
## Ferme stanno arrotolate e sembrano un mucchio di corda vecchia; in caccia strisciano e si drizzano. I gesti sono quelli delle figure mosse da codice (Mostri.Fluttuante, Famiglie.Desta).
## Il corpo è un tubo solo che si piega su trenta ossa in fila, disposte a ogni fotogramma da `_disponi`; il cappuccio e le pinne sono membrane cucite alle stesse ossa, perciò seguono il collo
## quando scatta. Teste, mascelle e quello che portano addosso sono scolpiti (tools/effetti/creature_serpi.py); pelle e squame le dipinge creatura_antica.

const FILE := "creature_serpi"
## testa: il nome dei suoi pezzi. corpo: [grossezza, larga, alta]. cappuccio: quanto si apre (0 = non ne ha). pelle e ventre: le materie (creatura_antica.gdshaderinc). spine: quante sul dorso.
const SERPI := {
	# la vipera cornuta: sabbia e ruggine, il sonaglio d'osso finisce col campanello di un pellegrino
	"serpe_dune": {"testa": "duna", "corpo": [1.0, 1.0, 0.86], "cappuccio": 0.0, "fitto": 40.0, "spine": 0,
		"pelle": {"prima": [Color("86643a"), 0.0, 0.1, 0.0, 4], "seconda": [Color("a8906a"), 0.0, 0.0, 0.0, 5], "terza": [Color("ffa020"), 0.0, 0.3, 1.5, 9], "macchia": Color("2c1a10"), "macchie": 0.5, "fasce": 1.9},
		"ventre": [Color("7c6440"), 0.0, 0.1, 0.0, 4]},
	# bruciata: crosta nera, sfiati e gola con la brace; al collo il ferro di chi la teneva alla fornace
	"serpe_sputabraci": {"testa": "brace", "corpo": [1.12, 1.06, 0.9], "cappuccio": 0.45, "fitto": 40.0, "spine": 24,
		"pelle": {"prima": [Color("64443a"), 0.0, 0.1, 0.0, 4], "seconda": [Color("6a5848"), 0.0, 0.0, 0.0, 5], "terza": [Color("ff5a10"), 0.0, 0.3, 1.9, 9], "macchia": Color("140c0a"), "macchie": 0.8, "fasce": 2.6},
		"ventre": [Color("70503c"), 0.0, 0.1, 0.0, 4],
		"tela": {"prima": [Color("7c4432"), 0.0, 0.0, 0.0, 0], "seconda": [Color("54443a"), 0.0, 0.0, 0.0, 5], "terza": [Color("ff5a10"), 0.0, 0.0, 1.0, 9], "macchia": Color("2c1410"), "macchie": 0.6, "strappi": 0.35, "buchi": 0.0},
		"gola": Color(1.0, 0.45, 0.1)},
	# l'anguilla annegata: larga di fianchi, fango e alghe, denti ad ago, le branchie che si aprono a ventaglio
	"serpe_lago": {"testa": "lago", "corpo": [0.94, 0.80, 1.12], "cappuccio": 0.34, "fitto": 40.0, "spine": 0, "pinna": 0.24,
		"pelle": {"prima": [Color("546e64"), 0.0, 0.5, 0.0, 4], "seconda": [Color("a39e80"), 0.0, 0.1, 0.0, 5], "terza": [Color("7ac8a8"), 0.0, 0.5, 0.9, 9], "macchia": Color("141f1c"), "macchie": 0.6, "fasce": 0.9},
		"ventre": [Color("70725a"), 0.0, 0.4, 0.0, 4],
		"tela": {"prima": [Color("5e6e5a"), 0.0, 0.3, 0.0, 0], "seconda": [Color("7c7c62"), 0.0, 0.0, 0.0, 5], "terza": [Color("7ac8a8"), 0.0, 0.0, 0.4, 9], "macchia": Color("202c24"), "macchie": 0.5, "strappi": 0.55, "buchi": 0.05}},
	# il vecchio del santuario: osso e muschio; la corda di paglia che doveva tenerlo addormentato, le carte, lo specchio annerito
	"serpente_sacro": {"testa": "sacra", "corpo": [1.06, 1.0, 0.92], "cappuccio": 0.86, "fitto": 62.0, "spine": 0,
		"pelle": {"prima": [Color("92866c"), 0.0, 0.1, 0.0, 4], "seconda": [Color("8c7c5e"), 0.0, 0.0, 0.0, 5], "terza": [Color("58a8d8"), 0.0, 0.4, 1.3, 9], "macchia": Color("3a3a26"), "macchie": 0.7, "fasce": 0.7},
		"ventre": [Color("847858"), 0.0, 0.1, 0.0, 4],
		"tela": {"prima": [Color("807458"), 0.0, 0.0, 0.0, 0], "seconda": [Color("a89a78"), 0.0, 0.0, 0.0, 5], "terza": [Color("58a8d8"), 0.0, 0.0, 0.6, 9], "macchia": Color("4a4430"), "macchie": 0.6, "strappi": 0.45, "buchi": 0.12}},
	# il cobra: nero e sangue secco; la corona d'ossa, e sulla membrana il disco di bronzo che gli hanno inchiodato
	"cobra_eclissi": {"testa": "eclissi", "corpo": [1.04, 1.0, 0.9], "cappuccio": 1.0, "fitto": 56.0, "spine": 22,
		"pelle": {"prima": [Color("5c444a"), 0.0, 0.2, 0.0, 4], "seconda": [Color("9c8462"), 0.0, 0.0, 0.0, 5], "terza": [Color("ff3a14"), 0.0, 0.3, 1.7, 9], "macchia": Color("4a100c"), "macchie": 0.5, "fasce": 1.5},
		"ventre": [Color("6c543e"), 0.0, 0.1, 0.0, 4],
		"tela": {"prima": [Color("7a342a"), 0.0, 0.0, 0.0, 0], "seconda": [Color("5e4834"), 0.0, 0.0, 0.0, 5], "terza": [Color("ff3a14"), 0.0, 0.0, 1.0, 9], "macchia": Color("3c1210"), "macchie": 0.6, "strappi": 0.35, "buchi": 0.0}},
}
## Quello che hanno addosso: pezzo → [materia, su quale osso del collo (0 coda … 29 testa), …]. Sta fermo sul collo e lo segue.
const ROBA := {
	"sonaglio": {"prima": [Color("8a6a38"), 1.0, 0.3, 0.0, 0], "seconda": [Color("b09a70"), 0.0, 0.0, 0.0, 5], "fitto": 60.0},
	"collare": {"prima": [Color("6a4a3a"), 1.0, 0.1, 0.0, 0], "fitto": 60.0},
	"disco": {"prima": [Color("a8743a"), 1.0, 0.3, 0.0, 0], "seconda": [Color("2c2426"), 1.0, 0.2, 0.0, 2], "terza": [Color("ff3a14"), 0.0, 0.0, 2.0, 9], "fitto": 84.0},
	"corda": {"prima": [Color("94825a"), 0.0, 0.0, 0.0, 6], "seconda": [Color("8c9490"), 1.0, 0.6, 0.0, 0], "macchia": Color("2e2a18"), "macchie": 0.6, "fitto": 84.0},
	"carte": {"prima": [Color("ccc09c"), 0.0, 0.0, 0.0, 8], "macchia": Color("2c2014"), "macchie": 0.5, "fitto": 84.0, "strappi": 0.0, "buchi": 0.0, "sventola": 0.05},
	"lingua": {"prima": [Color("6a1418"), 0.0, 0.2, 0.0, 0], "fitto": 60.0},
}


static func ha(ty: String) -> bool:
	return SERPI.has(ty)


static func crea(ty: String, scala: float) -> Personaggio:
	return Serpe.crea(ty, SERPI[ty], scala)


class Serpe:
	extends Famiglie.Desta
	const N := 30                # ossa della spina, dalla coda alla testa
	const M := 8                 # ossa del cappuccio: stanno sul collo come quelle della spina, ma si allargano
	const LUNGA := 3.3
	const DA_COLLO := 0.735      # il cappuccio nasce qui (0 coda … 1 testa)
	const CARDINE := Vector3(0, -0.032, 0.0)
	const FITTE := 1.4           # le squame del dorso: quante volte più piccole di quelle delle altre creature
	var spina: Skeleton3D        # (non `scheletro`: quello è delle persone e delle bestie, con le loro animazioni)
	var testa: Node3D
	var mascella: Node3D
	var lingua: Node3D
	var gola: MeshInstance3D
	var sbuffo: GPUParticles3D
	var tela: MeshInstance3D     # la membrana del cappuccio
	var apre := 0.0              # quanto è largo il cappuccio (0 = non ne ha)
	var onda := 0.0
	var raggi: Array[float] = []
	var addosso: Array = []      # [nodo, osso, quanto si scosta]: le cose legate al collo e alla coda
	var _quadri: Array[Transform3D] = []
	var _lume := -1.0            # quanto sono accesi gli occhi adesso

	static func crea(ty: String, r: Dictionary, sc: float) -> Personaggio:
		var p := Serpe.new()
		p.scala = sc
		p.apre = float(r.cappuccio)
		p.altezza = 1.95 * sc
		p.gesti = {"attacco": [1.05, 0.42], "attacco_2": [1.1, 0.46]} if p.apre >= 0.8 else {"attacco": [0.95, 0.38], "attacco_2": [1.0, 0.42]}
		p.perno = Node3D.new()
		p.perno.scale = Vector3.ONE * sc
		p.add_child(p.perno)
		var forma: Array = r.corpo
		for i in range(N):
			p.raggi.append(Serpe._raggio(float(i) / float(N - 1)) * float(forma[0]))
		# la spina: ossa sciolte, tutte figlie della figura (ognuna va dove dice `_disponi`)
		p.spina = Skeleton3D.new()
		p.spina.name = "spina"
		for i in range(N + M):
			p.spina.add_bone("v%d" % i)
			p.spina.set_bone_rest(i, Transform3D(Basis.IDENTITY, Vector3(0, 0, Serpe._quale(i) * LUNGA)))
		p.perno.add_child(p.spina)
		for n in p.spina.get_children(true):
			if n is PhysicalBoneSimulator3D:           # Godot ne mette uno in ogni scheletro: qui non serve e costa
				p.spina.remove_child(n)
				n.free()
		var fitto := float(r.fitto)
		var k := "serpe:" + ty
		var pelle: Dictionary = r.pelle
		var mt := CreatureAntiche.materia(k, pelle.merged({"fitto": fitto, "fasce": 0.0}, true))          # (in testa niente fasce: lì la posizione lungo il corpo non c'è)
		var mc := CreatureAntiche.materia(k + ":corpo", pelle.merged({"fitto": fitto, "seconda": r.ventre, "fasce": float(pelle.fasce) / FITTE}, true))
		p._cuci(Serpe._corpo(k, forma, int(r.spine), fitto), mc, true)
		if r.has("tela"):
			var mo := CreatureAntiche.materia(k, (r.tela as Dictionary).merged({"fitto": fitto}), true)
			if r.has("pinna"):
				p._cuci(Serpe._pinna(k, forma, float(r.pinna)), mo, false)
			if p.apre > 0.0:
				p.tela = p._cuci(Serpe._cappuccio(p.apre > 0.8), mo, p.apre > 0.8)
		# la testa
		var t := String(r.testa)
		p.testa = Node3D.new()
		p.perno.add_child(p.testa)
		CreatureAntiche.metti(FILE, t + "_testa", mt, p.testa)
		p.mascella = Node3D.new()
		p.mascella.position = CARDINE
		p.testa.add_child(p.mascella)
		CreatureAntiche.metti(FILE, t + "_mascella", mt, p.mascella, Vector3.ZERO, Vector3.ZERO, false)
		p.lingua = Node3D.new()
		p.lingua.position = Vector3(0, -0.042, 0.36 if t != "lago" else 0.50)
		p.testa.add_child(p.lingua)
		CreatureAntiche.metti(FILE, "lingua", CreatureAntiche.materia("serpe:lingua", ROBA.lingua), p.lingua, Vector3.ZERO, Vector3.ZERO, false)
		if r.has("gola"):
			# la gola dello Sputabraci: una brace che si gonfia quando sta per sputare
			p.gola = CreatureAntiche.metti(FILE, "brace_gola", mt, p.testa, Vector3(0, -0.105, -0.03), Vector3.ZERO, false)
			p.sbuffo = Famiglie._sbuffo(r.gola, 14, 0.08, -2.0)
			p.sbuffo.position = Vector3(0, 0, 0.5)
			p.testa.add_child(p.sbuffo)
		match t:
			"duna":
				p._lega("duna_sonaglio", "sonaglio", 0)
			"brace":
				p._lega("brace_collare", "collare", N - 7, 0.0, Vector3(0.94, 0.84, 1.0))
			"eclissi":
				p._lega("eclissi_disco", "disco", N - 6, 0.112, Vector3.ONE * 0.9)
			"sacra":
				p._lega("sacra_corda", "corda", N - 7, 0.0, Vector3(1.0, 0.94, 1.0))
				p._lega("sacra_carte", "carte", N - 7, 0.0, Vector3(1.0, 0.94, 1.0))
		p._quadri.resize(N)
		p._disponi(0.0)
		return p

	func _cuci(m: ArrayMesh, mat: Material, ombra: bool) -> MeshInstance3D:
		var mi := MeshInstance3D.new()
		mi.mesh = m
		mi.skin = Serpe._pelle()
		mi.material_override = mat
		mi.custom_aabb = AABB(Vector3(-4, -1, -4), Vector3(8, 5, 8))
		if not ombra:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		spina.add_child(mi)
		mi.skeleton = NodePath("..")
		return mi

	## Una cosa legata al corpo all'osso `osso`; `fuori` = quanto sporge dal davanti del collo (e allora guarda avanti, come il disco del cobra).
	func _lega(pezzo: String, che: String, osso: int, fuori := 0.0, quanto := Vector3.ONE) -> void:
		var n := Node3D.new()
		perno.add_child(n)
		CreatureAntiche.metti(FILE, pezzo, CreatureAntiche.materia("serpe:" + che, ROBA[che], che == "carte"), n, Vector3.ZERO, Vector3.ZERO, false).scale = quanto
		addosso.append([n, osso, fuori])

	# -------------------------------------------------------------- le mesh (una per specie, condivise)
	## Quanto è grossa: la coda sottile, il ventre pieno, il collo stretto sotto la testa.
	static func _raggio(u: float) -> float:
		return 0.168 * (0.16 + 0.84 * smoothstep(0.0, 0.34, u)) * (1.0 - 0.34 * smoothstep(0.62, 0.90, u)) * (1.0 - 0.5 * smoothstep(0.965, 1.0, u))          # (in cima si stringe: finisce dentro la testa)

	## A che altezza del corpo sta un osso: prima i trenta della spina, poi gli otto del cappuccio.
	static func _quale(i: int) -> float:
		return float(i) / float(N - 1) if i < N else lerpf(DA_COLLO, 1.0, float(i - N) / float(M - 1))

	static func _pelle() -> Skin:
		if not Mostri._mesh.has("serpe:pelle"):
			var s := Skin.new()
			for i in range(N + M):
				s.add_bind(i, Transform3D(Basis.IDENTITY, Vector3(0, 0, -Serpe._quale(i) * LUNGA)))
			Mostri._mesh["serpe:pelle"] = s
		return Mostri._mesh["serpe:pelle"]

	## Un punto in più per la mesh che cresce: dov'è a serpe dritta, la sua normale, i dati, e le due ossa che se lo dividono.
	## La normale di CUSTOM1 serve solo alla luce dipinta (chiaro sopra, scuro sotto): il collo sta dritto, perciò lì è «sopra» tutto attorno, e il ventre che guarda chi combatte non resta nero.
	static func _punta(a: Dictionary, p: Vector3, n: Vector3, c: Color, uv: Vector2, primo: int, quante: int, u: float, dritta := 0.0) -> void:
		a.p.append(p)
		a.n.append(n)
		a.c.append(c)
		a.u.append(uv)
		a.q.append_array([p.x, p.y, p.z])
		a.r.append_array([n.x, lerpf(n.y, 0.55, dritta), n.z])
		var f := clampf(u, 0.0, 1.0) * float(quante - 1)
		var i := mini(int(f), quante - 2)
		a.b.append_array([primo + i, primo + i + 1, 0, 0])
		a.w.append_array([1.0 - (f - i), f - i, 0.0, 0.0])

	static func _vuota() -> Dictionary:
		return {"p": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "u": PackedVector2Array(), "q": PackedFloat32Array(), "r": PackedFloat32Array(), "b": PackedInt32Array(),
			"w": PackedFloat32Array(), "i": PackedInt32Array()}

	static func _chiudi(a: Dictionary) -> ArrayMesh:
		var v := []
		v.resize(Mesh.ARRAY_MAX)
		v[Mesh.ARRAY_VERTEX] = a.p
		v[Mesh.ARRAY_NORMAL] = a.n
		v[Mesh.ARRAY_COLOR] = a.c
		v[Mesh.ARRAY_TEX_UV] = a.u
		v[Mesh.ARRAY_CUSTOM0] = a.q
		v[Mesh.ARRAY_CUSTOM1] = a.r
		v[Mesh.ARRAY_BONES] = a.b
		v[Mesh.ARRAY_WEIGHTS] = a.w
		v[Mesh.ARRAY_INDEX] = a.i
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, v, [], {}, (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
		return m

	## Una rete di `righe` × `colonne` punti già messi: i suoi triangoli. `da` = il primo punto.
	static func _rete(a: Dictionary, da: int, righe: int, colonne: int, girata := false) -> void:
		for j in range(righe - 1):
			for k in range(colonne - 1):
				var i := da + j * colonne + k
				a.i.append_array([i, i + 1, i + colonne, i + 1, i + colonne + 1, i + colonne] if girata else [i, i + colonne, i + 1, i + 1, i + colonne, i + colonne + 1])

	## Il tubo: il dorso (prima materia, squame) e il ventre (seconda, piastre larghe quanto lui), con la cresta bassa della schiena e le spine.
	static func _corpo(k: String, forma: Array, spine: int, fitto: float) -> ArrayMesh:
		if Mostri._mesh.has(k + ":corpo"):
			return Mostri._mesh[k + ":corpo"]
		const GIRI := 60
		const DORSO := 12
		const VENTRE := 5
		const MEZZO := 2.16                                    # fin dove arriva il dorso, in radianti dalla cima
		var largo := float(forma[1])
		var alto := float(forma[2])
		var a := _vuota()
		for parte in range(2):
			var col := DORSO + 1 if parte == 0 else VENTRE + 1
			var da: int = a.p.size()
			for j in range(GIRI + 1):
				var u := float(j) / float(GIRI)
				var rr := Serpe._raggio(u) * float(forma[0])
				for c in range(col):
					var x := float(c) / float(col - 1)
					var an := lerpf(-MEZZO, MEZZO, x) if parte == 0 else lerpf(MEZZO, TAU - MEZZO, x)
					var s := sin(an)
					var g := cos(an)
					var r := rr * (1.0 + 0.10 * pow(maxf(g, 0.0), 10.0) + 0.035 * sin(u * 61.0 + an * 2.0) * sin(u * 23.0))
					var q := Vector3(s * r * largo, maxf(g, -0.80) * r * alto, u * LUNGA)
					var n := Vector3(s / largo, (g if g > -0.80 else -1.0) / alto, 0.0).normalized()
					# le squame seguono il giro del corpo; le piastre del ventre sono una sola per fila, da un fianco all'altro
					var uv := Vector2(an * rr + 0.003, u * LUNGA) * FITTE if parte == 0 else Vector2((0.25 + 0.03 * (x - 0.5)) / (fitto * 0.26), u * LUNGA * 1.75)
					_punta(a, q, n, Color(lerpf(0.86, 1.0, smoothstep(-0.9, 0.3, g)), 1.0 if parte == 0 else 0.0, 0.5 * pow(maxf(g, 0.0), 16.0), 1.0), uv, 0, N, u, smoothstep(0.45, 0.70, u))
			_rete(a, da, GIRI + 1, col, true)
		for i in range(spine):
			var u := lerpf(0.30, 0.90, float(i) / float(maxi(1, spine - 1)))
			var rr := Serpe._raggio(u) * float(forma[0])
			var z := u * LUNGA
			var h := (0.030 + 0.040 * sin(PI * (u - 0.26) / 0.68)) * (1.0 if i % 2 == 0 else 0.62)
			var base := Vector3(0.006 * (1 if i % 2 == 0 else -1), rr * alto * 1.04, z)
			var su := base + Vector3(0, h, -h * 1.3)
			var giro := [base + Vector3(0, -0.004, 0.030), base + Vector3(0.012, -0.012, -0.014), base + Vector3(-0.012, -0.012, -0.014)]
			for f in range(3):
				var v0: Vector3 = giro[f]
				var v1: Vector3 = giro[(f + 1) % 3]
				var n := (v1 - v0).cross(su - v0).normalized()
				if n.dot(((v0 + v1) * 0.5 - base) + Vector3(0, 0.02, 0)) < 0.0:
					n = -n
				var da: int = a.p.size()
				# (osso del dorso: la seconda materia qui è il ventre, che è chiaro anche lui)
				for w: Array in [[v0, 0.5], [v1, 0.5], [su, 1.0]]:
					_punta(a, w[0], n, Color(float(w[1]), 0.0, 1.0, 1.0), Vector2(0.01, z), 0, N, u)
				a.i.append_array([da, da + 1, da + 2, da, da + 2, da + 1])
		Mostri._mesh[k + ":corpo"] = _chiudi(a)
		return Mostri._mesh[k + ":corpo"]

	## Il cappuccio (cobra, serpente del santuario): una membrana tesa su sette costole per parte, larga sotto la nuca, con gli orli che piegano in avanti e uno smerlo fra una costola e l'altra.
	## Le branchie (Sputabraci, anguilla) sono la stessa cosa raccolta dietro la testa: un ventaglio che si spalanca quando stanno per colpire. Stanno su otto ossa loro, che si allargano di traverso.
	static func _cappuccio(intero: bool) -> ArrayMesh:
		var k := "serpe:cappuccio" if intero else "serpe:branchie"
		if Mostri._mesh.has(k):
			return Mostri._mesh[k]
		var righe := 29 if intero else 17
		var colonne := 17 if intero else 13
		var basso := 0.0 if intero else 0.50
		var a := _vuota()
		var punti: Array = []
		for j in range(righe):
			var x := float(j) / float(righe - 1)
			var v := lerpf(basso, 1.0, x)                         # 0 in basso sul collo … 1 sotto la testa
			var u := lerpf(DA_COLLO, 1.0, v)
			var w := 0.09 + 0.44 * pow(sin(PI * pow(0.015 + 0.95 * x, 1.7)), 0.75) if intero else 0.07 + 0.27 * pow(sin(PI * (0.03 + 0.84 * x)), 0.8)
			for c in range(colonne):
				var s := lerpf(-1.0, 1.0, float(c) / float(colonne - 1))
				var m := absf(s)
				var costa := 0.5 + 0.5 * cos((x * (7.0 if intero else 4.0) - m * (0.9 if intero else 0.0)) * TAU)
				var largo := s * w * (1.0 - (0.16 if intero else 0.30) * (1.0 - costa) * m * m)
				var z := u * LUNGA + (0.10 if intero else -0.20) * m * m
				var y := 0.055 - (0.34 if intero else 0.16) * w * m * m + 0.016 * costa * smoothstep(0.15, 0.4, m)
				punti.append([Vector3(largo, y, z), costa, m, v])
		for j in range(righe):
			for c in range(colonne):
				var q: Array = punti[j * colonne + c]
				var dx: Vector3 = punti[j * colonne + mini(c + 1, colonne - 1)][0] - punti[j * colonne + maxi(c - 1, 0)][0]
				var dz: Vector3 = punti[mini(j + 1, righe - 1) * colonne + c][0] - punti[maxi(j - 1, 0) * colonne + c][0]
				var costa: float = q[1]
				var m: float = q[2]
				_punta(a, q[0], -dz.cross(dx).normalized(), Color(lerpf(0.50, 1.0, costa), 0.0 if costa > 0.90 and m > 0.22 else 1.0, 0.3 * costa, 1.0), Vector2(float(c) / float(colonne - 1), m), N, M, q[3], 1.0)
		_rete(a, 0, righe, colonne)
		Mostri._mesh[k] = _chiudi(a)
		return Mostri._mesh[k]

	## La pinna della Serpe del Lago: una vela lacera lungo la schiena, e in coda una sopra e una sotto.
	static func _pinna(k: String, forma: Array, alta: float) -> ArrayMesh:
		if Mostri._mesh.has(k + ":pinna"):
			return Mostri._mesh[k + ":pinna"]
		const PASSI := 46
		var a := _vuota()
		for verso in [1.0, -1.0]:
			var da: int = a.p.size()
			var fino := 0.90 if verso > 0.0 else 0.30
			for j in range(PASSI + 1):
				var u := lerpf(0.004, fino, float(j) / float(PASSI))
				var rr := Serpe._raggio(u) * float(forma[0]) * float(forma[2])
				var raggio := 0.5 + 0.5 * cos(float(j) * PI * 0.5)
				var h := alta * (0.50 + 0.50 * smoothstep(0.34, 0.10, u) + 0.25 * sin(u * 17.0)) * (1.0 - 0.75 * smoothstep(0.70, 0.92, u)) * (0.84 + 0.16 * raggio) * smoothstep(-0.02, 0.05, u)
				h *= 1.0 if verso > 0.0 else 0.8 * smoothstep(0.30, 0.18, u)
				for c in range(3):
					var s := float(c) * 0.5
					var q := Vector3(0.012 * sin(u * 70.0) * s, verso * (rr * 0.82 + h * s), u * LUNGA - h * 0.55 * s)
					_punta(a, q, Vector3(1, 0, 0), Color(lerpf(0.35, 1.0, raggio), 0.0 if raggio > 0.9 else 1.0, 0.0, 1.0), Vector2(u * 8.0, s), 0, N, u)
			_rete(a, da, PASSI + 1, 3)
		Mostri._mesh[k + ":pinna"] = _chiudi(a)
		return Mostri._mesh[k + ":pinna"]

	# -------------------------------------------------------------- come si muove
	func punta() -> Vector3:
		return perno.transform * (testa.transform * Vector3(0, -0.05, 0.42))

	func a_segno() -> void:
		if sbuffo != null:
			sbuffo.restart()                       # lo Sputabraci sputa in ogni colpo

	## Punto del corpo a `u` (0 coda … 1 testa), in unità della figura.
	func _punto(u: float, d: float) -> Vector3:
		var rr := 0.17
		# arrotolata: una spirale a terra, la testa posata al centro
		var a := u * TAU * 2.2 + fase
		var rad := 0.46 * (1.0 - u * 0.85) + 0.06
		var rotolo := Vector3(cos(a) * rad, rr * 0.85 + u * u * 0.34, sin(a) * rad)
		# in caccia: la coda striscia a onde, il davanti si alza
		var ug := 0.6
		var p := Vector3.ZERO
		if u < ug:
			var k := 1.0 - u / ug
			p = Vector3(0.3 * sin(u * 10.0 - onda) * (0.35 + 0.65 * k), rr, -(ug - u) * LUNGA * 0.82)
		else:
			var v := (u - ug) / (1.0 - ug)
			var su := Famiglie._morbido(v)
			var molle := (0.05 if apre > 0.8 else 0.17) * (1.0 - 0.8 * affondo)            # chi ha il cappuccio sta dritto, gli altri dondolano a S
			p = Vector3(0.1 * sin(t * 1.4 + fase) * v + 0.3 * sin(ug * 10.0 - onda) * 0.35 * (1.0 - v) + molle * sin(v * TAU + 0.5 * sin(t * 0.9 + fase)) * smoothstep(0.0, 0.3, v) * smoothstep(1.0, 0.8, v),
				rr + 1.3 * su,
				0.62 * sin(v * PI) * (1.0 - v) + 0.20 * smoothstep(0.72, 1.0, v))
			# i gesti spostano la testa (v = 1) e il collo la segue: raccolto a S mentre si carica, teso come una corda nel colpo
			var piega := sin(v * PI)
			p += Vector3(0.3 * urto_lato * v, 0.0, -0.75 * v) * urto + Vector3(0.0, -0.1, 0.16) * piega * urto      # colpita: il collo cede
			match gesto:
				"attacco":
					# il morso: la testa si tira indietro e in alto, poi scatta dritta e in basso
					p += Vector3(0.0, 0.24 * v, -0.62 * v) * carica + Vector3(0.0, -0.05, 0.3) * piega * carica
					p += Vector3(0.0, -0.72 * v, (1.0 if gola != null else 1.55) * v * v) * affondo + Vector3(0.0, 0.0, -0.3) * piega * affondo
				"attacco_2":
					# il morso di traverso: la testa si porta di lato, da lì taglia davanti a sé
					p += Vector3(-0.85 * v, 0.05 * v, -0.3 * v) * carica + Vector3(0.25, 0.0, 0.2) * piega * carica
					p += Vector3(0.38 * v, -0.55 * v, (0.95 if gola != null else 1.4) * v * v) * affondo + Vector3(-0.2, 0.0, -0.25) * piega * affondo
				"lancio":
					# si drizza più che può e dondola sempre più largo, a incantare; poi la testa si abbatte in avanti
					var q := _attesa()
					p += Vector3((0.1 + 0.2 * q) * sin(t * 4.2) * v, (0.25 + 0.4 * q) * v, -0.5 * v) * carica + Vector3(0.0, 0.0, 0.26) * piega * carica
					p += Vector3(0.0, -0.78 * v, 1.2 * v * v) * affondo + Vector3(0.0, 0.0, -0.25) * piega * affondo
		return rotolo.lerp(p, d)

	## Muore: un guizzo indietro, poi il collo cede dalla base e la testa si abbatte per ultima; la coda ha ancora un fremito.
	func _abbattuta(q: Vector3, u: float, rr: float) -> Vector3:
		var x := fine * 1.2
		var v := maxf(0.0, (u - 0.6) / 0.4)
		q += Vector3(0.2 * urto_lato, 0.12, -0.5) * v * sin(PI * clampf(x / 0.34, 0.0, 1.0))
		var piatto := Vector3(0.22 * sin(u * 7.0 + fase) + 0.4 * urto_lato * v * v, rr * 0.75, (u - 0.75) * LUNGA * 0.8)
		var fremito := 0.09 * sin(x * 24.0 - u * 9.0) * (1.0 - u) * exp(-2.6 * x) * smoothstep(0.0, 0.1, x)
		return q.lerp(piatto, Mostri.caduta(maxf(0.0, x - 0.1 - 0.16 * v), 0.42, 0.06)) + Vector3(fremito, 0.0, 0.0)

	func _disponi(dt: float) -> void:
		var d := Famiglie._morbido(desta)
		onda += dt * (2.0 + vel * 2.2) * (1.0 - fine)
		var punti: Array[Vector3] = []
		for i in range(N):
			var u := float(i) / float(N - 1)
			var q := _punto(u, d)
			punti.append(_abbattuta(q, u, raggi[i]) if morto else q)
		var ultimo := punti[N - 1]
		# la testa guarda lungo il collo (da arrotolata: in avanti, posata)
		var dir := (ultimo - punti[N - 2])
		dir.y = lerpf(0.0, dir.y * 0.25 - 0.3 * affondo, d)
		if dir.length() < 0.001:
			dir = Vector3(0, 0, 1)
		# mentre si carica la testa resta puntata sul bersaglio: è il collo che si muove
		var mira := Vector3((0.5 * carica - 0.3 * affondo) if gesto == "attacco_2" else 0.0, -0.1 - 0.22 * carica - 0.42 * affondo, 1.0)
		var avanti := dir.normalized().lerp(mira.normalized(), (0.65 + 0.25 * sale * (1.0 - torna)) * d).normalized()
		# il collo entra nella nuca piegandosi verso dove guarda la testa
		punti[N - 1] = ultimo + avanti * 0.05
		punti[N - 2] += avanti * 0.012
		# ogni osso guarda al prossimo; il dorso si porta dietro da quello prima, così il tubo non si torce: drizzandosi il ventre viene sul davanti
		var su := Vector3.UP
		for i in range(N):
			var tg := punti[mini(i + 1, N - 1)] - punti[maxi(i - 1, 0)]
			tg = tg.normalized() if tg.length() > 0.0005 else Vector3.BACK
			su -= tg * su.dot(tg)
			su = su.normalized() if su.length() > 0.02 else (Vector3.UP if absf(tg.y) < 0.9 else Vector3.FORWARD)
			var q := Transform3D(Basis(su.cross(tg), su, tg), punti[i])
			_quadri[i] = q
			spina.set_bone_pose(i, q)
		if tela != null:
			# il cappuccio si apre di traverso, e quando muore si affloscia
			var largo := d * (1.0 + (0.32 if gesto == "lancio" else 0.16) * carica + 0.035 * sin(t * 2.0 + fase)) * (1.0 - smoothstep(0.25, 0.6, fine)) * (1.0 if apre > 0.8 else 0.55 + 0.5 * carica)
			for j in range(M):
				var f := Serpe._quale(N + j) * float(N - 1)
				var i := mini(int(f), N - 2)
				var q := _quadri[i].interpolate_with(_quadri[i + 1], f - i)
				q.basis = q.basis * Basis.from_scale(Vector3(maxf(0.14, largo), 1.0, 1.0))
				spina.set_bone_pose(N + j, q)
		testa.position = ultimo + avanti * 0.08
		testa.basis = Basis.looking_at(-avanti, Vector3.UP)
		lingua.visible = not morto and sin(t * 5.0 + fase) > 0.55
		lingua.scale.z = 0.6 + 0.4 * sin(t * 31.0)
		# la bocca si apre mentre si carica, è spalancata nello scatto e si chiude di netto sul morso (chi sputa la tiene aperta un momento)
		var chiude := smoothstep(0.02, 0.09, g - g_segno) if gola == null and gesto != "lancio" else smoothstep(0.2, 0.4, g - g_segno)
		var bocca := maxf(0.4 * carica, scatto * (1.0 - chiude)) if in_gesto else 0.0
		bocca = lerpf(0.06, 1.0, bocca) * d
		mascella.rotation.x = 1.0 * bocca
		testa.basis = testa.basis * Basis(Vector3.RIGHT, -0.34 * bocca)
		# chi dorme tiene gli occhi bassi: si accendono quando si drizza
		var lume := snappedf(0.12 + 0.88 * d, 0.05) * (1.0 - snappedf(fine, 0.1))
		if lume != _lume:
			_lume = lume
			CreatureAntiche.imposta(testa, "desta", lume)
			for c: Array in addosso:
				CreatureAntiche.imposta(c[0], "desta", lume)
		if gola != null:
			gola.scale = Vector3.ONE * (0.6 + 0.9 * carica * (1.0 if gesto == "lancio" else 0.6))
		for c: Array in addosso:
			var n: Node3D = c[0]
			var q := _quadri[int(c[1])]
			if float(c[2]) > 0.0:
				# il disco del cobra: sul davanti della membrana, a guardare chi gli sta di fronte
				n.transform = Transform3D(Basis(q.basis.z.cross(-q.basis.y), q.basis.z, -q.basis.y), q.origin - q.basis.y * float(c[2]))
			elif int(c[1]) == 0:
				n.transform = q * Transform3D(Basis(Vector3.UP, sin(t * 46.0) * 0.22 * d * (0.35 + carica)), Vector3.ZERO)
			else:
				n.transform = q

	func anima(dt: float) -> void:
		_disponi(dt)
		perno.position = Vector3(0, 0, -urto * 0.12 * scala)
		perno.rotation.z = urto * 0.08 * urto_lato
