class_name SaleAntiche
extends Sale
## La Cripta nello stile antico (`Antico`): stessa pianta, stessi ostacoli, stesse porte, ma mura a grossi blocchi, archi, lesene, torce e buio. Chiamata da `Cripta._costruisci`.
## Ogni ala ha la sua materia, come le sale comuni di oggi: pietra bruna, ossario, bronzo e giada, lacca rossa, oro, ardesia coi segni accesi.

enum {MURO, ALTO, ZOCCOLO, FREGIO, MASCHERA, TESCHI, OSSARIO, BRONZO, LACCA, CARTA, TESORO, ARDESIA, RUNE, LASTRE, ROTTE, BORDO, EMBLEMA, TERRA, SCACCHI, ASSITO, SOFFITTO, TRAVE,
		FUSTO, FUSTO_L, FERRO, PORTONE, ACQUA, SIGILLO, OSSO, ORO, TELA, BOCCA}
const H := 9.6                       # il soffitto
const FONDO := -7.0                  # l'acqua sotto il ponte
const FUOCO := Color(1.0, 0.70, 0.40)

## Le fasce dei muri di ogni ala: da, a, strato, quanto sporge, spostamento in alto della texture. Poi lesene, pavimento, colonne, conci degli archi.
const PROVE := ["cripta", "omote", "nanashi", "kotoba", "tegata"]          # le Prove con le stanze costruite qui
const VESTI := {
	"": {"fasce": [[0.0, 2.0, ZOCCOLO, 0.12, 0.0], [2.0, 4.4, MURO, 0.0, 0.0], [4.4, 5.6, FREGIO, 0.26, 4.0], [5.6, H, ALTO, 0.0, 0.0]], "lesena": MURO, "pav": LASTRE, "fusto": FUSTO, "concio": MURO},
	"ovest": {"fasce": [[0.0, 0.6, OSSARIO, 0.2, 0.0], [0.6, 4.6, TESCHI, 0.0, 0.6], [4.6, 5.8, FREGIO, 0.26, 4.2], [5.8, H, OSSARIO, 0.0, 0.0]], "lesena": OSSARIO, "pav": TERRA, "fusto": FUSTO, "concio": OSSARIO},
	"centro": {"fasce": [[0.0, 4.0, BRONZO, 0.10, 0.0], [4.0, 4.5, FERRO, 0.28, 0.0], [4.5, H, MURO, 0.0, 0.0]], "lesena": FERRO, "pav": SCACCHI, "fusto": FUSTO, "concio": BRONZO},
	"est": {"fasce": [[0.0, 4.0, LACCA, 0.08, 0.0], [4.0, 4.3, TRAVE, 0.26, 0.0], [4.3, 6.3, CARTA, 0.0, 0.3], [6.3, 6.7, TRAVE, 0.26, 0.0], [6.7, H, ALTO, 0.0, 0.0]], "lesena": TRAVE, "pav": ASSITO, "fusto": FUSTO_L, "concio": LACCA},
	"tesoro": {"fasce": [[0.0, 4.0, TESORO, 0.10, 0.0], [4.0, 5.2, FREGIO, 0.28, 3.6], [5.2, H, ALTO, 0.0, 0.0]], "lesena": MURO, "pav": LASTRE, "fusto": FUSTO, "concio": ORO},
	"boss": {"fasce": [[0.0, 4.4, ARDESIA, 0.0, 0.0], [4.4, 6.4, RUNE, 0.2, 0.4], [6.4, H, ARDESIA, 0.0, 0.0]], "lesena": ARDESIA, "pav": ARDESIA, "fusto": FUSTO_L, "concio": ORO},
}

var _muri: Dictionary = {}           # stanza → Mattoni
var _terre: Dictionary = {}
var _fuochi: Array = []              # [dove, alto, colore (a = quanto è del suo colore)]
var _lumi: Lumi
var _rng := RandomNumberGenerator.new()


func _m(chiave: String) -> Mattoni:
	if not _muri.has(chiave):
		_muri[chiave] = Mattoni.new()
	return _muri[chiave]


func _p(chiave: String) -> Mattoni:
	if not _terre.has(chiave):
		_terre[chiave] = Mattoni.new()
	return _terre[chiave]


func _veste(c: Cripta, s: Dictionary) -> Dictionary:
	return VESTI.get(c._chiave_tema(s), VESTI[""])


static func _v3(p: Vector2, y := 0.0) -> Vector3:
	return Vector3(p.x, y, p.y)


# ------------------------------------------------------------------ tutta la Prova
func costruisci(c: Cripta) -> void:
	_rng.seed = 1997 + c.variante * 7
	_lumi = Lumi.new()
	c.add_child(_lumi)
	for s in c._stanze:
		_pavimento(c, s)
		_soffitto(c, s)
		_stanza(c, s)
	for w in c.composta.walls:
		_parete(c, w)
	for i in range(c._stanze.size()):
		for j in range(i + 1, c._stanze.size()):
			var ov := c._sovrapposizione(c._stanze[i].r, c._stanze[j].r)
			if not ov.is_empty():
				c._varco(c._stanze[i], c._stanze[j], ov)
	for r in c.composta.vuoti:
		_abisso(c, r)
	for o in c.composta.ostacoli:
		c._ostacolo(o)
	for f in c.composta.frane:
		c._frana(f)
	for t in c.composta.pericoli:
		c._pericolo(t)
	c._porte_e_leve()
	c._tesoro_e_ritorni()
	for k: String in _muri:
		(_muri[k] as Mattoni).nodi(c._radice(k), Antico.materia(), Cripta.VISTA + 20.0)
	for k: String in _terre:
		(_terre[k] as Mattoni).nodi(c._radice(k), Antico.materia(true), Cripta.VISTA + 20.0, false)
	_accendi(c, _fuochi, c)


func _accendi(_c: Cripta, fuochi: Array, dove: Node3D) -> void:
	if fuochi.is_empty():
		return
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = q
	mm.instance_count = fuochi.size()
	for i in range(fuochi.size()):
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * float(fuochi[i][1])), fuochi[i][0]))
		mm.set_instance_color(i, fuochi[i][2])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = Antico.fiamma()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dove.add_child(mi)


func _fuoco(p: Vector3, alto := 1.0, colore := Color(1, 0.7, 0.4, 0.0)) -> void:
	_fuochi.append([p, alto, colore])


# ------------------------------------------------------------------ per terra e in alto
func _piastra(b: Mattoni, x1: float, z1: float, x2: float, z2: float, y: float, strato: int, sposta := Vector2.ZERO) -> void:
	if x2 - x1 < 0.02 or z2 - z1 < 0.02:
		return
	b.posa(Vector3.ZERO)
	var nx := maxi(1, ceili((x2 - x1) / 8.0))
	var nz := maxi(1, ceili((z2 - z1) / 8.0))
	for i in range(nx):                              # a quadri: una faccia sola grande quanto la sala prenderebbe le luci di tutta la sala
		for j in range(nz):
			var xa := lerpf(x1, x2, float(i) / nx)
			var xb := lerpf(x1, x2, float(i + 1) / nx)
			var za := lerpf(z1, z2, float(j) / nz)
			var zb := lerpf(z1, z2, float(j + 1) / nz)
			b.quadro(Vector3(xa, y, za), Vector3(xb, y, za), Vector3(xb, y, zb), Vector3(xa, y, zb), strato, PackedVector2Array(), sposta)


func _pavimento(c: Cripta, s: Dictionary) -> void:
	var r := c._rett_pavimento(s)
	var x1 := float(r[0])
	var z1 := float(r[1])
	var x2 := float(r[2])
	var z2 := float(r[3])
	var b := _p(String(s.id))
	var veste := _veste(c, s)
	var tipo := String(s.tipo)
	b.tinta = Color(0.92, 0.92, 0.92)
	_piastra(b, x1, z1, x2, z2, 0.0, int(veste.pav))
	if tipo in ["ponte", "passerella", "cancello"]:
		return
	var stretto := minf(x2 - x1, z2 - z1) < 9.0
	if tipo == "corridoio" or stretto:
		# il corridoio ha una corsia nel mezzo, consumata
		if tipo == "corridoio" and x2 - x1 < z2 - z1:
			_piastra(b, (x1 + x2) * 0.5 - 1.0, z1, (x1 + x2) * 0.5 + 1.0, z2, 0.006, ROTTE)
		elif tipo == "corridoio":
			_piastra(b, x1, (z1 + z2) * 0.5 - 1.0, x2, (z1 + z2) * 0.5 + 1.0, 0.006, ROTTE)
		return
	# il fregio che corre a un metro e mezzo dai muri (due metri, la fascia alta mezza texture)
	var d := 1.4
	var l := 1.62
	b.tinta = Color(0.8, 0.8, 0.8)
	b.posa(Vector3.ZERO)
	var u := func(a: float) -> float: return a * 0.25
	for q in [[x1 + d, z1 + d, x2 - d, 0], [x1 + d, z2 - d - l, x2 - d, 1]]:
		var y := 0.006
		var za: float = q[1]
		b.quadro(Vector3(q[0], y, za), Vector3(q[2], y, za), Vector3(q[2], y, za + l), Vector3(q[0], y, za + l), BORDO,
				PackedVector2Array([Vector2(u.call(q[0]), 0.05), Vector2(u.call(q[2]), 0.05), Vector2(u.call(q[2]), 0.455), Vector2(u.call(q[0]), 0.455)]))
	for xa: float in [x1 + d, x2 - d - l]:
		var y := 0.007
		var za := z1 + d + l
		var zb := z2 - d - l
		b.quadro(Vector3(xa, y, za), Vector3(xa + l, y, za), Vector3(xa + l, y, zb), Vector3(xa, y, zb), BORDO,
				PackedVector2Array([Vector2(u.call(za), 0.05), Vector2(u.call(za), 0.455), Vector2(u.call(zb), 0.455), Vector2(u.call(zb), 0.05)]))
	b.tinta = Color(0.92, 0.92, 0.92)
	if tipo in ["bivio", "boss"] or String(s.id) == "sigilli":
		_loto(b, Vector3((x1 + x2) * 0.5, 0.012, (z1 + z2) * 0.5), 6.0 if tipo == "boss" else 4.0)
	# un tappeto di lastre rotte dove si passa di più, dalla porta al centro
	elif int(veste.pav) == LASTRE:
		for i in range(3):
			var px := _rng.randf_range(x1 + 4.0, x2 - 8.0)
			var pz := _rng.randf_range(z1 + 4.0, z2 - 8.0)
			_piastra(b, snappedf(px, 1.0), snappedf(pz, 1.0), snappedf(px, 1.0) + 4.0, snappedf(pz, 1.0) + 3.0, 0.004, ROTTE)


## Il grande loto: quattro quarti allo specchio. `m`: quanti metri misura ogni quarto.
func _loto(b: Mattoni, p: Vector3, m := 4.0) -> void:
	b.posa(p)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var x0 := -m if sx < 0 else 0.0
			var z0 := -m if sz < 0 else 0.0
			var uv := PackedVector2Array()
			for q: Vector2 in [Vector2(x0, z0), Vector2(x0 + m, z0), Vector2(x0 + m, z0 + m), Vector2(x0, z0 + m)]:
				uv.append(Vector2(1.0 - absf(q.x) / m, 1.0 - absf(q.y) / m) * 0.998 + Vector2(0.001, 0.001))
			b.quadro(Vector3(x0, 0, z0), Vector3(x0 + m, 0, z0), Vector3(x0 + m, 0, z0 + m), Vector3(x0, 0, z0 + m), EMBLEMA, uv)


func _soffitto(c: Cripta, s: Dictionary) -> void:
	var r: Array = s.r
	var x1 := float(r[0])
	var z1 := float(r[1])
	var x2 := float(r[2])
	var z2 := float(r[3])
	if String(s.tipo) == "ponte":
		x1 -= 9.0
		x2 += 11.0
	var b := _m(String(s.id))
	b.grande = true
	b.tinta = Color(0.62, 0.62, 0.62)
	b.posa(Vector3.ZERO)
	b.quadro(Vector3(x1, H, z2), Vector3(x2, H, z2), Vector3(x2, H, z1), Vector3(x1, H, z1), SOFFITTO)
	b.tinta = Color(0.85, 0.85, 0.85)
	if String(s.tipo) == "corridoio":
		b.grande = false
		_archi_corridoio(c, s)
		return
	# travi da parete a parete, per il lato corto
	var lungo_x := x2 - x1 >= z2 - z1
	var quante := maxi(2, int(round((x2 - x1 if lungo_x else z2 - z1) / 6.5)))
	for k in range(1, quante):
		var q := (x1 + (x2 - x1) * k / quante) if lungo_x else (z1 + (z2 - z1) * k / quante)
		if lungo_x:
			b.scatola(Vector3(q, H - 0.45, (z1 + z2) * 0.5), Vector3(0.8, 0.9, z2 - z1), TRAVE, "t")
		else:
			b.scatola(Vector3((x1 + x2) * 0.5, H - 0.45, q), Vector3(x2 - x1, 0.9, 0.8), TRAVE, "t")
	b.grande = false
	b.tinta = Color.WHITE
	# il lampadario di ferro: un cerchio di ceri appeso a una catena
	if minf(x2 - x1, z2 - z1) > 15.0 and String(s.tipo) != "ponte":
		var nx := maxi(1, int(round((x2 - x1) / 24.0)))
		var nz := maxi(1, int(round((z2 - z1) / 24.0)))
		for i in range(nx):
			for j in range(nz):
				_lampadario(c, String(s.id), Vector3(x1 + (i + 0.5) * (x2 - x1) / nx, 5.9, z1 + (j + 0.5) * (z2 - z1) / nz), c._colore_stanza(s))


func _lampadario(_c: Cripta, chiave: String, p: Vector3, col: Color) -> void:
	var b := _m(chiave)
	b.grande = true
	b.posa(p)
	b.scatola(Vector3(0, (H - p.y) * 0.5, 0), Vector3(0.12, H - p.y, 0.12), FERRO, "st")
	for k in range(8):
		var a := k * TAU / 8.0
		b.gira(p + Vector3(sin(a), 0, cos(a)) * 1.5, a)
		b.scatola(Vector3.ZERO, Vector3(1.26, 0.22, 0.14), FERRO, "")
		b.scatola(Vector3(0, 0.27, 0), Vector3(0.13, 0.34, 0.13), OSSO, "s")
		_fuoco(p + Vector3(sin(a), 0.28, cos(a)) * Vector3(1.5, 1.5, 1.5), 0.42)
		if k % 2 == 0:
			b.gira(p + Vector3(sin(a), 0, cos(a)) * 0.75, a)
			b.scatola(Vector3.ZERO, Vector3(0.1, 0.12, 1.5), FERRO, "")
	b.grande = false
	_lumi.metti(p + Vector3(0, -0.5, 0), FUOCO.lerp(col, 0.15), 2.5, 17.0, 0.35)


## Le costole del corridoio: due lesene e un arco da un muro all'altro.
func _archi_corridoio(c: Cripta, s: Dictionary) -> void:
	var r: Array = s.r
	var lungo_z := float(r[3]) - float(r[1]) >= float(r[2]) - float(r[0])
	var da := float(r[1]) if lungo_z else float(r[0])
	var a := float(r[3]) if lungo_z else float(r[2])
	var mezzo := (float(r[0]) + float(r[2])) * 0.5 if lungo_z else (float(r[1]) + float(r[3])) * 0.5
	var w := ((float(r[2]) - float(r[0])) if lungo_z else (float(r[3]) - float(r[1]))) * 0.5
	var veste := _veste(c, s)
	var b := _m(String(s.id))
	var quanti := maxi(1, int(round((a - da - 2.0) / 5.5)))
	for k in range(quanti):
		var q := da + 1.0 + (k + 0.5) * (a - da - 2.0) / quanti
		b.posa(Vector3(mezzo, 0, q) if lungo_z else Vector3(q, 0, mezzo), Vector3.BACK if lungo_z else Vector3.RIGHT)
		b.tinta = Color(0.95, 0.95, 0.95)
		b.grande = true
		b.arco(w - 0.42, 4.4, 2.0, H, 0.45, -0.45, int(veste.lesena), int(veste.concio))
		b.grande = false
		for lato: float in [-1.0, 1.0]:
			b.scatola(Vector3(lato * (w - 0.21), 2.2, 0), Vector3(0.42, 4.4, 0.9), int(veste.lesena), "st")
			b.scatola(Vector3(lato * (w - 0.27), 0.3, 0), Vector3(0.54, 0.6, 1.1), ZOCCOLO)
			b.scatola(Vector3(lato * (w - 0.29), 4.42, 0), Vector3(0.58, 0.34, 1.14), int(veste.concio), "")
		if k % 2 == 0 or quanti < 3:
			for lato: float in [-1.0, 1.0]:
				var n := Vector3(-lato, 0, 0) if lungo_z else Vector3(0, 0, -lato)
				var o := Vector3(mezzo + lato * (w - 0.42), 0, q) if lungo_z else Vector3(q, 0, mezzo + lato * (w - 0.42))
				_torcia(_m(String(s.id)), o, n, 0.0, 2.7, 1.0 if lato > 0 else 0.0)


## Una torcia: staffa, coppa, fuoco. `luce` 0: solo il fuoco (la luce la fa quella di fronte).
func _torcia(b: Mattoni, o: Vector3, n: Vector3, x: float, y: float, luce := 1.0, colore := Color(1, 0.7, 0.4, 0.0), grossa := 1.0) -> void:
	b.posa(o, n)
	b.tinta = Color(1.25, 1.25, 1.25)
	b.scatola(Vector3(x, y - 0.1, 0.05), Vector3(0.26, 0.7, 0.1) * grossa, FERRO, "")
	b.scatola(Vector3(x, y - 0.22, 0.24 * grossa), Vector3(0.1, 0.1, 0.42) * grossa, FERRO, "")
	b.prisma(Vector3(x, 0, 0.42 * grossa), 0.07 * grossa, 0.21 * grossa, y - 0.32 * grossa, y + 0.14 * grossa, FERRO, 6, 0.0, -1, true)
	b.tinta = Color.WHITE
	var p := b._t * Vector3(x, y + 0.02, 0.42 * grossa)
	_fuoco(p, 1.05 * grossa, colore)
	if luce > 0.0:
		_lumi.metti(b._t * Vector3(x, y + 0.75, 0.95 * grossa), FUOCO if colore.a < 0.5 else Color(colore.r, colore.g, colore.b).lerp(Color.WHITE, 0.2), 2.5 * luce, 10.5 * sqrt(grossa), 1.0)


# ------------------------------------------------------------------ le pareti
func _parete(c: Cripta, w: Array) -> void:
	var a := Vector2(float(w[0]), float(w[1]))
	var b := Vector2(float(w[2]), float(w[3]))
	var tipo := int(w[4]) if w.size() > 4 else 0
	var oriz := absf(a.y - b.y) < 0.01
	var centro := (a + b) * 0.5
	var n := Vector2(0, 1) if oriz else Vector2(1, 0)
	var lung := a.distance_to(b)
	if tipo == 2:
		if not c._in_vuoto(centro + n * 0.6):
			n = -n
		var g := _m("vuoti")
		g.posa(_v3(centro), _v3(n))
		g.tinta = Color(0.8, 0.8, 0.8)
		g.faccia(-lung * 0.5, FONDO - 1.0, lung * 0.5, H, 0.0, ALTO)
		return
	var st := c._stanza_a(centro + n * 0.6)
	if st.is_empty():
		n = -n
		st = c._stanza_a(centro + n * 0.6)
	var m := _m(String(st.get("id", "resto")))
	m.posa(_v3(centro), _v3(n))
	m.tinta = Color.WHITE
	if tipo == 1:
		_sponda(m, lung)
		return
	_muro_vestito(c, m, st, _v3(centro), _v3(n), lung)


## La sponda sull'abisso: un muretto coi pilastrini, e il fianco del pavimento che scende nel buio.
func _sponda(m: Mattoni, lung: float) -> void:
	m.scatola(Vector3(0, 0.45, -0.05), Vector3(lung, 0.9, 0.42), MURO)
	m.scatola(Vector3(0, 0.98, -0.05), Vector3(lung, 0.18, 0.6), ZOCCOLO, "")
	m.scatola(Vector3(0, FONDO * 0.5 - 0.5, 0.35), Vector3(lung, absf(FONDO) + 1.0, 1.2), ALTO, "st")
	# (dal vuoto si vede il dietro: la scatola lo ha)
	var q := maxi(1, int(round(lung / 3.4)))
	for k in range(q + 1):
		var x := -lung * 0.5 + lung * k / q
		m.scatola(Vector3(x, 0.7, -0.05), Vector3(0.62, 1.4, 0.66), MURO)
		m.prisma(Vector3(x, 0, -0.05), 0.46, 0.05, 1.4, 1.75, ZOCCOLO, 4)


func _muro_vestito(c: Cripta, m: Mattoni, st: Dictionary, o: Vector3, n: Vector3, lung: float) -> void:
	var veste := _veste(c, st)
	var chiave := c._chiave_tema(st)
	var corridoio := String(st.tipo) in ["corridoio", "cancello"]
	var mezzo := lung * 0.5
	var campate := 1 if corridoio else maxi(1, int(round(lung / 6.6)))
	var passo := lung / campate
	var ingresso := String(st.tipo) == "ingresso" and absf(o.z - float(st.r[1])) < 0.1
	var caso := int(absf(o.x) * 3.0 + absf(o.z) * 7.0)
	for k in range(campate):
		var x0 := -mezzo + passo * k
		var x1 := x0 + passo
		var xc := (x0 + x1) * 0.5
		var che := (k + caso) % 3
		if corridoio or passo < 4.2 or (chiave == "est" and che == 2):
			che = -1
		var nicchia := che == 2 and not (ingresso and absf(xc) < 4.0)
		for f: Array in veste.fasce:
			var y0: float = f[0]
			var y1: float = f[1]
			var z: float = f[3]
			var sposta := Vector2(0, float(f[4]))
			m.tinta = Color.WHITE if y1 < 7.0 else Color(0.8, 0.8, 0.8)
			for pezzo: Array in ([[x0, xc - 1.25], [xc + 1.25, x1]] if nicchia and y0 < 4.3 else [[x0, x1]]):
				if nicchia and y1 > 4.35 and y0 < 4.3:                          # sopra la nicchia il muro torna intero
					m.faccia(xc - 1.25, 4.3, xc + 1.25, y1, z, int(f[2]), sposta)
				m.faccia(pezzo[0], y0, pezzo[1], y1, z, int(f[2]), sposta)
				if z > 0.01 and y1 < H - 0.1:                                    # la mensola di sopra, e il fianco verso la nicchia
					m.quadro(Vector3(pezzo[0], y1 + z * 0.35, 0), Vector3(pezzo[1], y1 + z * 0.35, 0), Vector3(pezzo[1], y1, z), Vector3(pezzo[0], y1, z), int(f[2]))
				if z > 0.2:
					m.quadro(Vector3(pezzo[0], y0, z), Vector3(pezzo[1], y0, z), Vector3(pezzo[1], y0, 0), Vector3(pezzo[0], y0, 0), int(f[2]))
		m.tinta = Color.WHITE
		if nicchia:
			_nicchia(c, m, o, n, xc, chiave, int(veste.concio), k + caso)
		elif che == 0:
			_torcia(m, o, n, xc, 2.9)
			m.posa(o, n)
		elif che == 1 and chiave in ["", "boss", "centro", "tesoro"] and not (ingresso and absf(xc) < 4.0):
			# il volto che mangia la notte, in un riquadro che sporge
			var z := 0.24
			m.scatola(Vector3(xc, 2.55, z * 0.5 + 0.05), Vector3(3.0, 3.0, z), MURO, "d")
			m.quadretto(xc - 1.5, 1.05, xc + 1.5, 4.05, z + 0.06, MASCHERA)
		elif che == 1 and chiave == "est":
			_stendardo(m, xc, 3.9)
		# la lesena fra due campate, con lo zoccolo e la mensola che regge la trave
		if not corridoio and k > 0:
			_lesena(m, x0, int(veste.lesena), int(veste.concio))
		if not corridoio and passo > 5.0 and _rng.randf() < 0.5:
			_cocci(m, xc + _rng.randf_range(1.7, 2.3) * (1.0 if _rng.randf() < 0.5 else -1.0), chiave)
			m.posa(o, n)
	if not corridoio:
		for x: float in [-mezzo + 0.3, mezzo - 0.3]:
			_lesena(m, x, int(veste.lesena), int(veste.concio), 0.6)
	if ingresso:
		_portone_antico(m, o, n)


func _lesena(m: Mattoni, x: float, strato: int, concio: int, larga := 1.0) -> void:
	m.tinta = Color(1.05, 1.05, 1.05)
	m.scatola(Vector3(x, 0.45, 0.33), Vector3(larga + 0.3, 0.9, 0.66), ZOCCOLO, "sd")
	m.scatola(Vector3(x, 3.8, 0.24), Vector3(larga, 5.8, 0.48), strato, "sdt")
	m.scatola(Vector3(x, 6.85, 0.34), Vector3(larga + 0.24, 0.4, 0.68), concio, "d")
	# la mensola: scende di sbieco sotto la trave
	m.grande = true
	var w := larga * 0.4
	m.quadro(Vector3(x - w, H - 0.9, 1.5), Vector3(x + w, H - 0.9, 1.5), Vector3(x + w, 7.05, 0.5), Vector3(x - w, 7.05, 0.5), TRAVE)
	m.quadro(Vector3(x + w, H, 1.5), Vector3(x + w, H, 0.0), Vector3(x + w, 7.05, 0.0), Vector3(x + w, 7.05, 0.5), TRAVE)
	m.quadro(Vector3(x - w, H, 0.0), Vector3(x - w, H, 1.5), Vector3(x - w, 7.05, 0.5), Vector3(x - w, 7.05, 0.0), TRAVE)
	m.grande = false
	m.tinta = Color.WHITE


## La nicchia: un vano vero nel muro, ad arco, con dentro una statua, un'urna o una pila di teschi.
func _nicchia(c: Cripta, m: Mattoni, o: Vector3, n: Vector3, x: float, chiave: String, concio: int, caso: int) -> void:
	var p := o + Vector3.UP.cross(n) * x
	m.posa(p, n)
	var w := 1.25
	var f := -1.3
	m.tinta = Color(0.62, 0.62, 0.62)
	m.faccia(-w, 0.0, w, 4.3, f, OSSARIO if chiave == "ovest" else MURO)
	m.quadro(Vector3(-w, 4.3, 0.0), Vector3(-w, 4.3, f), Vector3(-w, 0, f), Vector3(-w, 0, 0.0), MURO)
	m.quadro(Vector3(w, 4.3, f), Vector3(w, 4.3, 0.0), Vector3(w, 0, 0.0), Vector3(w, 0, f), MURO)
	m.tinta = Color.WHITE
	m.arco(w, 3.2, 0.95, 4.32, 0.02, f, MURO, MURO, 8)
	m.anello(w, 3.2, 0.95, 0.42, 0.3, 0.0, concio, 9)
	for lato: float in [-1.0, 1.0]:
		m.scatola(Vector3(lato * (w + 0.22), 1.6, 0.14), Vector3(0.44, 3.2, 0.30), concio, "sd")
	m.scatola(Vector3(0, 0.35, -0.55), Vector3(2.5, 0.7, 1.5), ZOCCOLO, "s")
	if caso % 2 == 0 or chiave in ["centro", "boss"]:
		var st := c._statua(2.5, chiave == "centro" or chiave == "boss")
		st.position = p + n * -0.55 + Vector3(0, 0.7, 0)
		st.rotation.y = atan2(n.x, n.z)
		c.add_child(st)
	else:
		for k in range(9):
			var q := Vector3((k % 3 - 1) * 0.6 + _rng.randf_range(-0.08, 0.08), 0.95 + (k / 3) * 0.46, -0.55 + _rng.randf_range(-0.1, 0.1))
			m.scatola(q, Vector3(0.5, 0.46, 0.5), OSSO, "d")
			m.quadretto(q.x - 0.25, q.y - 0.23, q.x + 0.25, q.y + 0.23, q.z + 0.26, TESCHI, Rect2(0.42, 0.005, 0.17, 0.225))
	# due ceri ai piedi
	for lato: float in [-1.0, 1.0]:
		m.scatola(Vector3(lato * 0.95, 0.86, -0.05), Vector3(0.14, 0.32, 0.14), OSSO)
		_fuoco(m._t * Vector3(lato * 0.95, 1.0, -0.05), 0.42)
	_lumi.metti(m._t * Vector3(0, 1.5, 0.35), FUOCO, 1.1, 5.0, 0.6)
	m.posa(o, n)


func _stendardo(m: Mattoni, x: float, y: float) -> void:
	m.tinta = Color(1.1, 1.1, 1.1)
	m.scatola(Vector3(x, y + 0.05, 0.42), Vector3(1.9, 0.12, 0.12), FERRO, "")
	for k in range(4):                            # la tela a listelli, l'orlo a punta
		var x0 := x - 0.8 + k * 0.4
		var a := 0.34 + (0.07 if k % 2 == 0 else -0.02)
		var b := 0.34 + (-0.02 if k % 2 == 0 else 0.07)
		var ya := y - 2.9 - (0.55 if k in [2] else (0.3 if k in [1, 3] else 0.0))
		var yb := y - 2.9 - (0.55 if k in [1] else (0.3 if k in [0, 2] else 0.0))
		m.quadro(Vector3(x0, y, a), Vector3(x0 + 0.4, y, b), Vector3(x0 + 0.4, yb, b), Vector3(x0, ya, a), TELA,
				PackedVector2Array([Vector2(k * 0.125, 0.0), Vector2((k + 1) * 0.125, 0.0), Vector2((k + 1) * 0.125, 0.8), Vector2(k * 0.125, 0.8)]))
	m.tinta = Color.WHITE


## La roba contro i muri: urne, un cassone, teschi, blocchi caduti.
func _cocci(m: Mattoni, x: float, chiave: String) -> void:
	var t := m._t
	var q := t * Vector3(x, 0, 0.55)
	match _rng.randi() % 4:
		0:
			_urna(m, q, 0.34, 0.95, BRONZO if chiave == "centro" else LACCA)
			_urna(m, t * Vector3(x + 0.72, 0, 0.42), 0.26, 0.7, TERRA)
		1:
			m.posa(q, t.basis.z)
			m.scatola(Vector3(0, 0.36, -0.05), Vector3(1.3, 0.72, 0.8), TRAVE)
			for lato: float in [-0.45, 0.45]:
				m.scatola(Vector3(lato, 0.37, -0.05), Vector3(0.12, 0.76, 0.84), FERRO)
		2:
			for k in range(4):
				var s := _rng.randf_range(0.24, 0.55)
				m.gira(t * Vector3(x + _rng.randf_range(-0.8, 0.8), s * 0.42, 0.35 + _rng.randf_range(0.0, 0.35)), _rng.randf() * 3.0, Vector3(_rng.randf_range(-0.3, 0.3), 0, _rng.randf_range(-0.3, 0.3)))
				m.scatola(Vector3.ZERO, Vector3(s * 1.4, s, s), MURO, "")
		3:
			for k in range(5):
				var giro := _rng.randf_range(-0.8, 0.8)
				m.posa(t * Vector3(x + (k % 3 - 1) * 0.4, 0.17 + (0.33 if k > 2 else 0.0), 0.38), t.basis.z.rotated(Vector3.UP, giro))
				m.scatola(Vector3.ZERO, Vector3(0.34, 0.34, 0.36), OSSO, "s")
				m.quadretto(-0.17, -0.17, 0.17, 0.17, 0.185, TESCHI, Rect2(0.42, 0.005, 0.17, 0.225))
	m._t = t


func _urna(m: Mattoni, p: Vector3, r: float, h: float, strato: int) -> void:
	m.posa(p)
	m.prisma(Vector3.ZERO, r * 0.55, r, 0.0, h * 0.45, strato, 8, 0.5)
	m.prisma(Vector3.ZERO, r, r * 0.5, h * 0.45, h * 0.85, strato, 8, 0.5)
	m.prisma(Vector3.ZERO, r * 0.5, r * 0.66, h * 0.85, h, FERRO, 8, 0.0, FERRO)


## Il portone della soglia: due battenti di bronzo dentro un arco, e il volto sopra.
func _portone_antico(m: Mattoni, o: Vector3, n: Vector3) -> void:
	m.posa(o, n)
	m.quadretto(-2.0, 0.0, 2.0, 4.0, 0.32, PORTONE)
	m.arco(2.0, 3.0, 1.3, 5.0, 0.55, 0.2, MURO, MURO)
	m.anello(2.0, 3.0, 1.3, 0.6, 0.85, 0.5, BRONZO)
	for lato: float in [-1.0, 1.0]:
		m.scatola(Vector3(lato * 2.35, 1.5, 0.4), Vector3(0.7, 3.0, 0.8), MURO, "sd")
		m.scatola(Vector3(lato * 2.35, 0.3, 0.45), Vector3(0.95, 0.6, 1.0), ZOCCOLO, "sd")
		_torcia(m, o, n, lato * 3.6, 2.9, 1.0, Color(1, 0.7, 0.4, 0.0), 1.35)
		m.posa(o, n)
	m.scatola(Vector3(0, 5.55, 0.45), Vector3(1.7, 1.7, 0.7), MURO, "d")
	m.quadretto(-0.85, 4.7, 0.85, 6.4, 0.82, MASCHERA)


# ------------------------------------------------------------------ i passaggi
func varco(c: Cripta, t: Dictionary, che: Dictionary) -> bool:
	var larg: float = che.larg
	var boss: bool = che.boss
	var veste := _veste(c, che.entra if c._chiave_tema(che.entra) != "" else che.sala)
	var m := _m(String(che.sala.id))
	var o := _v3(t.c)
	var n := _v3(t.n)
	var col: Color = che.colore
	var fuoco := Color(col.r, col.g, col.b, 1.0) if col.a > 0.0 else Color(1, 0.7, 0.4, 0.0)
	m.posa(o, n)
	m.tinta = Color.WHITE
	if che.su_parapetto or (che.sul_vuoto and larg > 7.0):
		for lato: float in [-1.0, 1.0]:
			_braciere(m, o + Vector3.UP.cross(n) * lato * (larg * 0.5 + 0.7) + n * 0.8, 1.0, fuoco)
		return true
	var w := larg * 0.5 - 0.45
	var yi := 3.6 if not boss else 4.2
	var su := 1.5 if not boss else 2.0
	m.grande = true
	m.arco(w, yi, su, H, 0.05, -1.15, int(VESTI[""].lesena) if not boss else ARDESIA, int(veste.concio), 12)
	m.anello(w, yi, su, 0.62, 0.42, 0.0, int(veste.concio), 13)
	for lato: float in [-1.0, 1.0]:
		# gli stipiti, con base e capitello
		m.scatola(Vector3(lato * (w + 0.4), yi * 0.5, -0.35), Vector3(0.8, yi, 1.55), int(veste.concio), "st")
		m.scatola(Vector3(lato * (w + 0.4), 0.4, -0.35), Vector3(1.02, 0.8, 1.8), ZOCCOLO)
		m.scatola(Vector3(lato * (w + 0.4), yi, -0.35), Vector3(1.06, 0.36, 1.84), int(veste.lesena), "")
	# la chiave dell'arco: il volto, che guarda dentro la sala
	var g := 1.5 if boss else 1.15
	m.scatola(Vector3(0, yi + su + 0.35, 0.2), Vector3(g, g, 0.8), MURO, "d")
	m.quadretto(-g * 0.5, yi + su + 0.35 - g * 0.5, g * 0.5, yi + su + 0.35 + g * 0.5, 0.62, MASCHERA)
	m.grande = false
	if col.a > 0.0:
		for lato: float in [-1.0, 1.0]:
			_torcia(m, o, n, lato * (w + 1.55), 3.0, 1.0, fuoco, 1.5 if boss else 1.25)
		m.posa(o, n)
	return true


## Un braciere di ferro su tre gambe.
func _braciere(m: Mattoni, p: Vector3, s := 1.0, colore := Color(1, 0.7, 0.4, 0.0), luce := 1.0) -> void:
	m.tinta = Color(1.2, 1.2, 1.2)
	m.posa(p)
	m.prisma(Vector3.ZERO, 0.5 * s, 0.42 * s, 0.0, 0.18 * s, FERRO, 8, 0.0, FERRO)
	m.prisma(Vector3.ZERO, 0.12 * s, 0.12 * s, 0.18 * s, 0.95 * s, FERRO, 6)
	m.prisma(Vector3.ZERO, 0.16 * s, 0.56 * s, 0.95 * s, 1.35 * s, BRONZO, 8, 0.0, -1, true)
	m.prisma(Vector3.ZERO, 0.60 * s, 0.60 * s, 1.35 * s, 1.45 * s, FERRO, 8, 0.0, FERRO)
	m.tinta = Color.WHITE
	_fuoco(p + Vector3(0, 1.38 * s, 0), 1.7 * s, colore)
	if luce > 0.0:
		_lumi.metti(p + Vector3(0, 2.3 * s, 0), FUOCO if colore.a < 0.5 else Color(colore.r, colore.g, colore.b).lerp(Color.WHITE, 0.2), 2.7 * luce, 12.0, 1.0)


# ------------------------------------------------------------------ l'abisso
func _abisso(c: Cripta, r: Array) -> void:
	var b := Mattoni.new()
	b.quadro(Vector3(float(r[0]) - 2.0, FONDO, float(r[1]) - 2.0), Vector3(float(r[2]) + 2.0, FONDO, float(r[1]) - 2.0), Vector3(float(r[2]) + 2.0, FONDO, float(r[3]) + 2.0), Vector3(float(r[0]) - 2.0, FONDO, float(r[3]) + 2.0), ACQUA)
	b.nodo(c, Antico.acqua(), 0.0, false)
	for i in range(3):
		for lato: float in [0.2, 0.8]:
			_lumi.metti(Vector3(lerpf(float(r[0]), float(r[2]), lato), FONDO + 2.6, lerpf(float(r[1]), float(r[3]), (i + 0.5) / 3.0)), Color(0.25, 0.95, 0.72), 2.0, 12.0, 0.15)
	# due piloni reggono il ponte
	var m := _m("vuoti")
	for s in c._stanze:
		if String(s.tipo) != "ponte":
			continue
		for k in [0.3, 0.7]:
			m.posa(Vector3((float(s.r[0]) + float(s.r[2])) * 0.5, 0, lerpf(float(s.r[1]), float(s.r[3]), k)))
			m.scatola(Vector3(0, FONDO * 0.5 - 0.4, 0), Vector3(float(s.r[2]) - float(s.r[0]) + 1.0, absf(FONDO), 2.2), MURO, "s")


# ------------------------------------------------------------------ ciò che ingombra
func _stanza(c: Cripta, s: Dictionary) -> void:
	if String(s.tipo) == "boss":
		_sala_del_custode(c, s)


func ostacolo(c: Cripta, quale: String, p: Vector3, rg: float, _root: Node3D, col: Color) -> bool:
	var st := c._stanza_a(Vector2(p.x, p.z))
	var chiave := String(st.get("id", "resto"))
	var m := _m(chiave)
	var veste := _veste(c, st)
	m.tinta = Color.WHITE
	m.posa(p)
	match quale:
		"pilastro", "colonna":
			var r := rg * 0.86
			m.scatola(Vector3(0, 0.3, 0), Vector3(rg * 2.0, 0.6, rg * 2.0), ZOCCOLO)
			m.prisma(Vector3.ZERO, rg * 1.02, r, 0.6, 1.0, int(veste.concio), 8)
			m.prisma(Vector3.ZERO, r, r, 1.0, 7.0, int(veste.fusto), 8, 2.0)
			m.prisma(Vector3.ZERO, r, rg * 1.3, 7.0, 7.8, int(veste.concio), 8, 0.0, -1, true)
			m.grande = true
			m.scatola(Vector3(0, 8.25, 0), Vector3(rg * 2.7, 0.9, rg * 2.7), MURO, "t")
			m.scatola(Vector3(0, 9.15, 0), Vector3(rg * 2.0, 0.9, rg * 2.0), TRAVE, "st")
			m.grande = false
			# due torce, una verso il centro della sala
			var centro := Vector3((float(st.r[0]) + float(st.r[2])) * 0.5, 0, (float(st.r[1]) + float(st.r[3])) * 0.5) if not st.is_empty() else p + Vector3.BACK
			var verso := centro - p
			var n := Vector3(signf(verso.x), 0, 0) if absf(verso.x) > absf(verso.z) else Vector3(0, 0, signf(verso.z))
			var proprio := Color(col.r, col.g, col.b, 1.0) if c._chiave_tema(st) == "boss" else Color(1, 0.7, 0.4, 0.0)
			_torcia(m, p + n * r * 0.92, n, 0.0, 3.0, 1.0, proprio, 1.15)
			_torcia(m, p - n * r * 0.92, -n, 0.0, 3.0, 0.8, proprio, 1.15)
			return true
		"sarcofago":
			var lungo_x := _rng.randf() < 0.5
			m.posa(p, Vector3.BACK if lungo_x else Vector3.RIGHT)
			m.scatola(Vector3(0, 0.18, 0), Vector3(3.0, 0.36, 1.7), ZOCCOLO)
			m.scatola(Vector3(0, 0.75, 0), Vector3(2.6, 0.8, 1.3), FREGIO, "s", Vector2(0, 1.2))
			m.scatola(Vector3(0.12, 1.25, 0.08), Vector3(2.8, 0.24, 1.5), MURO, "")
			return true
		"urna":
			_urna(m, p, rg * 0.92, 2.3, LACCA)
			_fuoco(p + Vector3(0, 2.15, 0), 1.7, Color(col.r, col.g, col.b, 1.0))
			_lumi.metti(p + Vector3(0, 3.1, 0), Color(col.r, col.g, col.b).lerp(FUOCO, 0.4), 2.6, 12.0, 1.0)
			return true
		"scrigno", "braciere", "leva":
			return true
	return false


## La sala del Custode: quattro scalini finti disegnati per terra, l'altare in fondo col volto grande quanto un muro, bracieri viola.
func _sala_del_custode(c: Cripta, s: Dictionary) -> void:
	var r: Array = s.r
	var m := _m(String(s.id))
	var x := (float(r[0]) + float(r[2])) * 0.5
	var fondo := float(r[3])
	var viola := Color(0.75, 0.36, 1.0, 1.0)
	var o := Vector3(x, 0, fondo)
	var n := Vector3(0, 0, -1)
	m.posa(o, n)
	# il volto grande: sta al posto delle campate di mezzo
	m.scatola(Vector3(0, 4.4, 0.6), Vector3(8.4, 8.8, 1.2), ARDESIA, "sd")
	m.quadretto(-3.6, 1.2, 3.6, 8.4, 1.24, MASCHERA)
	for lato: float in [-1.0, 1.0]:
		m.scatola(Vector3(lato * 4.6, 4.8, 0.9), Vector3(1.3, H, 1.8), FUSTO_L, "sdt")
		m.scatola(Vector3(lato * 4.6, 0.6, 0.95), Vector3(1.7, 1.2, 2.1), ZOCCOLO, "sd")
		_braciere(m, o + n * 1.5 + Vector3(lato * 2.6, 0, 0), 1.2, viola)
		m.posa(o, n)
	# l'altare
	m.scatola(Vector3(0, 0.55, 1.75), Vector3(2.8, 1.1, 0.9), FREGIO, "sd", Vector2(0, 1.4))
	m.scatola(Vector3(0, 1.17, 1.75), Vector3(3.1, 0.16, 1.1), ORO, "d")
	for k in range(5):
		m.scatola(Vector3(-1.1 + k * 0.55, 1.38, 1.75), Vector3(0.12, 0.28 + 0.12 * (k % 2), 0.12), OSSO)
		_fuoco(m._t * Vector3(-1.1 + k * 0.55, 1.5 + 0.06 * (k % 2), 1.75), 0.4)
	c._chiave = String(s.id)


func pericolo(c: Cripta, tr: Dictionary, _root: Node3D, _col: Color) -> bool:
	var st := c._stanza_a(Vector2(float(tr.x), float(tr.z)))
	var b := _p(String(st.get("id", "resto")))
	b.tinta = Color.WHITE
	b.posa(Vector3(float(tr.x), 0.01, float(tr.z)))
	var g := 2.0
	b.quadro(Vector3(-g, 0, -g), Vector3(g, 0, -g), Vector3(g, 0, g), Vector3(-g, 0, g), BOCCA, PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]))
	# il telaio della grata sporge dalle assi: tre dita di ferro vero, un angolo si è alzato
	var l := 1.11
	for k in range(4):
		b.gira(Vector3(float(tr.x), 0.03, float(tr.z)), k * PI * 0.5, Vector3(0.03 if k == 1 else 0.0, 0, 0))
		b.scatola(Vector3(0, 0, l), Vector3(l * 2.0 + 0.17, 0.09, 0.17), FERRO, "")
	return true


func frana(c: Cripta, _f: Dictionary, t: Dictionary, _col: Color) -> bool:
	var larg: float = t.lung
	var m := _m(String(c._stanza_a(t.c + t.n * 1.2).get("id", "resto")))
	var o := _v3(t.c)
	var n := _v3(t.n)
	m.posa(o, n)
	m.tinta = Color(0.75, 0.75, 0.75)
	m.faccia(-larg * 0.5, 0, larg * 0.5, H, 0.0, ALTO)
	m.tinta = Color.WHITE
	m.anello(larg * 0.5 - 0.45, 3.6, 1.5, 0.62, 0.42, 0.0, MURO, 13)
	for lato: float in [-1.0, 1.0]:
		m.scatola(Vector3(lato * (larg * 0.5 - 0.05), 1.8, 0.2), Vector3(0.8, 3.6, 0.45), MURO, "sd")
	for k in range(26):
		var s := _rng.randf_range(0.45, 1.25)
		var x := _rng.randf_range(-larg * 0.42, larg * 0.42)
		var y := _rng.randf_range(0.1, 3.2) * (1.0 - absf(x) / larg)
		m.gira(o + Vector3.UP.cross(n) * x + n * _rng.randf_range(0.0, 0.55) + Vector3(0, y, 0), _rng.randf() * 3.0, Vector3(_rng.randf_range(-0.4, 0.4), 0, _rng.randf_range(-0.4, 0.4)))
		m.scatola(Vector3.ZERO, Vector3(s * 1.3, s, s), MURO, "")
	return true


func cancello(_c: Cripta, nodo_: Node3D, larg: float, lungo_x: bool, _col: Color) -> bool:
	var m := Mattoni.new()
	m.tinta = Color(1.2, 1.2, 1.2)
	m.posa(Vector3.ZERO, Vector3.BACK if lungo_x else Vector3.RIGHT)
	var q := int(larg / 0.6)
	for k in range(q + 1):
		var x := -larg * 0.5 + 0.3 + k * (larg - 0.6) / q
		m.scatola(Vector3(x, 2.4, 0), Vector3(0.16, 4.8, 0.16), FERRO, "st")
		m.prisma(Vector3(x, 0, 0), 0.16, 0.01, 4.8, 5.2, FERRO, 4)
	for y: float in [0.6, 2.4, 4.2]:
		m.scatola(Vector3(0, y, 0), Vector3(larg - 0.2, 0.22, 0.24), FERRO, "")
	m.scatola(Vector3(0, 2.5, 0), Vector3(1.8, 1.8, 0.34), FERRO, "")
	for z: float in [0.18, -0.18]:
		m.posa(Vector3.ZERO, (Vector3.BACK if lungo_x else Vector3.RIGHT) * signf(z))
		m.quadretto(-0.9, 1.6, 0.9, 3.4, 0.18, SIGILLO)
	m.nodo(nodo_, Antico.materia())
	return true


func tesoro(c: Cripta, p: Vector3, _root: Node3D) -> bool:
	var m := _m(String(c._stanza_a(Vector2(p.x, p.z)).get("id", "resto")))
	m.tinta = Color.WHITE
	m.posa(p)
	m.scatola(Vector3(0, 0.2, 0), Vector3(3.4, 0.4, 2.6), ZOCCOLO)
	m.scatola(Vector3(0, 0.85, 0), Vector3(2.0, 0.9, 1.2), TRAVE)
	for x: float in [-0.75, 0.0, 0.75]:
		m.scatola(Vector3(x, 0.86, 0), Vector3(0.2, 0.94, 1.26), ORO, "s")
	for k in range(8):                                                   # i mucchi d'oro
		var a := k * TAU / 8.0 + 0.3
		m.prisma(Vector3(cos(a) * 2.3, 0, sin(a) * 1.7), _rng.randf_range(0.4, 0.75), 0.06, 0.0, _rng.randf_range(0.2, 0.45), ORO, 7)
	var cop := Node3D.new()
	c.add_child(cop)
	cop.position = p + Vector3(0, 1.3, -0.6)
	var b := Mattoni.new()
	b.scatola(Vector3(0, 0.2, 0.6), Vector3(2.04, 0.4, 1.24), TRAVE, "")
	for x: float in [-0.75, 0.0, 0.75]:
		b.scatola(Vector3(x, 0.2, 0.6), Vector3(0.2, 0.46, 1.3), ORO, "")
	b.nodo(cop, Antico.materia())
	c._mobili["__scrigno"] = [{"nodo": cop, "chiuso": Vector3.ZERO, "aperto": Vector3(-1.25, 0, 0)}]
	var luce := Node3D.new()
	c.add_child(luce)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.8, 0.3)
	l.light_energy = 4.0
	l.omni_range = 9.0
	l.position = p + Vector3(0, 2.0, 0.5)
	luce.add_child(l)
	luce.visible = false
	c._accesi["tes"] = [luce]
	for lato: float in [-1.0, 1.0]:
		_braciere(m, p + Vector3(lato * 3.4, 0, -0.4), 1.0)
	return true


func ritorno(c: Cripta, rt: Dictionary, p: Vector3, _root: Node3D) -> bool:
	var m := _m(String(c._stanza_a(Vector2(p.x, p.z)).get("id", "resto")))
	_braciere(m, p, 1.25, Color.WHITE, 0.0)
	_fuochi.pop_back()                                                   # spento finché non ci si arriva
	var acceso := Node3D.new()
	c.add_child(acceso)
	var azzurro := Color(0.35, 0.75, 1.0, 1.0)
	_accendi(c, [[p + Vector3(0, 1.7, 0), 2.4, azzurro]], acceso)
	var l := OmniLight3D.new()
	l.light_color = azzurro
	l.light_energy = 3.5
	l.omni_range = 12.0
	l.position = p + Vector3(0, 2.8, 0)
	acceso.add_child(l)
	acceso.visible = false
	c._accesi["rit:" + String(rt.id)] = [acceso]
	return true


## Le luci: tremano a scatti, dieci volte al secondo, ognuna con la sua cantilena; fuori portata si spengono, e fanno ombra solo le due più vicine a chi gioca.
class Lumi extends Node3D:
	const CANTI := ["mmnmmommommnonmmonqnmmo", "mmmaamnmmmbmmmnmmmommmanm", "nmonqnmomnmomomno", "mmmmmnmmmmommmmnmmmm"]
	var _luci: Array[OmniLight3D] = []
	var _forza := PackedFloat32Array()
	var _trema := PackedFloat32Array()
	var _tempo := 0.0
	var _ombre := []                         # le due torce più vicine, le sole che fanno ombra

	func metti(p: Vector3, colore: Color, energia: float, raggio: float, trema := 1.0) -> void:
		var l := OmniLight3D.new()
		l.light_color = colore
		l.light_energy = energia
		l.omni_range = raggio
		l.omni_attenuation = 1.15
		l.light_specular = 0.0
		l.shadow_bias = 0.06
		l.position = p
		add_child(l)
		_luci.append(l)
		_forza.append(energia)
		_trema.append(trema)

	func _process(dt: float) -> void:
		_tempo += dt
		var cam := get_viewport().get_camera_3d()
		if cam == null:
			return
		var qui := cam.global_position - cam.global_basis.z * 9.0
		var batte := int(_tempo * 10.0)
		var vicine := [[1e9, -1], [1e9, -1]]
		for i in range(_luci.size()):
			var l := _luci[i]
			var d := l.global_position.distance_squared_to(qui)
			l.visible = d < 44.0 * 44.0
			if not l.visible:
				continue
			var canto: String = CANTI[i % CANTI.size()]
			var k := (canto.unicode_at((batte + i * 5) % canto.length()) - 97) / 12.5
			l.light_energy = _forza[i] * lerpf(1.0, k, 0.55 * _trema[i])
			if _trema[i] > 0.3 and d < vicine[1][0]:
				vicine[1] = [d, i]
				if vicine[1][0] < vicine[0][0]:
					vicine.reverse()
		var ombre := []
		if Impostazioni.qualita >= 1:
			for v: Array in vicine:
				if int(v[1]) >= 0 and float(v[0]) < 26.0 * 26.0:
					ombre.append(int(v[1]))
		for i in _ombre:                       # si tocca solo ciò che cambia: spegnere e riaccendere un'ombra la fa ridisegnare da capo
			if not ombre.has(i):
				_luci[i].shadow_enabled = false
		for i in ombre:
			if not _ombre.has(i):
				_luci[i].shadow_enabled = true
		_ombre = ombre
