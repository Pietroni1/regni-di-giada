class_name Scoppi
extends RefCounted
## Come esplodono i segni (segni.gd), come l'esplosione corre da un nemico all'altro, come scoppia chi muore segnato. Niente cerchi a terra: fulmini, rocce che si aprono, fiammate,
## loti che sbocciano, stelle che cadono. In un branco ne scoppiano dieci in un secondo: dal quarto insieme in poi ognuno costa molto meno (`_posto`), e la visuale trema una volta sola.

const SH_ARCO := preload("res://shader/fx_arco.gdshader")

static var _quando: Array[float] = []          # gli scoppi dell'ultimo mezzo secondo


## Quanto è già pieno lo schermo di scoppi: 1 = c'è posto per tutto, 0 = solo l'essenziale. Da chiamare una volta per scoppio.
static func _posto() -> float:
	var ora := Gesti.ora() / 1000.0          # il tempo del gioco, non del computer: sennò nei filmati, che girano più piano, il freno non si vedeva
	_quando = _quando.filter(func(t: float) -> bool: return ora - t < 0.5 and t <= ora)
	_quando.append(ora)
	return clampf(1.0 - (_quando.size() - 3) / 4.0, 0.0, 1.0)


## Un arco di fulmine fra due punti: il filo grosso, e uno più sottile che si storce per conto suo.
static func arco(fx: Effetti, a: Vector3, b: Vector3, col: Color, grosso := 1.0, durata := 0.24, onde := 2) -> void:
	var lungo := (b - a).length()
	if lungo < 0.1:
		return
	for i in range(onde):
		var mi := MeshInstance3D.new()
		mi.mesh = _nastro()
		var m := ShaderMaterial.new()
		m.shader = SH_ARCO
		m.set_shader_parameter("colore", col)
		m.set_shader_parameter("arriva", b - a)
		m.set_shader_parameter("larga", (0.075 if i == 0 else 0.038) * grosso)
		m.set_shader_parameter("storta", clampf(lungo * 0.26, 0.2, 1.1) * (1.0 if i == 0 else 1.7))
		m.set_shader_parameter("seme", randf() * 90.0)
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = a
		mi.custom_aabb = AABB(Vector3.ZERO, Vector3.ZERO).expand(b - a).grow(1.2)
		fx.add_child(mi)
		fx._anima(m, durata * (1.0 if i == 0 else 0.75), mi)


static var _striscia: ArrayMesh
static func _nastro() -> ArrayMesh:
	if _striscia == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		const PASSI := 28
		for k in range(PASSI + 1):
			for lato: float in [-1.0, 1.0]:
				st.set_uv(Vector2(lato, float(k) / PASSI))
				st.add_vertex(Vector3(lato, 0, float(k)))
		for k in range(PASSI):
			for v: int in [0, 1, 2, 1, 3, 2]:
				st.add_index(k * 2 + v)
		_striscia = st.commit()
	return _striscia


## L'esplosione passa da un nemico all'altro (o un segno ci salta sopra: `piano`). Si vede da dove viene.
static func salto(fx: Effetti, tipo: String, da: Vector3, a: Vector3, piano := false) -> void:
	var col := Segni.vivo(tipo)
	var k := 0.55 if piano else 1.0
	match tipo:
		"statica":
			arco(fx, da, a, col, 0.75 * k, 0.24, 1 if piano else 2)
		"crepa":
			var giu := Vector3(0, -0.9, 0)
			if not piano:
				fx.lastre_linea(da + giu, a + giu, 2, 0.45, col)
			fx.schegge(da.lerp(a, 0.5), 3 if piano else 7, 4.0)
		"marchio":
			fx._guizzo(da + Vector3(0, -1.0, 0), a + Vector3(0, -1.0, 0), Color(0.09, 0.02, 0.08), col)
		"brace":
			fx.scia(da, a, col, 0.9 * k, 0.32)
			fx.fiamme(da.lerp(a, 0.5), col, 5 if piano else 10, (a - da).length() * 0.3, 1.0, 0.45)
		"seme", "petalo":
			fx.raggio_luce(da, a, col, 0.45 * k, 0.32)
			fx.petali(da.lerp(a, 0.5), col, 4 if piano else 9, (a - da).length() * 0.35, 0.8, 0.3, Vector2(0.12, 0.26), false)
		"stella":
			fx.raggio_luce(da, a, col, 0.5 * k, 0.28)
			fx.stelle(da.lerp(a, 0.5), Color(1.0, 0.92, 0.6), 3 if piano else 7, 2.0, 0.5)
		_:
			fx.scia(da, a, col, 0.8 * k, 0.26)


## I segni di un nemico esplodono: `n` quanti erano, `p` il suo petto, `piedi` dove poggia, `largo` quanto è grosso.
static func boato(fx: Effetti, tipo: String, p: Vector3, piedi: Vector3, n: int, largo := 0.6, trema := true) -> void:
	var col := Segni.vivo(tipo)
	var t: Dictionary = Segni.TIPI.get(tipo, Segni.TIPI.taglio)
	var chiaro: Color = t.cuore
	var k := float(clampi(n, 1, 5))
	var pieno := n >= Segni.MAX
	var c := _posto()
	var q := 0.55 + 0.09 * k + 0.25 * largo
	fx.bagliore(p, chiaro, (1.5 + 0.55 * k) * q, 0.16)
	fx.bagliore(p, col, (2.4 + 0.75 * k) * q, 0.34)
	fx.scintille(p, col, int((8 + 6 * k) * (0.4 + 0.6 * c)), 6.0 + 1.4 * k, 0.5, -11.0, 0.2)
	match tipo:
		"statica":
			TecnicheDestriero._saetta_cielo(fx, piedi, col, 13.0, 2.2 + 0.5 * k, 0.30, 0)
			for i in range(1 + int(k * 0.6 * c)):
				var g := randf() * TAU
				arco(fx, p, p + Vector3(sin(g), randf_range(-0.5, 0.6), cos(g)) * (1.1 + 0.28 * k), chiaro, 0.45, 0.2, 1)
		"crepa":
			fx.lastre(piedi, 0.7 + 0.10 * k, 2 + int(3.0 * c), 0.8 + 0.14 * k, 0.65, col)
			fx.schegge(p, int((5 + 4 * k) * (0.4 + 0.6 * c)), 5.0 + k)
			fx.polvere(piedi, 1.0 + 0.15 * k, int(8 + 6 * c))
		"marchio":
			for i in range(int(maxf(2.0, k * (0.4 + 0.6 * c)))):
				var a := TAU * i / k + randf() * 0.4
				fx._dopo(0.03 * i, fx.taglio_ombra.bind(p, a, col, Color(0.08, 0.02, 0.1), 1.9 + 0.25 * k, 2.0, 0.3, randf_range(-1.3, 1.3)))
			fx._dopo(0.05, fx.fumo.bind(p - Vector3(0, 0.3, 0), Color(0.08, 0.02, 0.1), 3 + int(k * c), 0.4 + 0.12 * k, 0.8, 1.2, 0.5))
		"brace":
			fx.fiamme(piedi, col, int((8 + 5 * k) * (0.4 + 0.6 * c)), 0.45 + 0.12 * k, 1.6 + 0.35 * k, 0.6)
			fx.fiamme(p, Color(1.0, 0.75, 0.3), int((4 + 3 * k) * (0.4 + 0.6 * c)), 0.3 + 0.1 * k, 1.0, 0.45)
			fx.fumo(p + Vector3(0, 0.6, 0), Color(0.12, 0.07, 0.05), int(2 + 3 * c), 0.6, 0.9, 1.2, 0.9)
		"seme":
			Tecniche._sboccia(fx, piedi, col, chiaro, 4 + int(minf(k, 5.0)), 0.55 + 0.14 * k, 0.85)
			fx.petali(p, col, int((6 + 3 * k) * (0.4 + 0.6 * c)), 0.5, 1.3, 0.5, Vector2(0.14, 0.30), false, chiaro)
		"petalo":
			fx.petali(p, col, int((8 + 4 * k) * (0.4 + 0.6 * c)), 0.5, 1.2, 0.8, Vector2(0.14, 0.32), false, chiaro)
		"stella":
			for i in range(int(maxf(1.0, k * (0.35 + 0.65 * c)))):
				var g := TAU * i / k + 0.5
				var da := p + Vector3(sin(g) * 1.3, 4.6 + 0.5 * i, cos(g) * 1.3)
				fx._dopo(0.035 * i, func() -> void: Tecniche._scheggia_vola(fx, da, p, Color(1.0, 0.82, 0.38), chiaro, 0.8, 34.0))
			fx._dopo(0.14, fx.stelle.bind(p, Color(1.0, 0.90, 0.55), int(4 + 2 * k * c), 3.5, 0.7))
			fx._dopo(0.13, fx.bagliore.bind(p, Color(1.0, 0.92, 0.66), 1.4 + 0.5 * k, 0.2))
		_:
			for i in range(int(maxf(2.0, k * 0.7))):
				fx._dopo(0.03 * i, fx.taglio.bind(p, TAU * i / k + randf(), col, 2.0 + 0.2 * k, 2.2, 0.24, randf_range(-1.2, 1.2), 0.6))
	if pieno:          # cinque segni: anche l'aria si sposta
		fx.scintille(p, chiaro, int(10 + 14 * c), 13.0, 0.35, -4.0, 0.16)
		if c > 0.3:
			fx.lampo(p, col, 7.0, 10.0, 0.24)
	if trema:
		fx.scuoti((0.10 + 0.07 * k) * (0.35 + 0.65 * c))


## Chi muore segnato scoppia: quello che aveva addosso se ne va in tutte le direzioni fino a `r` metri.
static func morto(fx: Effetti, tipo: String, piedi: Vector3, alto: float, n: int, r: float) -> void:
	var p := piedi + Vector3(0, alto * 0.45, 0)
	var col := Segni.vivo(tipo)
	var chiaro: Color = (Segni.TIPI.get(tipo, Segni.TIPI.taglio) as Dictionary).cuore
	var k := float(clampi(n, 1, 5))
	var c := _posto()
	fx.bagliore(p, chiaro, r * 0.62, 0.14)
	fx.bagliore(p, col, r * 0.95, 0.36)
	fx.scintille(p, col, int((14 + 5 * k) * (0.4 + 0.6 * c)), 9.0 + k, 0.55, -10.0, 0.24)
	# schegge di luce che partono basse in tutte le direzioni: dicono fin dove arriva (un anello era un cerchio disegnato)
	for i in range(int(5 + 5 * c)):
		var g := TAU * i / (5 + int(5 * c)) + randf() * 0.4
		var via := Vector3(sin(g), randf_range(-0.05, 0.22), cos(g))
		fx.scia_aria(p + via * r * 0.18, p + via * r * randf_range(0.8, 1.0), chiaro if i % 3 == 0 else col, 0.30, 0.3)
	match tipo:
		"statica":
			for i in range(3 + int(3 * c)):
				var g := TAU * i / 6.0 + randf() * 0.7
				arco(fx, p, p + Vector3(sin(g) * r * 0.8, randf_range(-0.7, 0.7), cos(g) * r * 0.8), chiaro if i % 2 == 0 else col, 0.6, 0.26, 1)
		"crepa":
			fx.schegge(p, int(10 + 12 * c), 9.0)
			fx.lastre(piedi, r * 0.36, 3 + int(3 * c), 1.1, 0.7, col)
		"marchio":
			fx.fumo(p, Color(0.09, 0.02, 0.10), int(6 + 8 * c), r * 0.3, 0.9, 1.7, 0.6)
			for i in range(2 + int(2 * c)):
				fx.taglio_ombra(p, TAU * i / 4.0 + randf(), col, Color(0.08, 0.02, 0.1), r * 0.75, 2.4, 0.32, randf_range(-0.9, 0.9))
		"brace":
			fx.fiamme(piedi, col, int(16 + 16 * c), r * 0.42, 2.4, 0.65)
			fx.fumo(p + Vector3(0, 0.8, 0), Color(0.12, 0.07, 0.05), int(4 + 4 * c), r * 0.3, 1.0, 1.7, 1.0)
		"seme":
			Tecniche._sboccia(fx, piedi, col, chiaro, 8, r * 0.36, 1.0)
			fx.petali(p, col, int(14 + 14 * c), r * 0.3, 1.5, 0.7, Vector2(0.16, 0.34), false, chiaro)
		"petalo":
			fx.petali(p, col, int(18 + 16 * c), r * 0.3, 1.4, 0.8, Vector2(0.16, 0.34), false, chiaro)
		"stella":
			fx.stelle(p, Color(1.0, 0.90, 0.55), int(12 + 12 * c), 7.0, 0.8)
			for i in range(int(2 + 3 * c)):
				var g := TAU * i / 5.0 + randf()
				Tecniche._scheggia_vola(fx, p, p + Vector3(sin(g) * r * 0.85, 0.3, cos(g) * r * 0.85), col, chiaro, 0.7, 16.0)
		_:
			for i in range(3):
				fx.taglio(p, TAU * i / 3.0 + randf(), col, r * 0.7, 2.6, 0.28, randf_range(-0.8, 0.8), 0.6)
	fx.scuoti(0.12 + 0.22 * c)


# ====================================================================== una luce che torna a chi gioca
## Una goccia di luce con la coda: si alza, gira al largo e si tuffa nel petto di `chi`. Lo scudo di schegge, la cura dei loti, i petali del guaritore, i lumi raccolti.
static func torna(fx: Effetti, da: Vector3, verso: float, chi: Entita, col: Color, dura := 0.62, grossa := 0.075, arrivo := Callable()) -> void:
	if chi == null or not is_instance_valid(chi):
		return
	var n := LuceTorna.new()
	n.fx = fx
	n.chi = chi
	n.col = col
	n.da = da
	n.dura = dura
	n.grossa = grossa
	n.arrivo = arrivo
	n.largo = da + Vector3(sin(verso) * 1.9, 1.7 + 0.35 * sin(verso * 2.0), cos(verso) * 1.9)
	n.position = da
	fx.add_child(n)


class LuceTorna:
	extends Node3D
	var fx: Effetti
	var chi: Entita
	var col := Color.WHITE
	var da := Vector3.ZERO
	var largo := Vector3.ZERO
	var dura := 0.62
	var grossa := 0.075
	var arrivo := Callable()
	var _t := 0.0

	func _ready() -> void:
		var mi := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = grossa
		s.height = grossa * 3.0
		s.radial_segments = 14
		s.rings = 7
		mi.mesh = s
		var m := Tecniche.mat(col, col.lightened(0.22), 0.8, 1.5, 1.1 / grossa)
		m.set_shader_parameter("fase", 0.3)
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		Tecniche.coda_luce(self, col, col.lightened(0.35), grossa * 17.0, grossa * 2.8, grossa * 0.4)

	func _process(dt: float) -> void:
		if not is_instance_valid(chi) or not is_instance_valid(fx):
			queue_free()
			return
		_t += dt / dura
		var casa := chi.petto()
		if _t >= 1.0:
			fx.bagliore(casa, col, 1.1, 0.2)
			fx.scintille(casa, col, 5, 3.4, 0.32)
			if arrivo.is_valid():
				arrivo.call()
			queue_free()
			return
		var u := _t * (0.55 + 0.45 * _t * _t)          # si stacca piano, arriva di corsa
		var qui := da.lerp(largo, u).lerp(largo.lerp(casa, u), u)
		var corsa := qui - position
		position = qui
		if corsa.length() > 0.004:
			basis = Tecniche.base(corsa, Vector3.UP)
