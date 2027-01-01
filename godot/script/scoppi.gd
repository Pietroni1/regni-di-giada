class_name Scoppi
extends RefCounted
## Chi cade carico scoppia addosso ai vicini, e li carica (regole: server/mano.js; perché: note/mano.md). Ogni carica scoppia a modo suo, con cose vere, mai cerchi a terra:
##   statica  Via del Fulmine: la folgore che aveva addosso salta fuori in tutte le direzioni       marchio  Via dei Pugnali: gli artigli si aprono e il fumo se lo mangia
##   sangue   Via del Salasso: il suo sangue esce in una corona di spine, e un filo torna a chi l'ha versato
## In un branco ne scoppiano dieci in un secondo: dal quarto insieme in poi ognuno costa molto meno (`_posto`), e la visuale trema una volta sola.
## Qui stanno anche gli attrezzi che servono ad altri: `arco` (un fulmine fra due punti) e `torna` (una luce che va da chi l'ha guadagnata).

const SH_ARCO := preload("res://shader/fx_arco.gdshader")
const SH_LUME := preload("res://shader/fx_lume.gdshader")
const TIPI := {          # [colore, chiaro]
	"statica": [Color(0.24, 0.43, 0.66), Color(0.64, 0.75, 0.80)],
	"marchio": [Color(0.66, 0.15, 0.25), Color(0.66, 0.46, 0.53)],
	"sangue": [Color(0.95, 0.05, 0.04), Color(1.0, 0.42, 0.30)],
}

static var _quando: Array[float] = []          # gli scoppi dell'ultimo mezzo secondo


static func vivo(tipo: String) -> Color:
	return (TIPI.get(tipo, TIPI.statica) as Array)[0]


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


## Chi cade carico scoppia: quello che aveva addosso se ne va in tutte le direzioni fino a `r` metri. `n`: quanto ne aveva, 1-5; `chi`: di chi era la carica.
static func morto(fx: Effetti, tipo: String, piedi: Vector3, alto: float, n: int, r: float, chi: Entita = null) -> void:
	var p := piedi + Vector3(0, alto * 0.45, 0)
	var col := vivo(tipo)
	var chiaro: Color = (TIPI.get(tipo, TIPI.statica) as Array)[1]
	var k := float(clampi(n, 1, 5))
	var c := _posto()
	fx.bagliore(p, chiaro, r * 0.55, 0.14)
	fx.bagliore(p, col, r * 0.85, 0.34)
	fx.scintille(p, col, int((14 + 5 * k) * (0.4 + 0.6 * c)), 9.0 + k, 0.55, -10.0, 0.24)
	# schegge di luce che partono basse in tutte le direzioni: dicono fin dove arriva (un anello era un cerchio disegnato)
	for i in range(int(5 + 5 * c)):
		var g := TAU * i / (5 + int(5 * c)) + randf() * 0.4
		var via := Vector3(sin(g), randf_range(-0.05, 0.22), cos(g))
		var giu := Vector3(0, -1.0, 0)          # (`scia` disegna 90 centimetri più in su)
		fx.scia(p + giu + via * r * 0.18, p + giu + via * r * randf_range(0.8, 1.0), chiaro if i % 3 == 0 else col, 0.30, 0.3)
	match tipo:
		"marchio":
			fx.fumo(p, Color(0.09, 0.02, 0.10), int(6 + 8 * c), r * 0.3, 0.9, 1.7, 0.6)
			for i in range(3 + int(3 * c)):
				fx.taglio_ombra(p, TAU * i / 6.0 + randf(), col, Color(0.08, 0.02, 0.1), r * 0.75, 2.4, 0.32, randf_range(-0.9, 0.9))
		"sangue":
			var quante := 5 + int(5 * c)
			for i in range(quante):
				var g := TAU * i / quante + randf() * 0.5
				var fuori := Vector3(sin(g), 0, cos(g))
				var q := Dati.suolo(piedi.x + fuori.x * r * randf_range(0.18, 0.42), piedi.z + fuori.z * r * randf_range(0.18, 0.42))
				fx._dopo(0.012 * i, ViaSangue.spina.bind(fx, q, Vector3.UP * 0.55 + fuori, randf_range(1.5, 2.5) * (0.7 + 0.3 * c), 0.10))
			fx.scintille(p, Color(0.34, 0.01, 0.015), int(10 + 14 * c), 6.0, 0.8, -15.0, 0.26)
			if chi != null and c > 0.2:
				TecnicheMorte.goccia_torna(fx, p, chi, TecnicheMorte.SANGUE)
		_:
			for i in range(3 + int(4 * c)):
				var g := TAU * i / 7.0 + randf() * 0.7
				arco(fx, p, p + Vector3(sin(g) * r * 0.85, randf_range(-0.8, 0.7), cos(g) * r * 0.85), chiaro if i % 2 == 0 else col, 0.75, 0.26, 1 + int(c))
			if c > 0.5:
				fx.lampo(p, col, 5.0, 9.0, 0.22)
	fx.scuoti(0.10 + 0.20 * c)


# ====================================================================== una luce che torna a chi gioca
static var _carboni := {}
static var _foglio: QuadMesh


## Una brace: il carbone spaccato e la sua fiamma, alta `alta` metri. `corre`: vola lungo il suo +Y, la fiamma indietro. Il materiale è uno per colore.
static func brace(col: Color, alta := 0.84, corre := false) -> MeshInstance3D:
	if _foglio == null:
		_foglio = QuadMesh.new()
	var k := "%s/%.2f/%s" % [col.to_html(false), alta, corre]
	if not _carboni.has(k):
		var m := ShaderMaterial.new()
		m.shader = SH_LUME
		m.set_shader_parameter("colore", col)
		m.set_shader_parameter("lati", Vector2(alta * 0.55, alta))
		m.set_shader_parameter("corre", 1.0 if corre else 0.0)
		_carboni[k] = m
	var mi := MeshInstance3D.new()
	mi.mesh = _foglio
	mi.material_override = _carboni[k]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3.ONE * -alta * 0.6, Vector3.ONE * alta * 1.2)
	mi.set_instance_shader_parameter(&"di_suo", randf())
	return mi


## Una goccia di luce con la coda: si alza, gira al largo e si tuffa nel petto di `chi` (i lumi raccolti).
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
		add_child(Scoppi.brace(col, grossa * 7.0, true))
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
