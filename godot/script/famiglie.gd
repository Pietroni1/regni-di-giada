class_name Famiglie
extends RefCounted
## Le famiglie nuove delle zone alte: figure senza scheletro, animate da codice come lanterne e ombre (mostri.gd).
## Ognuna ha la sua sagoma e una cosa che la racconta: da ferme sembrano parte del paesaggio, poi si destano.
##   ARMI DEI CADUTI (Altopiano)  lama errante, lancia del caduto, Stendardo dei Caduti (élite): stanno piantate nel
##                                terreno fra le spade spezzate; si sfilano e fluttuano quando qualcuno passa. Le forme
##                                sono scolpite (Ombre.CADUTI, tools/effetti/creature_ombre.py).
##   MICELIO (Selva)              Saltafungo, Soffiaspore, Patriarca del Micelio (élite): stanno in funghi.gd.
##   SERPI DELLE DUNE (Distesa)   Serpe delle Dune, Sputabraci, Cobra dell'Eclissi (élite): ferme stanno arrotolate
##                                nella sabbia; in caccia strisciano e si drizzano, il cobra apre il cappuccio.
## `desta` (0 addormentata … 1 sveglia) sale quando la figura si muove, colpisce o viene colpita e ricade dopo 5 s.
## Nessuna luce dinamica; mesh e materiali condivisi; il corpo delle serpi è un MultiMesh (un disegno solo).

const Forme := preload("res://script/forme_armi.gd")

const ARMI := {
	"lama_errante": {"forma": "spada", "luce": Color("27589c")},
	"lancia_errante": {"forma": "lancia", "luce": Color("27589c")},
	"stendardo_caduti": {"forma": "stendardo"},
}
const MODELLI := {"arma_errante": "lama_errante", "fungo": "fungo_saltatore", "serpe": "serpe_dune"}


static func ha(ty: String, modello: String) -> bool:
	return ARMI.has(ty) or Funghi.ha(ty) or Serpi.ha(ty) or MODELLI.has(modello)


static func crea(ty: String, modello: String, scala: float) -> Personaggio:
	if not (ARMI.has(ty) or Funghi.ha(ty) or Serpi.ha(ty)):
		ty = MODELLI.get(modello, "")
	if ARMI.has(ty):
		return ArmaErrante.crea(ty, ARMI[ty], scala)
	if Funghi.ha(ty):
		return Funghi.crea(ty, scala)
	if Serpi.ha(ty):
		return Serpi.crea(ty, scala)
	return null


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
	var spirito: MeshInstance3D  # il fuoco fatuo che la regge (lo stendardo no: in cima ha ancora il suo portatore)
	var presa := Vector3.ZERO    # il polso spezzato, da dove parte il fuoco (lungo l'arma, dal suo centro)
	var fiamma_alta := 0.5
	var lame: Array = []         # stendardo: i perni delle tre lame che gli girano attorno
	var sciolte: Array = []      # quello che pende (Ombre.Sciolta): gli stracci, la banderuola, il telo
	var a_riposo := PI           # angolo dell'arma da sveglia: PI = punta in giù (spada), 0 = punta in su
	var y_piantata := 0.7
	var giro := 0.0
	var lunga := 1.0             # dov'è la punta, lungo l'arma
	var _arma_da := Transform3D.IDENTITY     # com'era l'arma quando lo spirito l'ha lasciata
	var _brace := -1.0           # quanto è accesa la brace nelle crepe

	static func crea(ty: String, r: Dictionary, sc: float) -> Personaggio:
		var p := ArmaErrante.new()
		p.forma = String(r.forma)
		p.scala = sc
		p.perno = Node3D.new()
		p.add_child(p.perno)
		p.arma = Node3D.new()
		p.arma.scale = Vector3.ONE * sc
		p.perno.add_child(p.arma)
		match p.forma:
			"spada":
				# due spade di due eserciti: una dritta, o una curva da cavaliere, che è più lunga
				var curva := randi() % 2 == 1
				p.sciolte.append(Ombre.Sciolta.new(Ombre.caduto("caduto_curva" if curva else "caduto_spada", "ferro", p.arma), 0.36, 46.0, 7.0, Vector3.UP))
				p._mano(Vector3.ZERO, 0.0, r.luce)
				p.a_riposo = PI
				p.quota = 1.55 * sc
				p.y_piantata = (0.84 if curva else 0.72) * sc
				p.altezza = 1.95 * sc
				p.lunga = 1.16 if curva else 1.0
				p.gesti = {"attacco": [1.0, 0.4], "attacco_2": [1.1, 0.46]}
			"lancia":
				p.sciolte.append(Ombre.Sciolta.new(Ombre.caduto("caduto_lancia", "ferro", p.arma), 0.50, 40.0, 6.0))
				p.sciolte[0].da = Vector3(0, 1.3, 0)
				p._mano(Vector3(0, 0.35, 0), PI, r.luce)
				p.a_riposo = 0.0
				p.quota = 1.35 * sc
				p.y_piantata = 0.72 * sc
				p.altezza = 2.9 * sc
				p.lunga = 1.9
				p.gesti = {"attacco": [1.05, 0.42], "attacco_2": [1.1, 0.46]}
			"stendardo":
				p._stendardo()
				p.a_riposo = 0.0
				p.quota = 0.5 * sc
				p.y_piantata = 0.0
				p.altezza = 3.9 * sc
				p.lunga = 3.9
				p.gesti = {"attacco": [1.15, 0.46], "attacco_2": [1.2, 0.5]}
		CreatureAntiche.imposta(p, "fase", p.fase / TAU)
		return p

	## Chi la impugna: una mano d'osso che non ha mollato e, al posto del braccio, un fuoco fatuo che parte dal polso spezzato.
	func _mano(dove: Vector3, gira: float, c: Color) -> void:
		var mano := Ombre.caduto("caduto_mano", "mano", arma, false)
		mano.transform = Transform3D(Basis(Vector3.UP, gira), dove)
		sciolte.append(Ombre.Sciolta.new(mano, 0.22, 60.0, 8.0, Vector3.UP))
		presa = mano.transform * Vector3(0.004, -0.165, 0.190)
		spirito = Ombre.fatuo(c)
		perno.add_child(spirito)

	## Lo Stendardo dei Caduti: l'asta con in cima l'elmo del suo ultimo portatore, tutto quello che ci è rimasto appeso o piantato, e tre lame dei suoi che gli girano attorno.
	func _stendardo() -> void:
		Ombre.caduto("stendardo_asta", "asta", arma)
		sciolte.append(Ombre.Sciolta.new(Ombre.caduto("stendardo_telo", "telo", arma), 2.2, 13.0, 3.6))
		sciolte[0].da = Vector3(0, 3.0, 0)
		for i in range(3):
			var pr := Node3D.new()
			perno.add_child(pr)
			var l := Node3D.new()
			l.scale = Vector3.ONE * scala * 0.85
			l.rotation.x = PI
			pr.add_child(l)
			Ombre.caduto("caduto_curva" if i == 1 else "caduto_spada", "ferro_rosso", l, false)
			lame.append(pr)

	## La brace nelle crepe (0 spenta … 1), e di più mentre chiama i suoi.
	func _accendi(v: float) -> void:
		if absf(v - _brace) > 0.02 or (v <= 0.0 and _brace > 0.0):
			_brace = v
			CreatureAntiche.imposta(self, "desta", v)

	func _pende(dt: float) -> void:
		for s: Ombre.Sciolta in sciolte:
			s.pesa = 1.0 - smoothstep(0.1, 0.45, fine)          # a terra il telo resta steso, non pende più
			s.muovi(dt)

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
		_accendi(d * (1.0 - smoothstep(0.0, 0.5, fine)) if morto else d + 0.8 * _attesa() * carica * float(gesto == "lancio"))
		if morto:
			# lo spirito la lascia: cade di schianto, rimbalza appena e resta a terra
			var f := Mostri.caduta(fine, 0.62 if forma == "stendardo" else 0.45, 0.07)
			perno.transform = _da.interpolate_with(Transform3D(Basis.IDENTITY, Vector3(_da.origin.x, 0.12 * scala, _da.origin.z)), f)
			arma.transform = _arma_da.interpolate_with(Transform3D(Basis.from_euler(Vector3(PI * 0.5 - 0.04, 0.3, 0.0)) * Basis(Vector3.UP, PI if forma == "spada" else 0.0) * Basis.from_scale(Vector3.ONE * scala), Vector3.ZERO), f)
			for i in range(lame.size()):
				var pr: Node3D = lame[i]
				pr.position.y = lerpf(pr.position.y, 0.0, f)
				var lama_n := pr.get_child(0) as Node3D
				lama_n.rotation.x = lerpf(PI, PI * 0.5, f)
			_pende(dt)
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
			spirito.position = arma.transform * presa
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
		_pende(dt)
