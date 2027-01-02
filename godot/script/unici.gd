class_name Unici
extends RefCounted
## Le figure degli otto pezzi unici degli Esattori (shared/unici.js): tre copricapi e un'arma per ogni tipo. Le forme sono quelle dei tre colossi, alleggerite
## (tools/effetti/unici.py → modelli/unici.glb), coi loro stessi materiali: chi li porta si riconosce da lontano.
## Per chi costruisce le armi un pezzo unico è il **quinto grado** (`grado`): ce n'è uno solo per tipo, perciò basta il numero (Forme.spada(a, 5) e così via).

const UNICO := 5
const MASCHERE := {"okina": 0.0, "hannya": 1.0, "fanciulla": 2.0, "tengu": 3.0, "spettro": 4.0}
const ROSSO := Color(0.30, 0.016, 0.014)
const OTTONE := Color(0.50, 0.33, 0.12)
const INCHIOSTRO := Color(0.42, 1.0, 0.52)            # la luce di Nanashi
const BRACE := Color(1.0, 0.50, 0.18)                 # quella di Kotoba

static var _forme: Dictionary = {}
static var _mat: Dictionary = {}


## Il grado di un'arma per chi la costruisce: 1-4, o 5 se è unica.
static func grado(it: Dictionary) -> int:
	return UNICO if it.get("unico", false) else clampi(int(it.get("tier", 1)), 1, 4)


static func forma(nome: String) -> Mesh:
	if _forme.is_empty():
		var s: Node = (load("res://modelli/unici.glb") as PackedScene).instantiate()
		for mi: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
			_forme[String(mi.name)] = mi.mesh
		s.free()
	return _forme.get(nome)


static func _F() -> GDScript:
	return load("res://script/forme_armi.gd")


## Un materiale degli Esattori (esa_*.gdshader), uno per tutti quelli che lo usano.
static func _esa(chiave: String, shader: String, valori: Dictionary) -> ShaderMaterial:
	if not _mat.has(chiave):
		var m := ShaderMaterial.new()
		m.shader = load("res://shader/%s.gdshader" % shader)
		m.set_shader_parameter("comparsa", 1.0)
		m.set_shader_parameter("quadro", 0.05)
		for k in valori:
			m.set_shader_parameter(k, valori[k])
		_mat[chiave] = m
	return _mat[chiave]


## Il ferro di un'arma unica: arma.gdshader coi colori suoi.
static func _ferro(chiave: String, parte: int, tinta: Color, lume: Color, motivo: int, tratto := Vector2(0.1, 1.0), largo := 0.12, ruvido := 0.36) -> ShaderMaterial:
	if not _mat.has(chiave):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shader/arma.gdshader")
		m.set_shader_parameter("tinta", tinta)
		m.set_shader_parameter("ruvido", ruvido)
		m.set_shader_parameter("metallo", 0.0 if parte == 2 else 0.5)
		m.set_shader_parameter("parte", parte)
		m.set_shader_parameter("motivo", motivo)
		m.set_shader_parameter("segni", 1.0)
		m.set_shader_parameter("scuro", lume.darkened(0.90))
		m.set_shader_parameter("lume", lume)
		m.set_shader_parameter("tratto", tratto)
		m.set_shader_parameter("largo", largo)
		_mat[chiave] = m
	return _mat[chiave]


## accese: per le facce che volano (gli effetti): al buio devono vedersi da sole.
static func _trucco(accese := false) -> ShaderMaterial:
	return _esa("trucco%d" % int(accese), "esa_materia", {"tipo": 1, "a_tanti": true, "colore": Color(0.60, 0.55, 0.47), "colore_b": Color(0.36, 0.020, 0.016), "oro": Color(0.46, 0.30, 0.11), "terzo": Color(0.012, 0.010, 0.012),
			"acceso": Color(1.0, 0.36, 0.08), "forza": 0.8, "dentro": 0.0, "bordo_col": Color(1.0, 0.45, 0.25), "bordo": 0.75 if accese else 0.22, "misura": 1.0, "chiaro": 0.55 if accese else 0.10, "quadro": 0.032})


static func _bronzo() -> ShaderMaterial:
	return _esa("bronzo", "esa_materia", {"tipo": 3, "chiaro": 0.10, "quadro": 0.30, "colore": Color(0.250, 0.165, 0.082), "colore_b": Color(0.085, 0.145, 0.108), "oro": Color(0.62, 0.41, 0.16), "acceso": BRACE, "forza": 1.3,
			"bordo_col": Color(1.0, 0.72, 0.42), "bordo": 0.35, "grana": 0.7})


static func _paglia() -> ShaderMaterial:
	return _esa("paglia", "esa_materia", {"tipo": 7, "chiaro": 0.08, "quadro": 0.25, "colore": Color(0.420, 0.315, 0.165), "colore_b": Color(0.190, 0.135, 0.070), "oro": Color(0.32, 0.018, 0.014), "bordo_col": Color(1.0, 0.7, 0.4), "bordo": 0.25,
			"misura": 1.5, "grana": 0.6})


static func _lacca() -> ShaderMaterial:
	return _esa("lacca", "esa_materia", {"tipo": 0, "quadro": 0.035, "colore": Color(0.022, 0.018, 0.020), "colore_b": Color(0.060, 0.032, 0.022), "oro": OTTONE, "terzo": ROSSO, "bordo_col": Color(0.45, 0.85, 0.60), "bordo": 0.20, "grana": 2.2, "chiaro": 0.05})


static func _tavole(forza := 1.4) -> ShaderMaterial:
	return _esa("tavole%.1f" % forza, "esa_tavolette", {"acceso": INCHIOSTRO, "forza": forza, "mosso": 1.0, "colore": Color(0.46, 0.35, 0.21)})


static func seta(chiave := "seta", tinta := Color(0.33, 0.014, 0.012), disegno := Color(0.115, 0.006, 0.008), broccato := Vector2(12, 5), telo := Vector2(1.6, 0.8), vento := 0.05) -> ShaderMaterial:
	return _esa(chiave, "esa_materia", {"tipo": 2, "quadro": 0.018, "colore": tinta, "colore_b": disegno, "oro": OTTONE, "acceso": Color(1.0, 0.34, 0.08), "forza": 0.7, "vento": vento, "ritmo": 1.3, "broccato": broccato, "telo": telo,
			"bordo_col": Color(1.0, 0.42, 0.26), "bordo": 0.18, "chiaro": 0.05})


static func pezzo(nome: String, m: Material, gen: Node3D, pos := Vector3.ZERO, rot := Vector3.ZERO, scala := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = forma(nome)
	mi.material_override = m
	mi.position = pos
	mi.rotation = rot
	mi.scale = scala
	gen.add_child(mi)
	return mi


## Le facce, tutte dello stesso tipo, in un disegno solo. posti: Transform3D; chiaro: 0,5 com'è, di più più pallida.
static func facce(dove: Node3D, quale: String, posti: Array, chiaro := 0.75, accese := false) -> MultiMeshInstance3D:
	var numeri: Array = []
	for i in posti.size():
		numeri.append(Color(0.13 + 0.31 * i, MASCHERE[quale], chiaro, 0.2 * i))
	return SaleEsattori.tante(dove, forma("maschera_" + quale), _trucco(accese), posti, numeri)


static func tavolette(dove: Node3D, posti: Array, accesa := -1, forza := 1.4) -> MultiMeshInstance3D:
	var numeri: Array = []
	for i in posti.size():
		numeri.append(Color(fposmod(0.17 + 0.377 * i, 1.0) * 0.8, 0.95 if i == accesa else 0.3, float(i) / posti.size(), 0.0))
	return SaleEsattori.tante(dove, forma("tavoletta"), _tavole(forza), posti, numeri)


static func _t(pos: Vector3, scala: float, rot := Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_euler(rot).scaled(Vector3.ONE * scala), pos)


# ================================================================== I COPRICAPI
## Mette in testa a `p` il copricapo unico. Prima di Entita.figura_giocatore bisogna sapere quanto nasconde: `copre`.
static func capo(p: Personaggio, id: String) -> void:
	var q := _testa(p)
	if q == null:
		return
	match id:
		"volto_omote": _volto(q)
		"velo_nanashi": _velo(q)
		"campana_kotoba":
			_campana(q)
			if p.modello == "base_donna":                    # la nuca del corpo di donna sta più indietro: usciva dal bronzo
				q.transform = q.transform * Transform3D(Basis.from_scale(Vector3(1.10, 1.06, 1.16)), Vector3(0, 0.0, -0.020))


## 0: si vedono i capelli e la faccia · 1: solo i capelli · 2: niente (i capelli si tolgono)
static func copre(id: String) -> int:
	return {"volto_omote": 1, "campana_kotoba": 2}.get(id, 0)


## Lo stesso copricapo senza nessuno sotto, per terra e nei ritratti: appoggiato sull'origine. Rende quanto è alto.
static func posato(id: String, dove: Node3D) -> float:
	var q := Node3D.new()
	dove.add_child(q)
	match id:
		"volto_omote":
			_volto(q)
			q.position = Vector3(0, 0.19, 0)
			q.rotation.x = -0.25
			return 0.42
		"velo_nanashi":
			_velo(q)
			q.position = Vector3(0, 0.12, 0)
			return 0.34
		"campana_kotoba":
			_campana(q)
			q.position = Vector3(0, 0.175, 0)
			return 0.46
	return 0.3


## Un nodo che segue la testa, con l'origine nel mezzo del cranio, dritto come la figura a riposo (+z davanti) e largo quanto la sua testa.
static func _testa(p: Personaggio) -> Node3D:
	var su := Capi._su(p, "head")
	if su.is_empty():
		return null
	var riposo: Transform3D = su[1]
	var n := Node3D.new()
	(su[0] as Node3D).add_child(n)
	n.transform = riposo.affine_inverse() * Transform3D(Basis.IDENTITY, riposo.origin + Vector3(0, 0.105, 0.025))
	return n


static func _volto(q: Node3D) -> void:
	# davanti la Hannya, la più vecchia; dietro, sul filo rosso, quelle che non ha restituito: guardano chi gli sta alle spalle
	facce(q, "hannya", [_t(Vector3(0, -0.005, 0.070), 0.275, Vector3(-0.06, 0, 0))], 0.85)
	facce(q, "okina", [_t(Vector3(0.150, -0.005, -0.140), 0.215, Vector3(0.10, PI - 0.70, -0.20))], 0.9)
	facce(q, "fanciulla", [_t(Vector3(-0.150, -0.010, -0.140), 0.215, Vector3(0.10, PI + 0.70, 0.20))], 1.0)
	facce(q, "tengu", [_t(Vector3(0, 0.115, -0.165), 0.215, Vector3(0.30, PI, 0))], 0.9)
	var F := _F()
	var filo: Material = F.opaco(Color(0.42, 0.020, 0.018), 0.85)
	var giro: Array = []
	var rag: Array = []
	for i in range(25):
		var a := TAU * i / 24.0
		giro.append(Vector3(sin(a) * 0.112, 0.035 + 0.022 * cos(a), cos(a) * 0.128 - 0.012))
		rag.append(0.0065)
	F.tubo(giro, rag, filo, q, 5)
	for s: float in [-1.0, 1.0]:                             # i capi del nodo, lunghi, che ricadono sulla schiena
		F.tubo([Vector3(s * 0.012, 0.030, -0.140), Vector3(s * 0.045, -0.06, -0.175), Vector3(s * 0.035, -0.20, -0.165), Vector3(s * 0.060, -0.33, -0.170)], [0.007, 0.006, 0.006, 0.010], filo, q, 5)


static func _velo(q: Node3D) -> void:
	var f := Node3D.new()
	q.add_child(f)
	f.position = Vector3(0, 0.075, -0.012)
	f.rotation.x = 0.10                                     # calcato sugli occhi
	pezzo("falda", _lacca(), f, Vector3.ZERO, Vector3.ZERO, Vector3(0.40, 0.34, 0.40))
	# le tavolette attorno alla falda, tranne davanti agli occhi; la sua è quella accesa, e vuota
	var posti: Array = []
	for i in range(11):
		var a := lerpf(0.62, TAU - 0.62, i / 10.0)
		var alta := 0.150 + 0.030 * fposmod(i * 0.618, 1.0)
		posti.append(Transform3D(Basis(Vector3.UP, a).scaled(Vector3(0.20, alta, 0.20)), Vector3(sin(a) * 0.375, 0.022, cos(a) * 0.375)))
	tavolette(f, posti, 5)
	# un velo nero dietro la nuca
	pezzo("tenda", seta("velo", Color(0.016, 0.020, 0.017), Color(0.022, 0.030, 0.024), Vector2(8, 10), Vector2(0.6, 0.6), 0.03), f, Vector3(0, 0.03, -0.20), Vector3(0.10, PI, 0), Vector3(0.36, 0.40, 1.0))


static func _campana(q: Node3D) -> void:
	var k := Vector3(0.0350, 0.0300, 0.0370)
	var giu := Vector3(0, -0.175, 0.004)
	pezzo("kotoba_campana", _bronzo(), q, giu, Vector3.ZERO, k)
	pezzo("corda_sacra", _paglia(), q, giu, Vector3.ZERO, k)
	for s: float in [-1.0, 1.0]:
		pezzo("campanella", _bronzo(), q, Vector3(s * 0.225, -0.045, 0.0), Vector3(0, 0, s * 0.08), Vector3.ONE * 0.038)


# ================================================================== LE ARMI
static func spada(a: Node3D) -> void:
	_F()._forgia("unica_spada", a, func(n: Node3D) -> Variant:
		var F := _F()
		var yg := 0.085
		var coda := -0.34
		var fascia: Material = F.fascia(Color(0.33, 0.060, 0.040), true)
		F.cil(0.027, 0.030, yg - coda, Vector3(0, (yg + coda) * 0.5, 0), fascia, n, Vector3.ZERO, 8)
		F._ghiere(coda, yg, 0.030, _ferro("spada_ghiere", 0, OTTONE, BRACE, 1), n)
		# la guardia è la campana, rovesciata: la lama le esce di bocca, com'è giusto per un battaglio
		var k := 0.0205
		var bocca := yg - 0.015 + 14.67 * k
		pezzo("kotoba_campana", _bronzo(), n, Vector3(0, bocca, 0), Vector3(PI, 0, 0), Vector3(k, k, k * 0.82))
		pezzo("corda_sacra", _paglia(), n, Vector3(0, bocca, 0), Vector3(PI, 0, 0), Vector3(k, k, k * 0.82))
		var lama := _ferro("spada_lama", 1, Color(0.47, 0.34, 0.19), BRACE, 1, Vector2(0.42, 1.42), 0.19)
		F.lama(F.profilo(yg + 0.05, 1.50, 0.075, 0.215, 0.0, 0.021, 0.16), lama, n)
		# il battente: la noce di bronzo con cui picchiava
		var noce := _ferro("spada_noce", 0, Color(0.36, 0.25, 0.13), BRACE, 1)
		F.sfera(0.115, Vector3(0, 1.235, 0), noce, n, Vector3(1.0, 0.82, 0.40), 14)
		F.anello(0.105, 0.013, noce, n, Vector3(0, 1.235, 0), Vector3(PI / 2.0, 0, 0), 20)
		pezzo("campanella", _bronzo(), n, Vector3(0, coda - 0.005, 0), Vector3.ZERO, Vector3.ONE * 0.052)
		n.set_meta("lama", [Vector3(0, yg + 0.32, 0), Vector3(0, yg + 1.52, 0)])
		n.set_meta("largo", 0.74)
		return null)


## lato: +1 la mano destra, il pugnale che ride; -1 la sinistra, quello che piange.
static func pugnale(a: Node3D, lato: float) -> void:
	var ride := lato >= 0.0
	_F()._forgia("unica_pugnale%d" % int(ride), a, func(n: Node3D) -> Variant:
		var F := _F()
		var yg := 0.07
		var coda := -0.115
		var lume := Color(1.0, 0.66, 0.20) if ride else Color(1.0, 0.14, 0.20)
		var ferro := _ferro("pugnale_f%d" % int(ride), 1, Color(0.70, 0.58, 0.36) if ride else Color(0.24, 0.22, 0.30), lume, 2, Vector2(0.10, 0.52), 0.10)
		var orlo := _ferro("pugnale_o%d" % int(ride), 0, Color(0.50, 0.34, 0.13) if ride else Color(0.17, 0.15, 0.19), lume, 2)
		F.cil(0.021, 0.022, yg - coda, Vector3(0, (yg + coda) * 0.5, 0), F.fascia(Color(0.40, 0.045, 0.038), true), n, Vector3.ZERO, 8)
		F._ghiere(coda, yg, 0.022, orlo, n)
		var st: Array = F.falce_curva(Vector2(0.0, yg + 0.02), Vector2(0.075, yg + 0.26), Vector2(0.060, yg + 0.52), Vector2(-0.13, yg + 0.72), 0.120, 0.013, 0 if ride else 5, 0.034)
		for r in st:
			var w: float = r[1]
			r[1] = r[2]
			r[2] = w
		F.lama_curva(st, ferro, n)
		for s: float in [-1.0, 1.0]:                             # le corna della guardia: in su se ride, in giù se piange
			F._spunzone(Vector3(0, yg + 0.01, 0), Vector3(s * 0.145, yg + (0.085 if ride else -0.075), 0), 0.020, orlo, n, Vector3(s * 0.03, -0.03 if ride else 0.03, 0))
			F.tubo([Vector3(0, coda, 0), Vector3(s * 0.020, coda - 0.07, 0.008), Vector3(s * 0.012, coda - 0.17, 0)], [0.006, 0.0055, 0.009], F.fascia(Color(0.42, 0.040, 0.034)), n, 5)
		n.set_meta("lama", [Vector3(0, yg + 0.10, 0), Vector3(-0.13, yg + 0.72, 0)])
		n.set_meta("largo", 0.32)
		return null)
	# la faccia, una per lato della guardia
	facce(a, "okina" if ride else "spettro", [_t(Vector3(0, 0.105, 0.012), 0.165), _t(Vector3(0, 0.105, -0.012), 0.165, Vector3(0, PI, 0))], 0.95)


static func arco(a: Node3D) -> Array:
	var punte: Array = _F()._forgia("unica_arco", a, func(n: Node3D) -> Variant:
		var F := _F()
		var nero := _ferro("arco_legno", 2, Color(0.115, 0.075, 0.055), INCHIOSTRO, 3, Vector2(0.05, 0.80))
		var ottone := _ferro("arco_ottone", 0, Color(0.50, 0.34, 0.14), INCHIOSTRO, 3)
		var setole := _esa("setole", "esa_materia", {"tipo": 7, "quadro": 0.02, "colore": Color(0.030, 0.032, 0.030), "colore_b": Color(0.010, 0.012, 0.011), "bordo_col": INCHIOSTRO, "bordo": 0.55, "misura": 3.0, "grana": 1.0, "chiaro": 0.05})
		var L := 1.02
		var tips: Array = []
		for s: float in [1.0, -1.0]:
			var pts: Array = []
			var rag: Array = []
			for i in range(13):
				var t := i / 12.0
				pts.append(Vector3(0, s * (0.07 + (L - 0.07) * t), -0.36 * pow(t, 2.1) + 0.12 * pow(smoothstep(0.66, 1.0, t), 1.5)))
				rag.append(lerpf(0.036, 0.017, t))
			F.tubo(pts, rag, nero, n, 8)
			for i: int in [2, 5, 8]:
				F.cil(float(rag[i]) * 1.35, float(rag[i]) * 1.35, 0.022, pts[i], ottone, n, Vector3(-s * 0.55 * i / 12.0 * 2.0, 0, 0), 10)
			var tip: Vector3 = pts[12]
			tips.append(tip)
			# in fondo al flettente la punta del pennello: la ghiera d'ottone e le setole gonfie d'inchiostro
			var via := ((pts[12] as Vector3) - (pts[10] as Vector3)).normalized()
			F.tubo([tip - via * 0.02, tip + via * 0.055], [0.030, 0.040], ottone, n, 10)
			var piega := Vector3(0, 0, 0.06)
			F.tubo([tip + via * 0.05, tip + via * 0.12 + piega * 0.1, tip + via * 0.21 + piega * 0.4, tip + via * 0.30 + piega * 1.0, tip + via * 0.37 + piega * 1.9], [0.040, 0.058, 0.050, 0.026, 0.002], setole, n, 12)
			F.sfera(0.020, tip + via * 0.365 + piega * 1.8, F.tizzone(INCHIOSTRO), n, Vector3.ONE, 8).set_meta("accendi", true)
		F.cil(0.036, 0.036, 0.24, Vector3.ZERO, F.fascia(Color(0.13, 0.12, 0.105)), n, Vector3.ZERO, 8)
		F._ghiere(-0.12, 0.12, 0.037, ottone, n)
		F.scatola(Vector3(0.016, 0.03, 0.03), Vector3(0.027, 0.07, 0.01), ottone, n)          # poggiafrecce
		n.set_meta("lama", [Vector3(0, -L * 0.8, -0.14), Vector3(0, L * 0.8, -0.14)])
		n.set_meta("largo", 0.5)
		return tips)
	# davanti all'impugnatura, legate, le tavolette di chi è già scritto
	tavolette(a, [Transform3D(Basis.from_scale(Vector3(0.24, 0.25, 0.24)), Vector3(0, -0.13, 0.055)), Transform3D(Basis(Vector3.UP, 0.7).scaled(Vector3(0.21, 0.19, 0.21)), Vector3(0.035, -0.15, 0.040)),
			Transform3D(Basis(Vector3.UP, -0.7).scaled(Vector3(0.21, 0.21, 0.21)), Vector3(-0.035, -0.15, 0.040))], 0)
	return punte


static func falce(a: Node3D, base := 1.0) -> void:
	var cima := 1.46
	_F()._forgia("unica_falce %.3f" % base, a, func(n: Node3D) -> Variant:
		var F := _F()
		var rosso := Color(1.0, 0.16, 0.10)
		var asta := _ferro("falce_asta%.2f" % base, 2, Color(0.060, 0.040, 0.045), rosso, 6, Vector2(base + 0.15, base + cima - 0.1))
		var ottone := _ferro("falce_ottone", 0, Color(0.52, 0.35, 0.14), rosso, 6)
		var ferro := _ferro("falce_lama", 1, Color(0.33, 0.29, 0.32), rosso, 6, Vector2(0.12, 1.45), 0.23)
		F._asta(-base + 0.04, cima + 0.10, 0.030, asta, n, 0.0, 1)
		for y: float in [0.0, -0.52]:
			F.cil(0.041, 0.041, 0.22, Vector3(0, y, 0), F.fascia(Color(0.34, 0.050, 0.042)), n, Vector3.ZERO, 8)
		for y: float in [-0.80, -0.30, 0.45, 0.95]:
			F.cil(0.038, 0.038, 0.030, Vector3(0, y, 0), ottone, n, Vector3.ZERO, 10)
		F._spunzone(Vector3(0, -base + 0.10, 0), Vector3(0, -base - 0.16, 0), 0.046, ottone, n)
		var c := Vector2(0, cima)
		F.lama_curva(F.falce_curva(c + Vector2(-0.02, 0.05), c + Vector2(0.42, 0.50), c + Vector2(1.14, 0.42), c + Vector2(1.44, -0.38), 0.24, 0.018, 0, 0.0, 32), ferro, n)
		F.lama_curva(F.falce_curva(c + Vector2(0.0, 0.04), c + Vector2(-0.18, 0.06), c + Vector2(-0.40, 0.18), c + Vector2(-0.42, 0.50), 0.13, 0.014), ferro, n)
		# il regolo del sipario, coi pomi
		F.cil(0.017, 0.017, 1.10, Vector3(0.44, cima - 0.055, 0), ottone, n, Vector3(0, 0, PI / 2.0), 8)
		for x: float in [-0.13, 1.01]:
			F.sfera(0.034, Vector3(x, cima - 0.055, 0), ottone, n, Vector3(0.8, 1, 1), 10)
		for i in range(7):
			F.anello(0.026, 0.006, ottone, n, Vector3(0.16 + 0.125 * i, cima - 0.062, 0), Vector3(0, 0, PI / 2.0), 10)
		n.set_meta("lama", [Vector3(0.05, cima, 0), Vector3(1.26, cima + 0.04, 0)])
		n.set_meta("largo", 1.05)
		return null)
	pezzo("tenda", seta(), a, Vector3(0.535, cima - 0.075, 0), Vector3.ZERO, Vector3(0.84, 0.44, 1.15))
	facce(a, "hannya", [_t(Vector3(0, cima + 0.02, 0.045), 0.30), _t(Vector3(0, cima + 0.02, -0.045), 0.30, Vector3(0, PI, 0))], 0.8)


## Rende il nodo che gira: il nastro di carta scritta che si srotola attorno all'asta.
static func bastone(a: Node3D, base := 1.0) -> Node3D:
	var alt := 2.70
	var cima := alt - base
	_F()._forgia("unica_bastone %.3f" % base, a, func(n: Node3D) -> Variant:
		var F := _F()
		var asta := _ferro("bastone_asta%.2f" % base, 2, Color(0.075, 0.060, 0.050), INCHIOSTRO, 5, Vector2(base + 0.12, alt - 0.16))
		var ottone := _ferro("bastone_ottone", 0, Color(0.50, 0.34, 0.14), INCHIOSTRO, 5)
		var carta: Material = F.opaco(Color(0.62, 0.53, 0.37), 0.9)
		F._asta(-base + 0.05, cima, 0.027, asta, n, 0.0, 1)
		F.cil(0.039, 0.039, 0.24, Vector3.ZERO, F.fascia(Color(0.13, 0.12, 0.105)), n, Vector3.ZERO, 8)
		F._ghiere(-0.12, 0.12, 0.040, ottone, n)
		F._spunzone(Vector3(0, -base + 0.10, 0), Vector3(0, -base - 0.06, 0), 0.042, ottone, n)
		# il rotolo, di traverso in cima: due pomi e la carta avvolta
		var yr := cima + 0.02
		F.cil(0.070, 0.070, 0.44, Vector3(0, yr, 0), carta, n, Vector3(0, 0, PI / 2.0), 16)
		F.cil(0.076, 0.076, 0.05, Vector3(0, yr, 0), F.opaco(ROSSO, 0.8), n, Vector3(0, 0, PI / 2.0), 16)
		F.cil(0.020, 0.020, 0.62, Vector3(0, yr, 0), ottone, n, Vector3(0, 0, PI / 2.0), 8)
		for s: float in [-1.0, 1.0]:
			F.sfera(0.040, Vector3(s * 0.32, yr, 0), ottone, n, Vector3(0.9, 1, 1), 10)
			F.cil(0.062, 0.078, 0.030, Vector3(s * 0.225, yr, 0), ottone, n, Vector3(0, 0, -s * PI / 2.0), 16)
		# il pennello, dritto in cima, bagnato
		pezzo("pennello", _esa("pennello", "esa_materia", {"tipo": 0, "colore": Color(0.300, 0.200, 0.100), "colore_b": Color(0.140, 0.090, 0.050), "oro": OTTONE, "terzo": Color(0.014, 0.016, 0.014), "bordo_col": INCHIOSTRO, "bordo": 0.5}), n,
				Vector3(0, yr + 0.36, 0), Vector3(PI, 0, 0), Vector3.ONE * 0.105)
		F.sfera(0.026, Vector3(0, yr + 0.36 + 3.07 * 0.105, 0), F.tizzone(INCHIOSTRO), n, Vector3(1, 1.5, 1), 8).set_meta("accendi", true)
		n.set_meta("lama", [Vector3(0, cima - 0.05, 0), Vector3(0, cima + 0.62, 0)])
		n.set_meta("largo", 0.6)
		return null)
	tavolette(a, [Transform3D(Basis.from_scale(Vector3(0.26, 0.26, 0.26)), Vector3(0.300, cima - 0.02, 0)), Transform3D(Basis.from_scale(Vector3(0.26, 0.22, 0.26)), Vector3(-0.300, cima - 0.02, 0))], 0)
	# la carta che si srotola: scende girando attorno all'asta, larga una spanna
	var gira := Node3D.new()
	a.add_child(gira)
	var mi := MeshInstance3D.new()
	mi.mesh = _nastro(cima)
	mi.material_override = _esa("rotolo", "esa_rotolo", {"acceso": INCHIOSTRO, "forza": 1.6, "largo": 2.0, "corre": 0.8, "colore": Color(0.62, 0.53, 0.36), "quadro": 0.09})
	mi.scale = Vector3.ONE / CARTA                 # lo shader del rotolo è fatto per nastri larghi due metri
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gira.add_child(mi)
	return gira


const CARTA := 11.0
static func _nastro(cima: float) -> ArrayMesh:
	var chiave := "nastro%.2f" % cima
	if not _forme.has(chiave):
		var punti: Array = []
		var larghi: Array = []
		for i in range(49):
			var t := i / 48.0
			var an := t * TAU * 2.2
			var r := 0.085 + 0.12 * sin(t * PI)
			punti.append(Vector3(sin(an) * r, cima - 0.10 - 0.80 * t, cos(an) * r) * CARTA)
			larghi.append(Vector3(0, 2.0, 0))
		forma("falda")                           # (così `_forme` è già riempito dal file)
		# la striscia degli Esattori ha le normali dalla parte di dentro: lì è tutta luce propria e non si vede, qui la carta restava nera
		var arr := Esattori._striscia(punti, larghi, true).surface_get_arrays(0)
		var nor: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		for i in nor.size():
			nor[i] = -nor[i]
		arr[Mesh.ARRAY_NORMAL] = nor
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		_forme[chiave] = m
	return _forme[chiave]
