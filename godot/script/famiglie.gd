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

	func muovi(v: float, dt: float) -> void:
		if v > 0.25 or in_gesto or absf(urto) > 0.05:
			_sveglia = 5.0
		_sveglia = maxf(0.0, _sveglia - dt)
		desta = move_toward(desta, 1.0 if (_sveglia > 0.0 and not morto) else (desta if morto else 0.0), dt * 2.4)
		super.muovi(v, dt)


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
	var lunga := 1.0             # dov'è la punta, lungo l'arma
	var _arma_da := Transform3D.IDENTITY     # com'era l'arma quando lo spirito l'ha lasciata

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
				p.lunga = 1.0 if grado == 1 else 1.16
				p.gesti = {"attacco": [1.0, 0.4], "attacco_2": [1.1, 0.46]}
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
				p.lunga = 1.9
				p.gesti = {"attacco": [1.05, 0.42], "attacco_2": [1.1, 0.46]}
				p._spirito(Vector3(0, 0.35, 0), 0.5, luce)
			"stendardo":
				p._stendardo(r, luce)
				p.a_riposo = 0.0
				p.quota = 0.5 * sc
				p.y_piantata = 0.0
				p.altezza = 3.9 * sc
				p.lunga = 3.9
				p.gesti = {"attacco": [1.15, 0.46], "attacco_2": [1.2, 0.5]}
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

	func punta() -> Vector3:
		if forma == "stendardo" and gesto != "attacco_2":
			return perno.transform * ((lame[1] as Node3D).transform * Vector3(0, -0.85 * scala, 0))
		return perno.transform * (arma.transform * Vector3(0, lunga, 0))

	func muori() -> void:
		_arma_da = arma.transform
		super.muori()

	func anima(dt: float) -> void:
		var d := Famiglie._morbido(desta)
		var su := sin(t * 1.7 + fase) * 0.1 * scala
		var corre := clampf(vel / 5.0, 0.0, 1.0)
		if spirito != null:
			spirito.visible = not morto and d > 0.05
		for f2 in fiamme:
			(f2 as MeshInstance3D).visible = not morto and d > 0.05
		if morto:
			# lo spirito la lascia: cade di schianto, rimbalza appena e resta a terra
			var f := Mostri.caduta(fine, 0.62 if forma == "stendardo" else 0.45, 0.07)
			perno.transform = _da.interpolate_with(Transform3D(Basis.IDENTITY, Vector3(_da.origin.x, 0.12 * scala, _da.origin.z)), f)
			arma.transform = _arma_da.interpolate_with(Transform3D(Basis.from_euler(Vector3(PI * 0.5 - 0.04, 0.3, 0.0)) * Basis.from_scale(Vector3.ONE * scala), Vector3.ZERO), f)
			for i in range(lame.size()):
				var pr: Node3D = lame[i]
				pr.position.y = lerpf(pr.position.y, 0.0, f)
				var lama_n := pr.get_child(0) as Node3D
				lama_n.rotation.x = lerpf(PI, PI * 0.5, f)
			return
		# piantata nel terreno (storta, ferma) → sveglia: fluttua e in corsa si mette quasi di punta. Nei gesti comanda il gesto
		var ang := lerpf(a_riposo, PI * 0.5, (0.15 if forma == "stendardo" else 0.55) * corre)
		var alza := 0.0
		var avanza := 0.0
		var torce := 0.0
		var rollio := 0.0
		match forma + ":" + gesto:
			"spada:attacco", "lancia:attacco":
				# la stoccata: si mette di punta e arretra, poi affonda dritta
				ang = _tre(ang, PI * 0.5 - 0.16, PI * 0.5 + 0.04)
				alza = 0.12 * carica - 0.12 * affondo
				avanza = -0.68 * carica + (1.4 if forma == "spada" else 1.15) * affondo
				rollio = -0.9 * carica + 0.25 * oscilla
			"spada:attacco_2":
				# il fendente a ruota: la punta passa dietro, sale, e scende di taglio senza mai tornare indietro (un giro intero)
				ang = lerpf(lerpf(lerpf(ang, TAU - 0.65, sale), TAU + 1.6, scatto), ang + TAU, torna) + 0.45 * segue
				alza = 0.42 * carica - 0.3 * affondo
				avanza = -0.38 * carica + 0.85 * affondo
				rollio = PI * 0.5 * sale * (1.0 - torna)          # taglia di filo, non di piatto
			"lancia:attacco_2":
				# la spazzata: si stende di lato e falcia l'arco davanti a sé
				ang = _tre(ang, PI * 0.5 - 0.05, PI * 0.5 + 0.08)
				torce = _tre(0.0, -1.75, 0.55) + 0.12 * oscilla
				alza = 0.1 * carica - 0.15 * affondo
				avanza = -0.3 * carica + 0.45 * affondo
			"spada:lancio", "lancia:lancio":
				# l'affondo caricato: prende la mira, arretra sempre più girando su sé stessa, poi parte
				var p := _attesa()
				ang = _tre(ang, PI * 0.5 - 0.1, PI * 0.5 + 0.03)
				avanza = -(0.45 + 0.75 * p) * carica + 1.9 * affondo
				alza = 0.18 * carica - 0.1 * affondo
				rollio = 5.0 * TAU * p * p * p * (1.0 - torna if _rotto else 1.0)
			"stendardo:attacco":
				# le tre lame si mettono in fila di punta, arretrano e partono insieme; l'asta le accompagna
				ang = _tre(ang, -0.17, 0.24)
				alza = 0.12 * carica - 0.08 * affondo
			"stendardo:attacco_2":
				# l'asta come una mazza: si rovescia indietro, poi si abbatte davanti e risale
				ang = _tre(ang, -0.5, 1.02) + 0.06 * oscilla
				alza = 0.4 * carica - 0.3 * affondo
				avanza = -0.3 * carica + 0.35 * affondo
			"stendardo:lancio":
				# la chiamata: sale mentre le lame le si stringono attorno girando sempre più in fretta; poi si pianta e le lame volano fuori
				var p := _attesa()
				alza = (0.35 + 0.65 * p) * carica - 0.42 * affondo
				ang = _tre(ang, 0.0, 0.0) + 0.05 * oscilla
		var storta := 0.2 * sin(fase * 3.0)
		arma.basis = Basis.from_euler(Vector3(lerpf(a_riposo + storta, ang - 0.12 * urto, d), lerpf(fase, 0.0, d), lerpf(0.14 * cos(fase * 2.0), urto * 0.3 * urto_lato, d))) \
				* Basis(Vector3.UP, rollio * d) * Basis.from_scale(Vector3.ONE * scala)
		perno.position = Vector3(0, lerpf(y_piantata, quota + su + alza * scala, d), (avanza - 0.25 * urto) * scala * d)
		perno.rotation.y = torce * d
		if spirito != null:
			# la fiamma segue l'arma dov'è adesso (messa prima di muoverla, quando l'asta si abbatte restava un metro indietro)
			spirito.scale.y = fiamma_alta * scala * (0.35 + 0.65 * d) * (1.0 + 0.12 * sin(t * 8.0 + fase)) + 0.35 * affondo + (0.7 * _attesa() * carica if gesto == "lancio" else 0.0)
			spirito.position = arma.transform * presa + Vector3(0, spirito.scale.y * 0.32, 0)
		if forma == "stendardo":
			var chiama := gesto == "lancio"
			giro += dt * (0.5 + 1.2 * d + (10.0 * _attesa() * carica + 6.0 * affondo if chiama else 0.0))
			var r := 1.05
			var y := 1.9
			var apre := 0.2
			if chiama:
				r = _tre(r, 0.62, 3.0)
				y = _tre(y, 2.5, 0.75)
				apre = _tre(apre, 0.05, 1.25)
			var fila := sale * (1.0 - torna) if gesto == "attacco" else 0.0        # quanto le lame sono in fila davanti
			for i in range(lame.size()):
				var pr: Node3D = lame[i]
				var a := giro + TAU * float(i) / 3.0
				# da ferme le tre lame stanno piantate attorno all'asta
				var gira := Vector3(cos(a) * r, lerpf(0.7, y + 0.25 * sin(t * 2.0 + i) * (1.0 - fila), d), sin(a) * r)
				var schiera := Vector3((i - 1.0) * 0.55, 1.75 + (0.35 if i == 1 else 0.0), 0.55 - 0.75 * carica + 1.75 * affondo)
				pr.position = gira.lerp(schiera, fila) * scala
				pr.rotation = Vector3(-PI * 0.5 * fila, lerp_angle(-a, 0.0, fila), lerpf(0.15, apre, d) * (1.0 - fila))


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
	var forma := "punta"
	var cima := 0.6              # dov'è la cima della cappella, sopra il gambo

	static func crea(ty: String, r: Dictionary, sc: float) -> Personaggio:
		var p := Fungo.new()
		p.scala = sc
		var forma := String(r.forma)
		p.forma = forma
		p.gesti = {"attacco": [1.0, 0.42], "attacco_2": [1.05, 0.45]}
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
				p.gesti = {"attacco": [1.05, 0.44], "attacco_2": [1.1, 0.46]}
			"patriarca":
				gh = 0.8
				gr = [0.3, 0.44]
				cr = 0.92
				cs = 0.45
				p.alto_salto = 0.12
				p.passo = 3.4
				p.gesti = {"attacco": [1.2, 0.5], "attacco_2": [1.2, 0.48]}
		p.altezza = (gh + (cr * 1.15 if forma == "punta" else cr * cs * (2.0 if forma == "alto" else 1.0)) + 0.5) * sc
		p.affonda = 0.11 * sc
		p.cima = cr * 1.15 if forma == "punta" else cr * cs * (2.0 if forma == "alto" else 1.0)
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

	## Le spore partono quando arriva il colpo: sempre per chi soffia, per gli altri solo nel lancio.
	func a_segno() -> void:
		if sbuffo != null and (forma == "alto" or gesto == "lancio"):
			sbuffo.restart()

	func muori() -> void:
		super.muori()
		if sbuffo != null:
			sbuffo.restart()

	func punta() -> Vector3:
		return perno.transform * ((cap.get_parent() as Node3D).transform * (cap.transform * Vector3(0, cima, 0)))

	func anima(dt: float) -> void:
		var d := Famiglie._morbido(desta)
		for o in occhi:
			var occhio := o as Node3D
			occhio.visible = d > 0.45 and not morto
			occhio.scale.y = clampf((d - 0.45) * 3.0, 0.05, 1.0)
		if morto:
			# si affloscia: il gambo cede da un lato, la cappella si rovescia e rimbalza
			var f := Mostri.caduta(fine, 0.6, 0.08)
			perno.transform = _da.interpolate_with(Transform3D(Basis.from_euler(Vector3(0.0, _da.basis.get_euler().y, 0.5)) * Basis.from_scale(Vector3(1.25, 0.4, 1.25)), Vector3(_da.origin.x, -affonda, _da.origin.z)), f)
			cap.rotation = Vector3(0.3 * f, 0.0, 0.7 * f)
			cap.scale = cap.scale.lerp(Vector3.ONE, minf(1.0, fine * 4.0))
			return
		# saltelli: su e giù con lo schiacciamento all'atterraggio
		var mov := clampf(vel / 2.0, 0.0, 1.0)
		if mov > 0.05:
			salto += dt * passo
		else:
			salto = lerpf(salto, roundf(salto / PI) * PI, minf(1.0, dt * 8.0))
		var hop := absf(sin(salto)) * mov
		var terra := (1.0 - absf(sin(salto))) * mov
		# i gesti: quanto è stirato, chinato, voltato, piegato di lato; dove va; quanto è gonfia la cappella e quanto resta indietro
		var stira := 1.0
		var china := 0.0
		var torce := 0.0
		var lato := 0.0
		var alza := 0.0
		var avanza := 0.0
		var gonfia := 1.0
		var ritardo := 0.0
		match forma + ":" + gesto:
			"punta:attacco":
				# la testata: si schiaccia all'indietro come una molla, poi salta e picchia con la punta
				stira = _tre(1.0, 0.66, 1.16) - 0.16 * oscilla
				china = _tre(0.0, -0.42, 1.12) + 0.12 * oscilla
				avanza = -0.16 * carica + 0.8 * affondo
				alza = 0.42 * sin(PI * clampf((g - g_segno + SCATTO) / 0.34, 0.0, 1.0)) if in_gesto else 0.0
				ritardo = -0.35 * carica + 0.3 * affondo
			"punta:attacco_2":
				# la trottola: si torce, gira su sé stesso e colpisce con la tesa
				var k := clampf((g - g_segno + 0.24) / 0.24, 0.0, 1.0) if in_gesto else 0.0
				torce = lerpf(-1.2 * sale, TAU, k * k) + 0.4 * oscilla
				stira = _tre(1.0, 0.78, 1.0) - 0.1 * oscilla
				china = _tre(0.0, 0.18, 0.72)
				avanza = -0.12 * carica + 0.7 * affondo
				alza = 0.2 * sin(PI * clampf((g - g_segno + 0.2) / 0.4, 0.0, 1.0)) if in_gesto else 0.0
			"alto:attacco":
				# lo sbuffo: inspira gonfiandosi all'indietro, poi si china di colpo e soffia
				stira = _tre(1.0, 0.84, 1.08)
				china = _tre(0.0, -0.32, 0.72) + 0.12 * oscilla
				avanza = -0.12 * carica + 0.3 * affondo
				gonfia = _tre(1.0, 1.34, 0.78) - 0.12 * oscilla
				ritardo = -0.2 * carica + 0.35 * affondo
			"alto:attacco_2":
				# la frustata: si piega tutto da un lato e scatta dall'altro
				lato = _tre(0.0, 0.62, -0.42) - 0.1 * oscilla
				torce = _tre(0.0, 0.6, -0.4)
				china = _tre(0.0, -0.1, 0.62)
				avanza = -0.1 * carica + 0.35 * affondo
				gonfia = _tre(1.0, 1.25, 0.82)
				ritardo = -0.25 * carica + 0.3 * affondo
			"patriarca:attacco":
				# lo schianto: si solleva sulle radici, alto quanto può, poi si lascia cadere in avanti con tutta la cappella
				stira = _tre(1.0, 1.24, 0.7) + 0.14 * oscilla
				china = _tre(0.0, -0.24, 0.5) + 0.06 * oscilla
				alza = 0.34 * carica
				avanza = -0.14 * carica + 0.5 * affondo
				ritardo = -0.12 * carica + 0.2 * affondo + 0.1 * oscilla
			"patriarca:attacco_2":
				# la cappellata: si volta di spalla e falcia con la mensola
				torce = _tre(0.0, -0.95, 0.75) + 0.06 * oscilla
				lato = _tre(0.0, -0.22, 0.3)
				china = _tre(0.0, 0.0, 0.78) + 0.06 * oscilla
				stira = _tre(1.0, 0.86, 1.04)
				avanza = -0.12 * carica + 0.42 * affondo
			"punta:lancio", "alto:lancio", "patriarca:lancio":
				# la nube: la cappella si gonfia sempre di più tremando e schiaccia il gambo; poi scoppia verso l'alto
				var p := _attesa()
				stira = _tre(1.0, 0.92 - 0.16 * p, 1.24) - 0.2 * oscilla
				gonfia = _tre(1.0, 1.12 + 0.26 * p, 0.8) + 0.02 * p * carica * sin(t * 46.0)
				china = _tre(0.0, -0.12, 0.2)
				alza = 0.24 * affondo
		var sy := (1.0 + 0.16 * hop - 0.14 * terra + 0.02 * sin(t * 1.6 + fase)) * lerpf(1.0, stira, d)
		perno.position = Vector3(0, (hop * alto_salto + alza) * scala - affonda * (1.0 - d), (avanza - 0.1 * urto) * scala)
		perno.rotation = Vector3(china + mov * 0.12 - urto * 0.3, torce, lato + urto * 0.22 * urto_lato + 0.05 * sin(salto) * mov)
		perno.scale = Vector3(1.0 / sqrt(sy), sy, 1.0 / sqrt(sy))
		cap.rotation = Vector3(-0.22 * hop + 0.16 * terra + 0.04 * sin(t * 1.3 + fase) + ritardo - 0.2 * urto, 0.0, 0.05 * sin(t * 1.1 + fase * 2.0) + 0.1 * sin(salto * 0.5) * mov)
		cap.scale = Vector3.ONE * gonfia


# ------------------------------------------------------------------ Serpi delle Dune
class Serpe:
	extends Desta
	const N := 30
	const LUNGA := 3.3
	const MASCELLA := Vector3(0, -0.07, 0.12)
	var mm: MultiMesh
	var testa: Node3D
	var cappuccio: Node3D
	var lingua: Node3D
	var gola: MeshInstance3D
	var sbuffo: GPUParticles3D
	var apre := 0.0              # quanto è largo il cappuccio (0 = non ne ha)
	var mascella: MeshInstance3D
	var onda := 0.0
	var raggi: Array = []

	static func crea(ty: String, r: Dictionary, sc: float) -> Personaggio:
		var p := Serpe.new()
		p.scala = sc
		p.apre = float(r.cappuccio)
		p.altezza = 1.95 * sc
		p.gesti = {"attacco": [1.05, 0.42], "attacco_2": [1.1, 0.46]} if p.apre >= 1.0 else {"attacco": [0.95, 0.38], "attacco_2": [1.0, 0.42]}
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
		p.mascella = Mostri._sfera(0.17, MASCELLA, Mostri._mat[k + ":fascia"], p.testa, Vector3(0.95, 0.35, 1.5))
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

	func punta() -> Vector3:
		return perno.transform * (testa.transform * Vector3(0, -0.05, 0.42))

	func a_segno() -> void:
		if sbuffo != null:
			sbuffo.restart()                       # lo Sputabraci sputa in ogni colpo

	## Punto del corpo a `u` (0 coda … 1 testa), in unità della figura.
	func _punto(u: float, d: float) -> Vector3:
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
				rr + 1.3 * su,
				0.4 * sin(v * PI))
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
			punti.append(_abbattuta(q, u, float(raggi[i])) if morto else q)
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
		dir.y = lerpf(0.0, dir.y * 0.25 - 0.3 * affondo, d)
		if dir.length() < 0.001:
			dir = Vector3(0, 0, 1)
		# mentre si carica la testa resta puntata sul bersaglio: è il collo che si muove
		var mira := Vector3((0.5 * carica - 0.3 * affondo) if gesto == "attacco_2" else 0.0, -0.1 - 0.22 * carica - 0.42 * affondo, 1.0)
		var avanti := dir.normalized().lerp(mira.normalized(), (0.65 + 0.25 * sale * (1.0 - torna)) * d).normalized()
		testa.position = ultimo + avanti * 0.08
		testa.basis = Basis.looking_at(-avanti, Vector3.UP)
		if lingua != null:
			lingua.visible = not morto and sin(t * 5.0 + fase) > 0.55
			lingua.scale.z = 0.6 + 0.4 * sin(t * 31.0)
		# la bocca si apre mentre si carica, è spalancata nello scatto e si chiude di netto sul morso (chi sputa la tiene aperta un momento)
		var chiude := smoothstep(0.02, 0.09, g - g_segno) if gola == null and gesto != "lancio" else smoothstep(0.2, 0.4, g - g_segno)
		var bocca := maxf(0.4 * carica, scatto * (1.0 - chiude)) if in_gesto else 0.0
		if mascella != null:
			var cardine := Vector3(0, -0.05, -0.08)
			var apri := Basis(Vector3.RIGHT, 0.75 * bocca * d)
			mascella.position = cardine + apri * (MASCELLA - cardine)
			mascella.basis = apri * Basis.from_scale(Vector3(0.95, 0.35, 1.5))
		if gola != null:
			gola.scale = Vector3(1.0, 0.7, 1.3) * (0.6 + 0.9 * carica * (1.0 if gesto == "lancio" else 0.6))
		if cappuccio != null:
			# il cappuccio segue il collo: ritto mentre minaccia, disteso quando scatta (restando ritto pareva un disco infilato nel collo)
			var su := Vector3.UP.lerp((punti[N - 3] - punti[N - 7]).normalized(), 0.3 + 0.7 * maxf(affondo, fine)).normalized()
			var destra := Vector3.UP.cross(Vector3(avanti.x, 0.0, avanti.z).normalized() if absf(avanti.x) + absf(avanti.z) > 0.01 else Vector3.BACK)
			var largo := apre * d * (1.0 + (0.45 if gesto == "lancio" else 0.22) * carica + 0.045 * sin(t * 2.0 + fase)) * (1.0 - smoothstep(0.25, 0.6, fine))
			cappuccio.position = punti[N - 5] - su * 0.12 * largo
			cappuccio.basis = Basis(destra, su, destra.cross(su)).orthonormalized() * Basis.from_scale(Vector3(maxf(0.05, largo * 0.92), maxf(0.05, largo * 1.3), 1.0))
			cappuccio.visible = largo > 0.08

	func anima(dt: float) -> void:
		_disponi(dt)
		perno.position = Vector3(0, 0, -urto * 0.12 * scala)
		perno.rotation.z = urto * 0.08 * urto_lato
