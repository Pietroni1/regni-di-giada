class_name ViaArco
extends RefCounted
## La Via dell'Arco (shared/vie.js): frecce che restano. Piantate nei nemici (Addosso) e per terra (ATerra), il Richiamo che le strappa tutte insieme,
## il laccio dell'Ala di Vento, la Luna del Cacciatore, il Cielo Cade. I tiri veri e propri sono in effetti.gd (`_ombra_arco`, `dardo`).
## Qui anche il contagio della Via dei Pugnali.

const SU := Vector3.UP
const ORO := Color(1.0, 0.76, 0.25)
const PENNE := Color(0.60, 0.50, 0.37)
const LUNA := Color(1.0, 0.90, 0.58)

static var _forma: ArrayMesh = null
static var _coltello: ArrayMesh = null
static var _materie := {}


## Una freccia intera, lunga un metro, con la punta nell'origine e l'asta verso +Y: canna, legature, ferro e tre penne in una forma sola (le dipinge freccia.gdshader).
static func forma() -> ArrayMesh:
	if _forma != null:
		return _forma
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_tubo(st, 0.12, 1.0, 0.013, 0.012, 0.0)
	for q: Array in [[0.118, 0.165, 0.0165], [0.672, 0.705, 0.0155], [0.960, 0.985, 0.0150]]:          # le legature: dietro al ferro, prima e dopo le penne
		_tubo(st, q[0], q[1], q[2], q[2], 0.25)
	_ferro(st, 0.095, 0.036, 0.0095, 0.030, 0.014)
	for k in range(3):
		var r := Basis(SU, TAU * k / 3.0)
		var fila: Array = []
		for i in range(8):                           # il contorno di una penna tagliata: bassa verso il ferro, larga verso la cocca
			var v := i / 7.0
			fila.append([0.70 + 0.265 * v, 0.074 * pow(sin(PI * (0.05 + 0.86 * pow(v, 0.75))), 0.55) * (0.55 + 0.45 * v), v])
		for i in range(7):
			var a: Array = fila[i]
			var b: Array = fila[i + 1]
			var ang := [[Vector3(0.010, a[0], 0), 0.0, a[2]], [Vector3(0.010 + a[1], a[0] + 0.030, 0), 1.0, a[2]], [Vector3(0.010 + b[1], b[0] + 0.030, 0), 1.0, b[2]], [Vector3(0.010, b[0], 0), 0.0, b[2]]]
			for j: int in [0, 1, 2, 0, 2, 3]:
				_punto(st, r * (ang[j][0] as Vector3), 1.0, ang[j][1], ang[j][2])
	st.generate_normals()
	_forma = st.commit()
	_forma.surface_set_material(0, materia(ORO))
	return _forma


## Un coltello da lancio: la foglia di ferro, il manico fasciato, l'anello. La punta nell'origine, il resto verso +Y (mezzo metro).
static func coltello() -> ArrayMesh:
	if _coltello != null:
		return _coltello
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_ferro(st, 0.19, 0.046, 0.012, 0.016, 0.11)
	_tubo(st, 0.28, 0.44, 0.015, 0.013, 0.25)
	for i in range(8):                                   # l'anello
		var a := TAU * i / 8.0
		var b := TAU * (i + 1) / 8.0
		for z: float in [-0.006, 0.006]:
			var p := [Vector3(sin(a) * 0.021, 0.465 - cos(a) * 0.021, z), Vector3(sin(a) * 0.033, 0.465 - cos(a) * 0.033, 0), Vector3(sin(b) * 0.033, 0.465 - cos(b) * 0.033, 0), Vector3(sin(b) * 0.021, 0.465 - cos(b) * 0.021, z)]
			for j: int in [0, 1, 2, 0, 2, 3]:
				_punto(st, p[j], 0.5, 1.0 if j in [1, 2] else 0.2, 0.01 * i)
	st.generate_normals()
	_coltello = st.commit()
	_coltello.surface_set_material(0, materia(Color(0.37, 0.50, 0.13)))
	return _coltello


static func _punto(st: SurfaceTool, p: Vector3, parte: float, u: float, v: float) -> void:
	st.set_color(Color(parte, 0, 0))
	st.set_uv(Vector2(u, v))
	st.add_vertex(p)


## Il ferro: una foglia a quattro facce col costolone in mezzo, due barbe (`barba`: quanto sono strette) e il codolo lungo `coda`.
static func _ferro(st: SurfaceTool, lungo: float, largo: float, spesso: float, barba: float, coda: float) -> void:
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var punta := Vector3.ZERO
			var mezzo := Vector3(0, lungo * 0.62, sz * spesso)
			var spalla := Vector3(sx * largo, lungo * 0.84, 0)
			var dietro := Vector3(sx * barba, lungo * 1.16, 0)
			var collo := Vector3(0, lungo * 1.02, sz * spesso)
			var fondo := Vector3(sx * 0.011, lungo * 1.02 + coda, 0)
			var fondo_z := Vector3(0, lungo * 1.02 + coda, sz * 0.011)
			for q: Array in [[punta, 0.95], [spalla, 1.0], [mezzo, 0.0], [spalla, 1.0], [collo, 0.0], [mezzo, 0.0], [spalla, 1.0], [dietro, 0.9], [collo, 0.0], [dietro, 0.3], [fondo, 0.3], [fondo_z, 0.0], [dietro, 0.3], [fondo_z, 0.0], [collo, 0.0]]:
				_punto(st, q[0], 0.5, q[1], (q[0] as Vector3).y)


static func _tubo(st: SurfaceTool, y0: float, y1: float, r0: float, r1: float, parte: float) -> void:
	for i in range(6):
		var a := TAU * i / 6.0
		var b := TAU * (i + 1) / 6.0
		var p := [Vector3(cos(a) * r0, y0, sin(a) * r0), Vector3(cos(b) * r0, y0, sin(b) * r0), Vector3(cos(b) * r1, y1, sin(b) * r1), Vector3(cos(a) * r1, y1, sin(a) * r1)]
		for q: int in [0, 2, 1, 0, 3, 2]:
			_punto(st, p[q], parte, (i + (1.0 if q in [1, 2] else 0.0)) / 6.0, y1 if q >= 2 else y0)


## Il materiale di frecce e coltelli, con la brace del colore di chi li tira.
static func materia(colore: Color) -> ShaderMaterial:
	var k := colore.to_html(false)
	if not _materie.has(k):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shader/freccia.gdshader")
		m.set_shader_parameter("brace", colore)
		_materie[k] = m
	return _materie[k]


static func freccia(gen: Node, scala := 1.0, colore := ORO, lama := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = coltello() if lama else forma()
	mi.material_override = materia(colore)
	mi.scale = Vector3.ONE * scala
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gen.add_child(mi)
	return mi


# ====================================================================== frecce che restano
## Le frecce piantate in un nemico: ognuna da una parte sua, e tremano quando arrivano.
class Addosso:
	extends Node3D
	var _loro: Array[MeshInstance3D] = []

	func quante(n: int, alta: float, largo: float) -> void:
		while _loro.size() > n:
			(_loro.pop_back() as MeshInstance3D).queue_free()
		while _loro.size() < n:
			var i := _loro.size()
			var a := i * 2.39996 + 0.7
			var fuori := (Vector3(cos(a), 0.30 + 0.25 * sin(i * 1.9), sin(a))).normalized()
			var f := ViaArco.freccia(self, clampf(alta * 0.55, 0.9, 2.2))
			var qui := Vector3(0, alta * [0.62, 0.72, 0.48, 0.80, 0.55][i % 5], 0) + Vector3(fuori.x, 0, fuori.z) * largo * 0.28
			f.basis = Tecniche.base(fuori) * Basis.from_scale(f.scale)
			f.position = qui + fuori * 1.6
			var t := f.create_tween()
			t.tween_property(f, "position", qui, 0.05)
			var r := f.rotation
			for k in range(3):
				t.tween_property(f, "rotation", r + Vector3(0, 0, 0.10 / (k + 1) * (1.0 if k % 2 == 0 else -1.0)), 0.05)
			t.tween_property(f, "rotation", r, 0.05)
			_loro.append(f)


## Le frecce piantate per terra: gruppi col loro numero (id del server), che aspettano il Richiamo.
class ATerra:
	extends Node3D
	var gruppi := {}                      # id → { nodo, resto }

	func pianta(id: int, dove: Vector3, n: int, fra: float, resta: float) -> void:
		var g := Node3D.new()
		add_child(g)
		g.global_position = dove
		gruppi[id] = {"nodo": g, "resto": fra + resta}
		for i in range(n):
			var a := i * 2.4 + float(id)
			var f := ViaArco.freccia(g, 1.35)
			var asse := (Vector3.UP + Vector3(cos(a), 0, sin(a)) * randf_range(0.18, 0.45)).normalized()
			var qui := Vector3(cos(a), 0, sin(a)) * (0.0 if n == 1 else 0.28) - asse * 0.16
			f.basis = Tecniche.base(asse) * Basis.from_scale(f.scale)
			f.position = qui + asse * 16.0
			f.visible = false
			var t := f.create_tween()
			t.tween_interval(maxf(0.01, fra - 0.18 + 0.03 * i))
			t.tween_callback(func() -> void: f.visible = true)
			t.tween_property(f, "position", qui, 0.18)

	## Quante ce ne sono piantate adesso.
	func quante() -> int:
		var n := 0
		for id in gruppi:
			n += (gruppi[id].nodo as Node).get_child_count()
		return n

	func togli(id: int) -> void:
		if gruppi.has(id):
			(gruppi[id].nodo as Node3D).queue_free()
			gruppi.erase(id)

	func _process(dt: float) -> void:
		for id in gruppi.keys():
			gruppi[id].resto = float(gruppi[id].resto) - dt
			if float(gruppi[id].resto) <= 0.0:
				togli(id)


static func terra_di(fx: Effetti, chi: int) -> ATerra:
	var nome := "frecce_%d" % chi
	var t := fx.get_node_or_null(nome) as ATerra
	if t == null:
		t = ATerra.new()
		t.name = nome
		fx.add_child(t)
	return t


## Il messaggio `terra` del server: gruppi [id, x, z, quante] che arrivano fra `fra` ms; nessuno = tutte via.
static func a_terra(fx: Effetti, chi: int, m: Dictionary) -> void:
	var t := terra_di(fx, chi)
	var q: Array = m.get("q", [])
	if q.is_empty():
		for id in t.gruppi.keys():
			t.togli(id)
	for v in q:
		t.pianta(int(v[0]), Dati.suolo(float(v[1]), float(v[2])), int(v[3]), float(m.get("fra", 0)) / 1000.0, float(m.get("ms", 14000)) / 1000.0)


# ====================================================================== il Richiamo
## Una freccia che torna: si strappa, si gira e corre dalla punta verso chi l'ha tirata, con la coda di luce.
static func torna(fx: Effetti, da: Vector3, chi: Entita, ritardo: float, scala := 1.3) -> void:
	if ritardo > 0.0:
		fx._dopo(ritardo, torna.bind(fx, da, chi, 0.0, scala))
		return
	if not Tecniche._vivo(chi):
		return
	var f := freccia(fx, scala)
	var meta := chi.petto() + Vector3(0, 0.2, 0)
	var dir := (meta - da).normalized()
	f.global_transform = Transform3D(Tecniche.base(-dir) * Basis.from_scale(Vector3.ONE * scala), da)
	var coda := Node3D.new()
	f.add_child(coda)
	coda.rotation.x = PI                               # la coda di luce parte dalle penne
	coda.position.y = 0.9
	Tecniche.coda_luce(coda, ORO, LUNA, 3.4, 0.30, 0.0, 1.0)
	var tempo := clampf(da.distance_to(meta) / 27.0, 0.14, 0.7)
	var t := f.create_tween()
	var suo: WeakRef = weakref(chi)          # (può sparire durante il volo: una funzione che tiene il nodo si lamenterebbe a ogni fotogramma)
	t.tween_method(func(k: float) -> void:
		var lui := suo.get_ref() as Entita
		if Tecniche._vivo(lui):
			f.global_position = da.lerp(lui.petto() + Vector3(0, 0.2, 0), k) + SU * sin(k * PI) * 0.35, 0.0, 1.0, tempo).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.tween_callback(func() -> void:
		var lui := suo.get_ref() as Entita
		if Tecniche._vivo(lui):
			fx.scintille(lui.petto(), ORO, 5, 3.5, 0.3, -4.0, 0.11)
		f.queue_free())


## Ogni volo: [chi l'aveva addosso (o -id del gruppo a terra), x, z, quante]. Un filo teso a ogni freccia, lo strappo, e tornano tutte.
static func richiamo(fx: Effetti, c: Dictionary) -> void:
	var da: Entita = c.da
	var g: int = c.g
	var mano: Vector3 = c.mano
	var voli: Array = (c.m as Dictionary).get("q", [])
	var terra := terra_di(fx, da.id)
	var parente := fx.get_parent()
	var ents: Dictionary = parente.get("ents") if parente != null and "ents" in parente else {}
	if voli.is_empty() and Tecniche._vivo(c.su):          # al banco di prova
		for q in ents.values():
			if q is Entita and (q as Entita).tipo == "m":
				voli.append([(q as Entita).id, q.x, q.z, 4 if q == c.su else 2])
	fx.bagliore(mano, ORO, 2.2, 0.25)
	var tutte := 0
	for v in voli:
		var id := int(v[0])
		var n := int(v[3])
		var p := Dati.suolo(float(v[1]), float(v[2])) + Vector3(0, 0.6, 0)
		var chi: Variant = ents.get(id)
		if chi is Entita and Tecniche._vivo(chi):
			p = (chi as Entita).petto()
			fx.scintille(p, Color(0.85, 0.05, 0.03), 7 + 3 * n, 7.0, 0.5, -14.0, 0.15)
			fx.taglio(p, atan2(mano.x - p.x, mano.z - p.z), ORO, 1.5 + 0.2 * n, 2.0, 0.22, randf_range(-1.0, 1.0))
		elif id < 0:
			terra.togli(-id)
			fx.polvere(p, 0.4, 5)
		fx.raggio_luce(mano, p, ORO, 0.24, 0.14)          # il filo teso
		for i in range(mini(n, 5)):
			torna(fx, p + Vector3(randf_range(-0.35, 0.35), randf_range(-0.4, 0.5), randf_range(-0.35, 0.35)), da, 0.03 * i + 0.012 * tutte, 1.2 + 0.05 * g)
			tutte += 1
	fx.scuoti(0.2 + 0.05 * mini(tutte, 12))
	fx.petali(mano, PENNE, 8, 0.6, 1.0, 0.4, Vector2(0.07, 0.32))


# ====================================================================== il laccio
class Laccio:
	extends Node3D
	var _t := 0.0
	var resto := 9.0
	var _paletti: Array[MeshInstance3D] = []

	func _ready() -> void:
		var corda := Edifici.mat(Color(0.55, 0.44, 0.28), 0.9)
		var prima := Vector3.ZERO
		for i in range(6):
			var a := TAU * i / 5.0
			var p := Vector3(cos(a), 0, sin(a)) * 1.15
			var alto := Vector3(cos(a) * 1.28, 0.62, sin(a) * 1.28)
			if i < 5:
				var f := ViaArco.freccia(self, 0.85)
				f.basis = Tecniche.base((alto - p).normalized()) * Basis.from_scale(Vector3.ONE * 0.85)
				f.position = p - (alto - p).normalized() * 0.1
				_paletti.append(f)
			if i > 0:                                     # le corde fra un paletto e l'altro, appena sopra terra
				var d := alto - prima
				var c := MeshInstance3D.new()
				var cm := CylinderMesh.new()
				cm.top_radius = 0.016
				cm.bottom_radius = 0.016
				cm.height = d.length()
				cm.radial_segments = 5
				c.mesh = cm
				c.material_override = corda
				c.transform = Transform3D(Tecniche.base(d), (prima + alto) * 0.5)
				c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(c)
			prima = alto

	func _process(dt: float) -> void:
		_t += dt
		if _t > resto:
			queue_free()


## `laccio` del server: con `ms` si tende, con ms = 0 scatta sui nemici `a`.
static func laccio(fx: Effetti, m: Dictionary, presi: Array) -> void:
	var nome := "laccio_%d" % int(m.id)
	var l := fx.get_node_or_null(nome) as Laccio
	if float(m.get("ms", 0)) > 0.0:
		l = Laccio.new()
		l.name = nome
		l.resto = float(m.ms) / 1000.0
		fx.add_child(l)
		l.global_position = Dati.suolo(float(m.x), float(m.z))
		fx.polvere(l.global_position, 1.0, 6)
		return
	if l != null:
		fx.polvere(l.global_position, 1.4, 12)
		l.queue_free()
	for q: Entita in presi:
		var p := q.global_position
		var k := clampf(q.raggio + 0.35, 0.5, 1.6)
		for i in range(3):                                # le corde gli si stringono addosso
			var m2 := Tecniche.mat(ORO, LUNA, 0.7, 1.2, 6.0)
			var n := Node3D.new()
			fx.add_child(n)
			n.global_position = p + Vector3(0, 0.35 + 0.45 * i, 0)
			Tecniche.vesti(Tecniche.Forme.anello(k, 0.028, m2, n, Vector3.ZERO, Vector3(randf_range(-0.2, 0.2), 0, randf_range(-0.2, 0.2)), 26), m2)
			n.scale = Vector3.ONE * 2.2
			n.create_tween().tween_property(n, "scale", Vector3.ONE, 0.14).set_ease(Tween.EASE_IN)
			fx._anima(m2, 1.6, n)
		fx.scintille(q.petto(), ORO, 14, 5.0, 0.4, -10.0, 0.12)
	fx.scuoti(0.3)


# ====================================================================== Luna del Cacciatore e Il Cielo Cade
## Una falce di luna grande dietro la testa: chi gioca la vede alle spalle del personaggio.
static func emblema_luna(chi: Node3D, durata: float) -> void:
	var n := Node3D.new()
	n.position = Vector3(0, 2.2, 0)
	chi.add_child(n)
	var dietro := TecnicheMorte.DietroLaTesta.new()
	n.add_child(dietro)
	var m := Tecniche.mat(LUNA, Color(1.0, 0.98, 0.88), 0.85, 0.7, 1.6, 0.5)
	# pietra di luna vecchia, coi licheni, e solo il filo che scotta (di luce piena, di giorno, era plastica gialla)
	for p: Array in [["ferro", 1.0], ["strato", 1.0], ["materia", Vector3(0.46, 0.38, 0.25)], ["sporco", Vector3(0.085, 0.068, 0.030)]]:
		m.set_shader_parameter(p[0], p[1])
	var st: Array = []
	for i in range(33):                                    # una falce di luna: la pancia fuori, le punte che si cercano
		var an := lerpf(-2.45, 2.45, i / 32.0)
		var w := pow(cos(an * 0.62), 0.9) * 0.46
		st.append([Vector2(sin(an), -cos(an)) * 1.2, w * 0.18, w * 0.82, 0.14 * cos(an * 0.6)])
	var l := Tecniche.Forme.lama_curva(st, m, dietro)
	l.rotation.z = -0.5
	Tecniche.vesti(dietro, m)
	Tecniche.tieni(n, m, durata)


static func accendi_luna(fx: Effetti, c: Dictionary) -> void:
	var qui: Vector3 = c.qui
	var petto := qui + Vector3(0, 1.2, 0)
	Tecniche.onda(fx, petto, SU, LUNA, Color.WHITE, 0.5, 4.2, 0.5, 0.04)
	for i in range(12):                                    # una corona di frecce di luce sale tutt'attorno
		var a := TAU * i / 12.0
		var p := Dati.suolo(qui.x + cos(a) * 1.7, qui.z + sin(a) * 1.7)
		fx._dopo(0.015 * i, fx.dardo.bind(p, p + Vector3(cos(a) * 1.4, 11.0, sin(a) * 1.4), LUNA, 26.0, "freccia", Callable(), 1.5))
	fx.petali(petto, PENNE, 26, 1.0, 1.4, 1.2, Vector2(0.09, 0.42))
	fx.colonna(qui, LUNA, 1.1, 9.0, 0.7)


## Una freccia sola sale e il cielo risponde: scrosci fitti, e in ogni scroscio tre aste grandi come alberi che si piantano e restano finché non tornano.
static func cielo_cade(fx: Effetti, c: Dictionary) -> void:
	var sk: Dictionary = c.sk
	var la: Vector3 = c.la
	var R := float(sk.get("radius", 8.0))
	var onde := int(sk.get("waves", 4))
	var passo := float(sk.get("waveGap", 0.4))
	var mano: Vector3 = c.mano
	var cima := la + SU * 17.0
	fx.dardo(mano, cima, LUNA, 90.0, "freccia", fx.bagliore.bind(cima, LUNA, 9.0, 0.5), 2.6)
	fx.fumo(cima - SU * 2.0, Color(0.20, 0.17, 0.14), 26, R * 0.9, 2.4, 5.0, -0.3)
	fx.lampo(la + SU * 8.0, LUNA, 6.0, 26.0, onde * passo + 0.6)
	var grandi: Array = []
	for i in range(onde):
		var t := 0.24 + passo * i
		fx._dopo(t - 0.12, fx._scroscio.bind(la, R, ORO, PENNE, 22, true))
		for k in range(3):
			var a := TAU * (k / 3.0) + i * 1.1
			var p := Dati.suolo(la.x + cos(a) * R * (0.35 + 0.16 * i), la.z + sin(a) * R * (0.35 + 0.16 * i))
			fx._dopo(t - 0.12 + 0.03 * k, _asta_grande.bind(fx, p, t, 0.24 + passo * onde))
	fx._dopo(0.24, fx.scuoti.bind(0.7))


static func _asta_grande(fx: Effetti, p: Vector3, nata: float, fine: float) -> void:
	var f := freccia(fx, 5.2)
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var asse := (SU + Vector3(randf_range(-0.22, 0.22), 0, randf_range(-0.22, 0.22))).normalized()
	f.global_transform = Transform3D(Tecniche.base(asse) * Basis.from_scale(Vector3.ONE * 5.2), p + asse * 24.0)
	var t := f.create_tween()
	t.tween_property(f, "global_position", p - asse * 0.7, 0.13)
	t.tween_callback(func() -> void:
		fx.lastre(p, 1.3, 6, 0.9, 0.7, Color.BLACK)
		fx.schianto_polvere(p, 1.6, true)
		fx.scuoti(0.35))
	t.tween_interval(maxf(0.1, fine - nata))
	t.tween_property(f, "global_position", p + asse * 26.0, 0.32).set_ease(Tween.EASE_IN)
	t.tween_callback(f.queue_free)


# ====================================================================== Via dei Pugnali: il contagio
## Il Morso ha ucciso: dal caduto il veleno salta addosso ai vicini, come serpi.
static func contagio(fx: Effetti, m: Dictionary, presi: Array) -> void:
	var p := Dati.suolo(float(m.x), float(m.z)) + Vector3(0, 0.8, 0)
	var acido := Color(0.37, 0.50, 0.13)
	fx.nube(p, 1.9, 1.3, Color(0.24, 0.08, 0.34), acido)
	fx.gocce(p, acido, 22)
	for q: Entita in presi:
		for i in range(5):
			fx._dopo(0.035 * i, TecnicheMorte.goccia_torna.bind(fx, p, q, acido.darkened(0.08 * i)))
		fx._dopo(0.5, fx.gocce.bind(q.petto(), acido, 8))
