class_name Famiglie
extends RefCounted
## Le famiglie nuove delle zone alte: figure senza scheletro, animate da codice come lanterne e ombre (mostri.gd).
## Ognuna ha la sua sagoma e una cosa che la racconta: da ferme sembrano parte del paesaggio, poi si destano.
##   ARMI DEI CADUTI (Altopiano)  lama errante, lancia del caduto, Stendardo dei Caduti (élite): stanno piantate nel
##                                terreno fra le spade spezzate; si sfilano e fluttuano quando qualcuno passa.
##   MICELIO (Selva)              Saltafungo (cappella a punta, storta), Soffiaspore (vescia su un gambo alto),
##                                Patriarca del Micelio (élite: mensola larga con la barba di micelio). Fermi sono
##                                funghi come gli altri della Selva (occhi spenti, lamelle e macchie che di notte
##                                fanno luce); si muovono a saltelli sulle radici. Scuri, con gli occhi a brace:
##                                niente cappelle rosse a pallini bianchi (sono di un altro gioco).
##   SERPI DELLE DUNE (Distesa)   Serpe delle Dune, Sputabraci, Cobra dell'Eclissi (élite): ferme stanno arrotolate
##                                nella sabbia; in caccia strisciano e si drizzano, il cobra apre il cappuccio.
## `desta` (0 addormentata … 1 sveglia) sale quando la figura si muove, colpisce o viene colpita e ricade dopo 5 s.
## Nessuna luce dinamica; mesh e materiali condivisi; il corpo delle serpi è un MultiMesh (un disegno solo).

const Forme := preload("res://script/forme_armi.gd")

const ARMI := {
	"lama_errante": {"forma": "spada", "luce": Color(0.55, 0.8, 1.0)},
	"lancia_errante": {"forma": "lancia", "luce": Color(0.6, 0.95, 0.85)},
	"stendardo_caduti": {"forma": "stendardo", "luce": Color(1.0, 0.4, 0.28), "telo": Color(0.4, 0.06, 0.06)},
}
const FUNGHI := {
	"fungo_saltatore": {"forma": "punta", "cappella": Color(0.09, 0.24, 0.36), "macchie": Color(0.35, 1.0, 0.88), "gambo": Color(0.56, 0.62, 0.6)},
	"fungo_sporifero": {"forma": "alto", "cappella": Color(0.46, 0.5, 0.16), "macchie": Color(0.92, 1.0, 0.4), "gambo": Color(0.64, 0.66, 0.54)},
	"patriarca_micelio": {"forma": "patriarca", "cappella": Color(0.24, 0.12, 0.34), "macchie": Color(1.0, 0.5, 0.9), "gambo": Color(0.6, 0.56, 0.6)},
}
const SERPI := {
	"serpe_dune": {"dorso": Color(0.74, 0.54, 0.3), "fascia": Color(0.4, 0.25, 0.14), "occhi": Color(1.0, 0.8, 0.2), "cappuccio": 0.0},
	"serpe_sputabraci": {"dorso": Color(0.44, 0.15, 0.1), "fascia": Color(0.1, 0.07, 0.07), "occhi": Color(1.0, 0.55, 0.1), "cappuccio": 0.45, "gola": Color(1.0, 0.45, 0.1)},
	# le serpi del Lago del Cielo Capovolto: azzurre e d'argento; quella sacra ha il cappuccio col disco della luna
	"serpe_lago": {"dorso": Color(0.36, 0.72, 0.8), "fascia": Color(0.9, 0.95, 1.0), "occhi": Color(0.6, 1.0, 1.0), "cappuccio": 0.2},
	"serpente_sacro": {"dorso": Color(0.86, 0.92, 1.0), "fascia": Color(0.45, 0.62, 0.95), "occhi": Color(0.5, 0.85, 1.0), "cappuccio": 1.0, "emblema": Color(0.6, 0.9, 1.0)},
	"cobra_eclissi": {"dorso": Color(0.27, 0.2, 0.4), "fascia": Color(0.62, 0.12, 0.14), "occhi": Color(1.0, 0.28, 0.15), "cappuccio": 1.0, "emblema": Color(1.0, 0.42, 0.15)},
}
const MODELLI := {"arma_errante": "lama_errante", "fungo": "fungo_saltatore", "serpe": "serpe_dune"}


static func ha(ty: String, modello: String) -> bool:
	return ARMI.has(ty) or FUNGHI.has(ty) or SERPI.has(ty) or MODELLI.has(modello)


static func crea(ty: String, modello: String, scala: float) -> Personaggio:
	if not (ARMI.has(ty) or FUNGHI.has(ty) or SERPI.has(ty)):
		ty = MODELLI.get(modello, "")
	if ARMI.has(ty):
		return ArmaErrante.crea(ty, ARMI[ty], scala)
	if FUNGHI.has(ty):
		return Fungo.crea(ty, FUNGHI[ty], scala)
	if SERPI.has(ty):
		return Serpe.crea(ty, SERPI[ty], scala)
	return null


## Materiale che fa luce di notte (la cappella dei funghi, le rune): uno per chiave, condiviso.
static func _lume(chiave: String, c: Color, acceso: float, spento: float) -> Material:
	var k := "fam:lume:" + chiave
	if not Mostri._mat.has(k):
		Mostri._mat[k] = Edifici.lume(c, acceso, spento)
	return Mostri._mat[k]


static func _fiamma(chiave: String, c: Color, forza := 1.4) -> Material:
	var k := "fam:fiamma:" + chiave
	if not Mostri._mat.has(k):
		var f := ShaderMaterial.new()
		f.shader = load("res://shader/fiammella.gdshader")
		f.set_shader_parameter("colore", c)
		f.set_shader_parameter("forza", forza)
		Mostri._mat[k] = f
	return Mostri._mat[k]


static func _quadro() -> Mesh:
	if not Mostri._mesh.has("fam:quadro"):
		var q := QuadMesh.new()
		q.size = Vector2(1, 1)
		Mostri._mesh["fam:quadro"] = q
	return Mostri._mesh["fam:quadro"]


static func _morbido(x: float) -> float:
	return x * x * (3.0 - 2.0 * x)


## Sbuffo di particelle a comando (spore, braci): spento finché non lo si fa ripartire con restart().
static func _sbuffo(c: Color, quante: int, raggio: float, su: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = quante
	p.lifetime = 1.6
	p.one_shot = true
	p.explosiveness = 0.85
	p.emitting = false
	p.visibility_aabb = AABB(Vector3(-5, -2, -5), Vector3(10, 8, 10))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = raggio
	pm.direction = Vector3(0, 1, 0.4)
	pm.spread = 70.0
	pm.initial_velocity_min = 0.8
	pm.initial_velocity_max = 2.6
	pm.gravity = Vector3(0, su, 0)
	pm.damping_min = 1.0
	pm.damping_max = 2.0
	var cs := Curve.new()
	cs.add_point(Vector2(0, 0.4))
	cs.add_point(Vector2(0.3, 1.0))
	cs.add_point(Vector2(1, 0))
	var ct := CurveTexture.new()
	ct.curve = cs
	pm.scale_curve = ct
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.16, 0.16)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_color = Color(c.r, c.g, c.b, 0.85)
	m.albedo_texture = Fuoco._disco()
	q.material = m
	p.draw_pass_1 = q
	return p


# ------------------------------------------------------------------ base: figure che dormono e si destano
class Desta:
	extends Mostri.Fluttuante
	var desta := 0.0             # 0 addormentata (parte del paesaggio) … 1 sveglia
	var _sveglia := 0.0          # secondi di veglia rimasti dopo l'ultima mossa
	var soffio := 0.0            # 1 → 0 durante un lancio (spore, sputo)

	func muovi(v: float, dt: float) -> void:
		if v > 0.25 or colpo > 0.0 or urto > 0.0 or soffio > 0.0:
			_sveglia = 5.0
		_sveglia = maxf(0.0, _sveglia - dt)
		desta = move_toward(desta, 1.0 if (_sveglia > 0.0 and not morto) else (desta if morto else 0.0), dt * 2.4)
		soffio = maxf(0.0, soffio - dt / 1.1)
		super.muovi(v, dt)

	func lancia() -> float:
		if not morto:
			soffio = 1.0
			_sveglia = 5.0
		return 0.0


# ------------------------------------------------------------------ Armi dei Caduti
class ArmaErrante:
	extends Desta
	var forma := "spada"
	var arma: Node3D             # l'arma (o l'asta dello stendardo), costruita lungo +y
	var spirito: MeshInstance3D  # la fiammella fredda che la regge
	var presa := Vector3.ZERO    # dove lo spirito tiene l'arma (lungo l'arma, dal suo centro)
	var fiamma_alta := 0.6
	var lame: Array = []         # stendardo: i perni delle tre lame che gli girano attorno
	var fiamme: Array = []       # e le loro fiammelle
	var a_riposo := PI           # angolo dell'arma da sveglia: PI = punta in giù (spada), 0 = punta in su
	var y_piantata := 0.7
	var giro := 0.0

	static func crea(ty: String, r: Dictionary, sc: float) -> Personaggio:
		var p := ArmaErrante.new()
		p.forma = String(r.forma)
		p.scala = sc
		p.perno = Node3D.new()
		p.add_child(p.perno)
		p.arma = Node3D.new()
		p.arma.scale = Vector3.ONE * sc
		p.perno.add_child(p.arma)
		var luce: Color = r.luce
		match p.forma:
			"spada":
				var grado := 1 + (randi() % 2)
				Forme.spada(p.arma, grado)
				p.a_riposo = PI
				p.quota = 1.55 * sc
				p.y_piantata = (0.72 if grado == 1 else 0.84) * sc
				p.altezza = 1.95 * sc
				p._spirito(Vector3(0, -0.02, 0), 0.5, luce)
			"lancia":
				var legno := Forme.opaco(Color(0.2, 0.13, 0.09), 0.7)
				var ferro := Forme.acciaio(Color(0.6, 0.62, 0.66), 0.32)
				Mostri._cil(0.02, 0.024, 2.5, Vector3(0, 0.25, 0), legno, p.arma, Vector3.ZERO, 8)
				var punta := Mostri._cil(0.0, 0.05, 0.4, Vector3(0, 1.7, 0), ferro, p.arma, Vector3.ZERO, 4)
				punta.scale = Vector3(1.0, 1.0, 0.3)
				Mostri._cil(0.032, 0.028, 0.08, Vector3(0, 1.48, 0), ferro, p.arma, Vector3.ZERO, 8)
				var nappa := MeshInstance3D.new()
				nappa.mesh = Mostri._striscia(0.07, 0.34)
				nappa.material_override = Mostri._nastro(Color(0.45, 0.08, 0.07), Color(0.3, 0.05, 0.05), 0.07, 0.0, 0.0, 1.0)
				nappa.position = Vector3(0, 1.45, 0)
				p.arma.add_child(nappa)
				p.a_riposo = 0.0
				p.quota = 1.35 * sc
				p.y_piantata = 0.72 * sc
				p.altezza = 2.9 * sc
				p._spirito(Vector3(0, 0.35, 0), 0.5, luce)
			"stendardo":
				p._stendardo(r, luce)
				p.a_riposo = 0.0
				p.quota = 0.5 * sc
				p.y_piantata = 0.0
				p.altezza = 3.9 * sc
		return p

	## La fiammella fredda: lo spirito che impugna l'arma.
	func _spirito(pos: Vector3, grande: float, c: Color) -> void:
		spirito = MeshInstance3D.new()
		spirito.mesh = Famiglie._quadro()
		spirito.material_override = Famiglie._fiamma(c.to_html(), c, 1.3)
		presa = pos
		fiamma_alta = grande * 1.5
		spirito.scale = Vector3(grande * 0.9, fiamma_alta, 1.0)
		spirito.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		perno.add_child(spirito)

	## Lo Stendardo dei Caduti: asta alta con la traversa, il telo lacero a strisce, la punta di lancia in cima,
	## tre lame che gli girano attorno.
	func _stendardo(r: Dictionary, luce: Color) -> void:
		var legno := Forme.opaco(Color(0.16, 0.1, 0.08), 0.7)
		var ferro := Forme.acciaio(Color(0.5, 0.5, 0.54), 0.35)
		var oro := Forme.acciaio(Color(0.7, 0.52, 0.22), 0.35)
		Mostri._cil(0.04, 0.05, 3.5, Vector3(0, 1.75, 0), legno, arma, Vector3.ZERO, 8)
		Mostri._cil(0.0, 0.07, 0.45, Vector3(0, 3.72, 0), ferro, arma, Vector3.ZERO, 4).scale = Vector3(1.0, 1.0, 0.35)
		Mostri._cil(0.06, 0.05, 0.1, Vector3(0, 3.48, 0), oro, arma, Vector3.ZERO, 8)
		Mostri._cil(0.028, 0.028, 1.5, Vector3(0, 3.25, 0), legno, arma, Vector3(0, 0, PI / 2.0), 6)
		var telo: Color = r.telo
		for i in range(4):
			var st := MeshInstance3D.new()
			var lunga: float = [1.9, 1.3, 2.2, 1.6][i]
			st.mesh = Mostri._striscia(0.34, lunga)
			st.material_override = Mostri._nastro(telo.darkened(0.12 * (i % 2)), Color(0.75, 0.55, 0.2), 0.1, 1.0 if i == 2 else 0.0, 0.0, 1.0)
			st.position = Vector3(-0.54 + i * 0.36, 3.22, 0.02)
			arma.add_child(st)
		# un teschio di ferro sotto la punta (due orbite accese)
		Mostri._sfera(0.13, Vector3(0, 3.36, 0.06), ferro, arma, Vector3(1.0, 1.1, 0.9))
		for sx in [-1.0, 1.0]:
			Mostri._sfera(0.03, Vector3(sx * 0.05, 3.38, 0.16), Forme.luce(luce, 3.0), arma)
		_spirito(Vector3(0, 3.95, 0), 0.75, luce)
		for i in range(3):
			var pr := Node3D.new()
			perno.add_child(pr)
			var l := Node3D.new()
			l.scale = Vector3.ONE * scala * 0.85
			l.rotation.x = PI
			pr.add_child(l)
			Forme.spada(l, 1)
			var sp := MeshInstance3D.new()
			sp.mesh = Famiglie._quadro()
			sp.material_override = Famiglie._fiamma(luce.to_html(), luce, 1.5)
			sp.scale = Vector3(0.4, 0.62, 1.0) * scala
			sp.position = Vector3(0, 0.2 * scala, 0)
			sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			pr.add_child(sp)
			fiamme.append(sp)
			lame.append(pr)

	func anima(dt: float) -> void:
		var d := Famiglie._morbido(desta)
		var su := sin(t * 1.7 + fase) * 0.1 * scala
		var avanti := clampf(vel / 5.0, 0.0, 1.0)
		var s := sin(colpo * PI)                       # il colpo: l'arma si mette di punta e affonda
		var carica := sin(soffio * PI)                 # il lancio: si tira indietro, poi scatta col colpo
		if spirito != null:
			spirito.visible = not morto and d > 0.05
			spirito.scale.y = fiamma_alta * scala * (0.35 + 0.65 * d) * (1.0 + 0.12 * sin(t * 8.0 + fase)) + 0.3 * s
			spirito.position = arma.transform * presa + Vector3(0, spirito.scale.y * 0.32, 0)
		for f2 in fiamme:
			(f2 as MeshInstance3D).visible = not morto and d > 0.05
		if morto:
			# lo spirito la lascia: cade e resta a terra
			var f := fine * fine
			perno.position = Vector3(0, lerpf(perno.position.y, 0.12 * scala, f), 0)
			arma.rotation = Vector3(lerpf(arma.rotation.x, PI * 0.5 - 0.04, f), arma.rotation.y, lerpf(arma.rotation.z, 0.0, f))
			for i in range(lame.size()):
				var pr: Node3D = lame[i]
				pr.position.y = lerpf(pr.position.y, 0.1 * scala, f)
				var lama_n := pr.get_child(0) as Node3D
				lama_n.rotation.x = lerpf(PI, PI * 0.5, f)
			return
		# piantata nel terreno (storta, ferma) → sveglia (fluttua, si inclina in corsa, affonda di punta)
		var punta := clampf(0.55 * avanti + s - 0.35 * carica, -0.4, 1.0)
		if forma == "stendardo":
			punta *= 0.28          # lo stendardo resta quasi dritto: si china appena
		var ang := lerpf(a_riposo, PI * 0.5, punta)
		var storta := 0.2 * sin(fase * 3.0)
		arma.rotation = Vector3(lerpf(a_riposo + storta, ang, d), lerpf(fase, 0.0, d), lerpf(0.14 * cos(fase * 2.0), urto * 0.3 * sin(t * 40.0), d))
		perno.position = Vector3(0, lerpf(y_piantata, quota + su, d), (s * 1.3 - carica * 0.5 - urto * 0.3) * scala * d)
		if forma == "stendardo":
			giro += dt * (0.5 + 1.2 * d + 5.0 * s + 3.0 * carica)
			var r := (1.05 + 0.5 * s + 0.35 * carica) * scala
			for i in range(lame.size()):
				var pr: Node3D = lame[i]
				var a := giro + TAU * float(i) / 3.0
				# da ferme le tre lame stanno piantate attorno all'asta
				pr.position = Vector3(cos(a) * r, lerpf(0.7 * scala, (1.9 + 0.25 * sin(t * 2.0 + i)) * scala, d), sin(a) * r)
				pr.rotation = Vector3(0.0, -a, lerpf(0.15, 0.5 * s + 0.2, d))


# ------------------------------------------------------------------ Micelio
class Fungo:
	extends Desta
	var cap: Node3D              # la cappella (ondeggia in ritardo sul corpo)
	var occhi: Array = []
	var sbuffo: GPUParticles3D
	var salto := 0.0
	var alto_salto := 0.34
	var passo := 6.0             # saltelli al secondo × PI
	var affonda := 0.1

	static func crea(ty: String, r: Dictionary, sc: float) -> Personaggio:
		var p := Fungo.new()
		p.scala = sc
		var forma := String(r.forma)
		p.perno = Node3D.new()
		p.add_child(p.perno)
		var corpo := Node3D.new()
		corpo.scale = Vector3.ONE * sc
		p.perno.add_child(corpo)
		var k := "fam:fungo:" + ty
		if not Mostri._mat.has(k):
			Mostri._mat[k] = Forme.opaco(r.gambo, 0.85)
			Mostri._mat[k + ":cap"] = Forme.opaco(r.cappella, 0.55)
			Mostri._mat[k + ":sotto"] = Forme.opaco((r.gambo as Color).darkened(0.35), 0.9)
			Mostri._mat[k + ":nero"] = Forme.opaco(Color(0.03, 0.02, 0.03), 0.4)
		var gambo: Material = Mostri._mat[k]
		var mcap: Material = Mostri._mat[k + ":cap"]
		var sotto: Material = Mostri._mat[k + ":sotto"]
		var macchie := Famiglie._lume(ty + ":macchie", r.macchie, 2.6, 0.55)
		var lamelle := Famiglie._lume(ty + ":lamelle", (r.macchie as Color).lerp(r.cappella, 0.4), 1.6, 0.0)
		# misure per forma: gambo (raggi, altezza), cappella (raggio, schiacciamento)
		var gh := 0.62
		var gr: Array[float] = [0.2, 0.27]
		var cr := 0.52
		var cs := 0.62
		match forma:
			"alto":
				gh = 1.2
				gr = [0.12, 0.19]
				cr = 0.34
				cs = 0.95
				p.alto_salto = 0.22
				p.passo = 5.0
			"patriarca":
				gh = 0.8
				gr = [0.3, 0.44]
				cr = 0.92
				cs = 0.45
				p.alto_salto = 0.12
				p.passo = 3.4
		p.altezza = (gh + (cr * 1.15 if forma == "punta" else cr * cs * (2.0 if forma == "alto" else 1.0)) + 0.5) * sc
		p.affonda = 0.11 * sc
		# gambo a botte, radici al posto dei piedi, il collare sotto la cappella
		Mostri._cil(gr[0], gr[1], gh, Vector3(0, 0.1 + gh * 0.5, 0), gambo, corpo, Vector3.ZERO, 10)
		Mostri._sfera(gr[1] * 1.02, Vector3(0, 0.13, 0), gambo, corpo, Vector3(1.0, 0.5, 1.0))
		for i in range(5):
			var ar := TAU * float(i) / 5.0 + 0.3
			Mostri._cil(0.0, gr[1] * 0.34, gr[1] * 1.5, Vector3(cos(ar) * gr[1] * 1.15, 0.07, sin(ar) * gr[1] * 1.15), sotto, corpo, Vector3(sin(ar) * 1.25, 0.0, -cos(ar) * 1.25), 5)
		Mostri._cil(gr[0] * 1.5, gr[0] * 1.05, 0.07, Vector3(0, 0.1 + gh * 0.8, 0), sotto, corpo, Vector3.ZERO, 10)
		# occhi: due braci nell'ombra della cappella, con l'arcata storta (spenti quando dorme)
		var y_occhi := 0.1 + gh * 0.56
		var z_occhi := lerpf(gr[1], gr[0], 0.56) * 0.98
		for sx in [-1.0, 1.0]:
			var o := Node3D.new()
			o.position = Vector3(sx * gr[0] * 0.5, y_occhi, z_occhi * 0.93)
			corpo.add_child(o)
			var brace: Color = (r.macchie as Color)
			brace = Color.from_hsv(brace.h, 0.95, 1.0)
			Mostri._sfera(0.055, Vector3.ZERO, Mostri._mat[k + ":nero"], o, Vector3(1.2, 0.8, 0.5))
			Mostri._sfera(0.026, Vector3(0, -0.012, 0.022), Forme.luce(brace, 1.6), o, Vector3(1.5, 0.55, 0.7))
			Forme.scatola(Vector3(0.15, 0.045, 0.05), Vector3(0, 0.045, 0.03), Mostri._mat[k + ":nero"], o, Vector3(0, 0, sx * -0.6))
			p.occhi.append(o)
		# la cappella (ondeggia in ritardo), con le lamelle sotto che fanno luce di notte e le macchie in rilievo
		p.cap = Node3D.new()
		p.cap.position = Vector3(0, 0.1 + gh, 0)
		corpo.add_child(p.cap)
		var alto_cono := cr * 1.15
		match forma:
			"alto":
				# la vescia: una palla porosa col camino da cui soffia
				Mostri._sfera(cr, Vector3(0, cr * 0.55, 0), mcap, p.cap, Vector3(1.0, cs, 1.0))
				Mostri._cil(0.0, 0.1, 0.18, Vector3(0, cr * 0.55 + cr * cs + 0.05, 0), sotto, p.cap, Vector3.ZERO, 6)
			"punta":
				# cappello a cono con la punta piegata e la tesa che ricade
				Mostri._cil(0.07, cr, alto_cono, Vector3(0, alto_cono * 0.5, 0), mcap, p.cap, Vector3.ZERO, 12)
				Mostri._cil(cr, cr * 1.1, 0.07, Vector3(0, -0.02, 0), mcap, p.cap, Vector3.ZERO, 12)
				Mostri._cil(0.0, 0.075, 0.3, Vector3(0.085, alto_cono + 0.1, 0), mcap, p.cap, Vector3(0, 0, -0.75), 6)
				Mostri._cil(cr * 1.0, cr * 1.0, 0.03, Vector3(0, -0.05, 0), lamelle, p.cap, Vector3.ZERO, 12)
			_:
				Mostri._sfera(cr, Vector3.ZERO, mcap, p.cap, Vector3(1.0, cs, 1.0), true)
				Mostri._cil(cr * 0.97, cr * 0.97, 0.03, Vector3(0, -0.01, 0), lamelle, p.cap, Vector3.ZERO, 16)
				Mostri._cil(cr * 0.99, cr * 1.0, 0.05, Vector3(0, 0.02, 0), mcap, p.cap, Vector3.ZERO, 16)
		var n_macchie := 7 if forma != "patriarca" else 11
		for i in range(n_macchie):
			var az := float(i) * 2.4 + 0.5
			var q := Vector3.ZERO
			var nrm := Vector3.UP
			if forma == "punta":
				var f := 0.12 + 0.6 * fposmod(float(i) * 0.618, 1.0)
				var rc := lerpf(cr, 0.07, f)
				q = Vector3(cos(az) * rc, f * alto_cono, sin(az) * rc)
				nrm = Vector3(cos(az) * alto_cono, cr, sin(az) * alto_cono).normalized()
			else:
				var el := 0.3 + 0.95 * fposmod(float(i) * 0.618, 1.0)
				var c0 := Vector3(cos(el) * cos(az), sin(el), cos(el) * sin(az))
				q = Vector3(c0.x * cr, c0.y * cr * cs, c0.z * cr) * 0.985
				if forma == "alto":
					q.y += cr * 0.55
				nrm = Vector3(c0.x, c0.y / cs, c0.z).normalized()
			# la macchia è una lente schiacciata lungo la normale della cappella
			var m := Mostri._sfera(0.05 + 0.04 * fposmod(float(i) * 0.37, 1.0), q, macchie, p.cap)
			m.basis = Basis(Quaternion(Vector3.UP, nrm)) * Basis.from_scale(Vector3(1.0, 0.4, 1.0)) * m.basis
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if forma == "patriarca":
			# il vecchio: funghetti cresciuti sulla cappella, una seconda cupola, la barba di micelio
			Mostri._sfera(cr * 0.5, Vector3(0.1, cr * cs * 0.75, -0.05), mcap, p.cap, Vector3(1.0, 0.7, 1.0), true)
			for q2 in [Vector3(-0.5, 0.28, 0.2), Vector3(0.45, 0.3, -0.35), Vector3(0.1, 0.36, 0.55), Vector3(-0.3, 0.33, -0.5)]:
				Mostri._cil(0.035, 0.05, 0.26, q2 + Vector3(0, 0.1, 0), gambo, p.cap, Vector3.ZERO, 6)
				Mostri._cil(0.02, 0.13, 0.16, q2 + Vector3(0, 0.3, 0), mcap, p.cap, Vector3.ZERO, 8)
				Mostri._cil(0.125, 0.125, 0.02, q2 + Vector3(0, 0.215, 0), lamelle, p.cap, Vector3.ZERO, 8)
			var barba := Mostri._nastro((r.gambo as Color).lightened(0.1), r.macchie, 0.05, 0.0, 0.25, 1.0)
			for i in range(9):
				var a := TAU * float(i) / 9.0 + 0.2
				var st := MeshInstance3D.new()
				st.mesh = Mostri._striscia(0.07, 0.5 + 0.25 * float(i % 3))
				st.material_override = barba
				st.position = Vector3(cos(a) * cr * 0.86, 0.0, sin(a) * cr * 0.86)
				st.rotation.y = -a + PI / 2.0
				p.cap.add_child(st)
		# le spore: uno sbuffo quando lancia (e quando muore)
		p.sbuffo = Famiglie._sbuffo(r.macchie, 22 if forma != "punta" else 12, cr * 0.5, 0.5)
		p.sbuffo.position = Vector3(0, gh + cr * cs + 0.2, 0)
		corpo.add_child(p.sbuffo)
		return p

	func lancia() -> float:
		if not morto and sbuffo != null:
			sbuffo.restart()
		return super.lancia()

	func muori() -> void:
		super.muori()
		if sbuffo != null:
			sbuffo.restart()

	func anima(dt: float) -> void:
		var d := Famiglie._morbido(desta)
		for o in occhi:
			var occhio := o as Node3D
			occhio.visible = d > 0.45 and not morto
			occhio.scale.y = clampf((d - 0.45) * 3.0, 0.05, 1.0)
		if morto:
			# si affloscia: il gambo cede, la cappella si rovescia
			var f := fine * fine
			perno.position = Vector3(0, -affonda * f, 0)
			perno.scale = Vector3(1.0 + 0.25 * f, 1.0 - 0.6 * f, 1.0 + 0.25 * f)
			perno.rotation = Vector3(0.0, 0.0, 0.5 * f)
			cap.rotation = Vector3(0.3 * f, 0.0, 0.7 * f)
			return
		# saltelli: su e giù con lo schiacciamento all'atterraggio
		var mov := clampf(vel / 2.0, 0.0, 1.0)
		if mov > 0.05:
			salto += dt * passo
		else:
			salto = lerpf(salto, roundf(salto / PI) * PI, minf(1.0, dt * 8.0))
		var hop := absf(sin(salto)) * mov
		var terra := (1.0 - absf(sin(salto))) * mov
		var s := sin(colpo * PI)                       # la testata
		var gonfia := sin(soffio * PI)                 # il soffio di spore: la cappella si gonfia
		var respiro := 0.02 * sin(t * 1.6 + fase)
		var sy := 1.0 + 0.16 * hop - 0.14 * terra + respiro - 0.12 * gonfia * (1.0 - soffio)
		perno.scale = Vector3(1.0 / sqrt(sy), sy, 1.0 / sqrt(sy))
		perno.position = Vector3(0, hop * alto_salto * scala - affonda * (1.0 - d), s * 0.55 * scala)
		perno.rotation = Vector3(s * 0.8 + mov * 0.12 - urto * 0.25, 0.0, urto * 0.25 * sin(t * 40.0) + 0.05 * sin(salto) * mov)
		cap.rotation = Vector3(-0.22 * hop + 0.16 * terra + 0.04 * sin(t * 1.3 + fase), 0.0, 0.05 * sin(t * 1.1 + fase * 2.0) + 0.1 * sin(salto * 0.5) * mov)
		cap.scale = Vector3.ONE * (1.0 + 0.3 * gonfia)


# ------------------------------------------------------------------ Serpi delle Dune
class Serpe:
	extends Desta
	const N := 30
	const LUNGA := 3.3
	var mm: MultiMesh
	var testa: Node3D
	var cappuccio: Node3D
	var lingua: Node3D
	var gola: MeshInstance3D
	var sbuffo: GPUParticles3D
	var apre := 0.0              # quanto è largo il cappuccio (0 = non ne ha)
	var _sputato := false
	var onda := 0.0
	var raggi: Array = []

	static func crea(ty: String, r: Dictionary, sc: float) -> Personaggio:
		var p := Serpe.new()
		p.scala = sc
		p.apre = float(r.cappuccio)
		p.altezza = 1.95 * sc
		p.perno = Node3D.new()
		p.perno.scale = Vector3.ONE * sc
		p.add_child(p.perno)
		# il corpo: sfere in un MultiMesh, a fasce (il colore per istanza)
		if not Mostri._mesh.has("fam:anello"):
			var sf := SphereMesh.new()
			sf.radius = 1.0
			sf.height = 2.0
			sf.radial_segments = 10
			sf.rings = 6
			Mostri._mesh["fam:anello"] = sf
		if not Mostri._mat.has("fam:scaglie"):
			var ms := StandardMaterial3D.new()
			ms.vertex_color_use_as_albedo = true
			ms.vertex_color_is_srgb = true          # senza, i colori per istanza venivano slavati
			ms.roughness = 0.5
			Mostri._mat["fam:scaglie"] = ms
		p.mm = MultiMesh.new()
		p.mm.transform_format = MultiMesh.TRANSFORM_3D
		p.mm.use_colors = true
		p.mm.mesh = Mostri._mesh["fam:anello"]
		p.mm.instance_count = N
		var dorso: Color = r.dorso
		var fascia: Color = r.fascia
		for i in range(N):
			var u := float(i) / float(N - 1)
			var rr := 0.16 * (0.22 + 0.78 * smoothstep(0.0, 0.3, u)) * (1.0 - 0.2 * smoothstep(0.8, 1.0, u))
			p.raggi.append(rr)
			p.mm.set_instance_color(i, fascia if (i % 6) < 2 else dorso)
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = p.mm
		mi.material_override = Mostri._mat["fam:scaglie"]
		mi.custom_aabb = AABB(Vector3(-4, -1, -4), Vector3(8, 5, 8))
		p.perno.add_child(mi)
		# la testa: muso allungato, occhi accesi, lingua biforcuta
		var k := "fam:serpe:" + ty
		if not Mostri._mat.has(k):
			Mostri._mat[k] = Forme.opaco(dorso.darkened(0.1), 0.5)
			Mostri._mat[k + ":fascia"] = Forme.opaco(fascia, 0.5)
		var mt: Material = Mostri._mat[k]
		p.testa = Node3D.new()
		p.perno.add_child(p.testa)
		Mostri._sfera(0.21, Vector3(0, 0, 0.1), mt, p.testa, Vector3(1.0, 0.6, 1.45))
		Mostri._sfera(0.14, Vector3(0, -0.02, 0.36), mt, p.testa, Vector3(0.9, 0.5, 1.15))
		Mostri._sfera(0.17, Vector3(0, -0.07, 0.12), Mostri._mat[k + ":fascia"], p.testa, Vector3(0.95, 0.35, 1.5))          # la mascella
		for sx in [-1.0, 1.0]:
			Mostri._sfera(0.045, Vector3(sx * 0.15, 0.06, 0.22), Forme.luce(r.occhi, 3.0), p.testa, Vector3(0.6, 1.0, 1.3))
			Mostri._sfera(0.055, Vector3(sx * 0.14, 0.11, 0.19), Mostri._mat[k + ":fascia"], p.testa, Vector3(1.2, 0.45, 1.7))     # l'arcata: sguardo cattivo
			Mostri._cil(0.0, 0.014, 0.1, Vector3(sx * 0.06, -0.1, 0.42), Forme.opaco(Color(0.92, 0.9, 0.8), 0.4), p.testa, Vector3(PI, 0, 0), 4)   # le zanne
		p.lingua = Node3D.new()
		p.lingua.position = Vector3(0, -0.04, 0.44)
		p.testa.add_child(p.lingua)
		var rosso := Forme.opaco(Color(0.75, 0.1, 0.12), 0.6)
		Forme.scatola(Vector3(0.02, 0.01, 0.2), Vector3(0, 0, 0.1), rosso, p.lingua)
		for sx in [-1.0, 1.0]:
			Forme.scatola(Vector3(0.014, 0.01, 0.1), Vector3(sx * 0.025, 0, 0.23), rosso, p.lingua, Vector3(0, sx * 0.3, 0))
		if r.has("gola"):
			# la gola dello Sputabraci: una brace che si accende quando sta per sputare
			p.gola = Mostri._sfera(0.13, Vector3(0, -0.1, -0.02), Forme.luce(r.gola, 2.2), p.testa, Vector3(1.0, 0.7, 1.3))
			p.sbuffo = Famiglie._sbuffo(r.gola, 14, 0.08, -2.0)
			p.sbuffo.position = Vector3(0, 0, 0.5)
			p.testa.add_child(p.sbuffo)
		if p.apre > 0.0:
			# il cappuccio: un ventaglio piatto dietro la testa, più scuro ai bordi; il cobra ci porta l'anello dell'eclissi
			p.cappuccio = Node3D.new()
			p.perno.add_child(p.cappuccio)
			Mostri._sfera(0.5, Vector3.ZERO, Mostri._mat[k + ":fascia"], p.cappuccio, Vector3(1.0, 0.95, 0.16))
			Mostri._sfera(0.42, Vector3(0, 0.0, 0.03), mt, p.cappuccio, Vector3(1.0, 0.95, 0.16))
			if r.has("emblema"):
				var em := Forme.luce(r.emblema, 3.2)
				Mostri._anello(0.2, 0.035, em, p.cappuccio, Vector3(0, 0.05, 0.1), Vector3(PI * 0.5, 0, 0), 20)
				Mostri._anello(0.49, 0.014, em, p.cappuccio, Vector3(0, 0.0, 0.02), Vector3(PI * 0.5, 0, 0), 24)          # l'orlo acceso: di notte il cappuccio si deve leggere
				Mostri._sfera(0.13, Vector3(0, 0.05, 0.085), Forme.opaco(Color(0.02, 0.02, 0.03), 0.4), p.cappuccio, Vector3(1.0, 1.0, 0.2))
		p._disponi(0.0)
		return p

	## Punto del corpo a `u` (0 coda … 1 testa), in unità della figura.
	func _punto(u: float, d: float, s: float, carica: float) -> Vector3:
		var rr := 0.17
		# arrotolata: una spirale sulla sabbia, la testa posata al centro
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
			p = Vector3(0.1 * sin(t * 1.4 + fase) * v + 0.3 * sin(ug * 10.0 - onda) * 0.35 * (1.0 - v),
				rr + 1.3 * su - 0.75 * s * v + 0.15 * carica * v,
				0.4 * sin(v * PI) + 1.35 * s * v * v - 0.5 * carica * v)
		return rotolo.lerp(p, d)

	func _disponi(dt: float) -> void:
		var d := Famiglie._morbido(desta)
		var s := sin(colpo * PI)
		var carica := sin(soffio * PI) * (1.0 if soffio > 0.35 else soffio / 0.35)
		onda += dt * (2.0 + vel * 2.2)
		var punti: Array[Vector3] = []
		for i in range(N):
			var u := float(i) / float(N - 1)
			var q := _punto(u, d, s, carica)
			if morto:
				var f := fine * fine
				var piatto := Vector3(0.22 * sin(u * 7.0 + fase), float(raggi[i]) * 0.75, (u - 0.75) * LUNGA * 0.8)
				q = q.lerp(piatto, f)
			punti.append(q)
		# ogni anello è allungato lungo la spina e si sovrappone ai vicini: il corpo è un tubo, non una fila di perle
		for i in range(N):
			var rr: float = raggi[i]
			var tg := punti[mini(i + 1, N - 1)] - punti[maxi(i - 1, 0)]
			var lungo := maxf(rr, tg.length() * 0.62)
			var b := Basis.IDENTITY
			if tg.length() > 0.0005:
				var dz := tg.normalized()
				var su := Vector3.UP if absf(dz.y) < 0.95 else Vector3.FORWARD
				b = Basis.looking_at(-dz, su)
			mm.set_instance_transform(i, Transform3D(b * Basis.from_scale(Vector3(rr, rr * 0.86, lungo)), punti[i]))
		var prima := punti[N - 2]
		var ultimo := punti[N - 1]
		# la testa guarda lungo il collo (da arrotolata: in avanti, posata)
		var dir := (ultimo - prima)
		dir.y = lerpf(0.0, dir.y * 0.25 - 0.3 * s, d)
		if dir.length() < 0.001:
			dir = Vector3(0, 0, 1)
		var avanti := dir.normalized().lerp(Vector3(0, -0.1 - 0.5 * s, 1).normalized(), 0.65 * d).normalized()
		testa.position = ultimo + avanti * 0.08
		testa.basis = Basis.looking_at(-avanti, Vector3.UP)
		if lingua != null:
			lingua.visible = not morto and sin(t * 5.0 + fase) > 0.55
			lingua.scale.z = 0.6 + 0.4 * sin(t * 31.0)
		if gola != null:
			gola.scale = Vector3(1.0, 0.7, 1.3) * (0.6 + 0.9 * carica)
		if cappuccio != null:
			var collo := _punto(0.86, d, s, carica)
			cappuccio.position = collo
			cappuccio.basis = Basis.looking_at(-Vector3(avanti.x, 0.0, avanti.z).normalized() if absf(avanti.x) + absf(avanti.z) > 0.01 else Vector3.BACK, Vector3.UP)
			var largo := apre * d * (1.0 + 0.25 * carica + 0.15 * sin(t * 2.0 + fase) * 0.3) * (0.0 if morto and fine > 0.5 else 1.0)
			cappuccio.position.y -= 0.12 * largo
			cappuccio.scale = Vector3(maxf(0.05, largo * 0.92), maxf(0.05, largo * 1.3), 1.0)
			cappuccio.visible = largo > 0.08

	func anima(dt: float) -> void:
		if sbuffo != null and soffio > 0.0 and soffio < 0.4 and not sbuffo.emitting and _sputato == false:
			sbuffo.restart()
			_sputato = true
		if soffio <= 0.0:
			_sputato = false
		_disponi(dt)
		perno.position = Vector3(0, 0, -urto * 0.2 * scala)
		perno.rotation.z = urto * 0.12 * sin(t * 40.0)
