class_name BancoMercato
extends Node3D
## Un banco del Mercato delle Lanterne: un carretto a mano fatto coi mattoni e le materie dei villaggi (cantiere.gd), la tela a strisce nei colori di chi vende, la sua insegna, una lanterna, e sopra le
## cose vere che ha in vendita (oggetto_terra.gd). I forestieri girano, perciò il carretto è uguale nei tre regni; ma ognuno ci ha attaccato il suo mestiere (`_di_chi`), e lo si riconosce da lontano.
## Se non c'è nessuno resta il fagotto legato. Chi compra sta verso +z.
##   BancoMercato.crea(ban)      ban = { n nome, s stemma della casata, f chi è (un forestiero), g [{ id, up, r, an }] } come lo manda server/mercato.js, oppure null: vuoto

const K := preload("res://script/cantiere.gd")
const PIANO := 0.93             # quanto è alto il banco, e il gradino di dietro
const GRADINO := 1.17
const VISTA := 90.0
## Le insegne dei forestieri (figura, scudo, campo, segno: shared/casata.js). Chi vende senza una casata ha quella del mercato, la lanterna.
const INSEGNE := {
	"sesamo": [6, 0, 4, 12], "kin": [3, 4, 11, 3], "moneta": [13, 0, 9, 4], "vedova": [4, 0, 0, 8], "cieco": [19, 2, 7, 1], "bottone": [18, 5, 5, 1],
}
const DEL_MERCATO := [7, 0, 2, 1]

static var _fatti := {}         # quello che è già stato costruito: [mesh, fuochi]. Il carro è uno solo per tutti e diciotto i banchi


## Lo stemma che va sull'insegna di un banco.
static func insegna_di(ban: Dictionary) -> Array:
	if ban.get("f") != null:
		return INSEGNE.get(String(ban.f), DEL_MERCATO)
	return ban.s if ban.get("s") is Array else DEL_MERCATO


static func crea(ban) -> BancoMercato:
	var b := BancoMercato.new()
	b._metti("carro", _carro)
	if ban is Dictionary:
		b._apri(ban)
	else:
		b._metti("chiuso", _chiuso)
	return b


func _metti(chiave: String, come: Callable) -> void:
	if not _fatti.has(chiave):
		var c := Cantiere.new()
		c.caso.seed = hash(chiave)
		c.qui()
		come.call(c)
		_fatti[chiave] = [c.mesh(), c.fuochi]
	var mi := MeshInstance3D.new()
	mi.mesh = _fatti[chiave][0]
	mi.material_override = Antico.villaggio()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	mi.visibility_range_end = VISTA
	add_child(mi)
	Cantiere.accendi(_fatti[chiave][1], self)


func _apri(ban: Dictionary) -> void:
	var s: Array = insegna_di(ban)
	var chi := String(ban.f) if ban.get("f") != null else ""
	var campo := _tela(int(s[2]))
	var segno := _tela(int(s[3]))
	_metti("aperto_%d_%d_%s" % [int(s[2]), int(s[3]), chi], func(c: Cantiere) -> void:
		_tenda(c, campo, segno)
		_lanterna(c)
		_di_chi(c, chi))
	var i := Vessillo.crea({"s": s, "g": 1}, "insegna")
	i.position = Vector3(1.52, 2.70, 0.62)
	i.rotation.y = PI / 2.0
	add_child(i)
	# sotto il telo anche di giorno chi vende era una sagoma nera: questa resta accesa a tutte le ore
	var luce := Edifici.luce_notte(Vector3(-0.55, 2.35, 0.10), Color(1.0, 0.74, 0.50), 1.5, 5.0, self)
	luce.shadow_enabled = false
	luce.remove_from_group("luci_notte")
	_merci(ban.get("g", []) if ban.get("g") is Array else [])


# ------------------------------------------------------------------ i pezzi
## La tinta di uno stemma sulla tela grezza (che è chiara: la tinta può solo scurirla), col sole e il fumo delle lanterne che ci hanno messo del loro.
static func _tela(i: int) -> Color:
	var l := Stemma.tinta(i).srgb_to_linear()
	return Color(minf(l.r / 0.30, 1.0), minf(l.g / 0.30, 1.0), minf(l.b / 0.30, 1.0)).lerp(Color(0.40, 0.32, 0.24), 0.24)


## Il pezzo di texture per una lastra di `w` per `h` metri, a un centimetro e mezzo per pixel: queste cose si guardano da vicino, i muri dei villaggi hanno i pixel larghi il doppio.
static func _r(w: float, h: float, u: float, v: float) -> Rect2:
	return Rect2(u, v, w / 1.92, h / 1.92)


## Quanto è alta la tela a questa profondità. (Le persone sono alte due metri e venti: con l'orlo sotto i due metri e mezzo, dalla visuale del gioco, chi vende è senza testa.)
static func _falda(z: float) -> float:
	return 3.22 - 0.30 * z


static func _carro(c: Cantiere) -> void:
	# il piano: quattro assi non tutte lunghe uguali; sotto, il cassone con la reggia di ferro
	for k in 4:
		var z := -0.345 + 0.23 * k
		c.trave(Vector3(-1.29 - 0.03 * (k % 2), PIANO - 0.027 + 0.004 * (k % 2), z), Vector3(1.29 + 0.025 * (k % 3), PIANO - 0.027 + 0.004 * (k % 2), z), 0.222, 0.05, K.TRAVE, Vector2(-1, -1), 2.0)
	for k in 4:
		c.qui(Vector3.ZERO, k * PI * 0.5)
		var w: float = 1.21 if k % 2 == 0 else 0.40
		c.quadretto(-w, 0.56, w, 0.885, 0.40 if k % 2 == 0 else 1.21, K.RITTE, _r(w * 2.0, 0.325, 0.13 * k, 0.43))
		c.ombra(0.55, 0.55, 1.0, 1.0)
		for s: float in [-1.0, 1.0]:
			c.trave(Vector3(s * w, 0.53, (0.40 if k % 2 == 0 else 1.21) + 0.005), Vector3(s * w, 0.89, (0.40 if k % 2 == 0 else 1.21) + 0.005), 0.07, 0.03, K.FERRO)
	c.qui()
	# il gradino di dietro, dove stanno le cose che si vogliono far vedere
	c.trave(Vector3(-1.10, GRADINO - 0.018, -0.285), Vector3(1.10, GRADINO - 0.018, -0.285), 0.29, 0.036, K.TRAVE, Vector2(-1, -1), 2.0)
	for x in [-0.80, 0.0, 0.80]:
		c.scatola(Vector3(x, (PIANO + GRADINO) * 0.5 - 0.02, -0.285), Vector3(0.045, GRADINO - PIANO - 0.03, 0.24), K.TRAVE)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			c.palo(Vector3(sx * 1.17, 0.0, sz * 0.37), Vector3(sx * 1.11, 0.84, sz * 0.33), 0.040, 0.046, K.TRAVE, 5)
			# i montanti, legati con la corda
			var su := _falda(sz * 0.40) - 0.10
			c.palo(Vector3(sx * 1.17, 0.88, sz * 0.40), Vector3(sx * 1.17, su, sz * 0.40), 0.044, 0.038, K.TRAVE, 6)
			c.prisma(Vector3(sx * 1.17, 0, sz * 0.40), 0.060, 0.060, 0.98, 1.08, K.CORDA, 6, 1.0, K.CORDA, true)
			c.prisma(Vector3(sx * 1.17, 0, sz * 0.40), 0.056, 0.056, su - 0.13, su - 0.03, K.CORDA, 6, 1.0, K.CORDA, true)
	for z in [-0.40, 0.40]:
		c.palo(Vector3(-1.44, _falda(z) - 0.07, z), Vector3(1.46, _falda(z) - 0.06, z), 0.036, 0.032, K.TRAVE, 5)
	for x in [-1.32, 0.0, 1.32]:
		c.palo(Vector3(x, _falda(-0.64) - 0.03, -0.64), Vector3(x, _falda(1.0) - 0.03, 1.0), 0.028, 0.022, K.TRAVE, 5)
	# le stanghe: chi lo tira ci sta in mezzo
	for s: float in [-1.0, 1.0]:
		c.curva([Vector3(1.10, 0.80, s * 0.32), Vector3(1.60, 0.83, s * 0.30), Vector3(2.02, 1.03, s * 0.27)], [0.040, 0.036, 0.030], K.TRAVE, 5, 2)
	c.palo(Vector3(1.80, 0.90, -0.33), Vector3(1.80, 0.90, 0.33), 0.026, 0.026, K.TRAVE, 5)
	c.palo(Vector3(0.12, 0.42, -0.56), Vector3(0.12, 0.42, 0.56), 0.032, 0.032, K.FERRO, 5)
	_ruota(c, Vector3(0.12, 0.42, 0.49))
	_ruota(c, Vector3(0.12, 0.42, -0.49))
	c.qui()
	# la stadera, e un secchio sotto
	c.trave(Vector3(-1.17, 1.98, 0.44), Vector3(-1.04, 1.98, 0.62), 0.022, 0.022, K.FERRO)
	c.prisma(Vector3(0.80, 0, 0.0), 0.13, 0.17, 0.0, 0.28, K.RITTE, 7, 0.0, K.ACQUA)
	c.prisma(Vector3(0.80, 0, 0.0), 0.150, 0.158, 0.10, 0.14, K.FERRO, 7)


## Una ruota a sette raggi, col cerchione di ferro. Costruita coricata (il suo asse è l'y), poi tirata su.
static func _ruota(c: Cantiere, o: Vector3) -> void:
	c.qui(o, 0.0, Vector3(PI * 0.5, 0, 0))
	var n := 14
	var fuori := 0.40
	var dentro := 0.315
	var f := Vector3(0, 0.030, 0)
	for k in n:
		var a := (k - 0.5) * TAU / n
		var b := (k + 0.5) * TAU / n
		var da := Vector3(sin(a), 0, cos(a))
		var db := Vector3(sin(b), 0, cos(b))
		var uv := PackedVector2Array([Vector2(k * 0.093, 0.22), Vector2(k * 0.093 + 0.075, 0.22), Vector2(k * 0.093 + 0.093, 0.27), Vector2(k * 0.093, 0.27)])
		c.quadro(da * dentro + f, db * dentro + f, db * fuori + f, da * fuori + f, K.TRAVE, uv)
		c.quadro(db * dentro - f, da * dentro - f, da * fuori - f, db * fuori - f, K.TRAVE, uv)
		c.quadro(db * dentro + f, da * dentro + f, da * dentro - f, db * dentro - f, K.TRAVE, uv)
		c.ombra(0.5, 0.5, 0.5, 0.5)
	c.prisma(Vector3.ZERO, 0.418, 0.418, -0.034, 0.034, K.FERRO, n)
	for s: float in [-1.0, 1.0]:                                      # il ferro si vede anche di fianco, un dito
		for k in n:
			var a := (k - 0.5) * TAU / n
			var b := (k + 0.5) * TAU / n
			var da := Vector3(sin(a), 0, cos(a)) if s > 0.0 else Vector3(sin(b), 0, cos(b))
			var db := Vector3(sin(b), 0, cos(b)) if s > 0.0 else Vector3(sin(a), 0, cos(a))
			c.quadro(da * 0.395 + f * 1.13 * s, db * 0.395 + f * 1.13 * s, db * 0.418 + f * 1.13 * s, da * 0.418 + f * 1.13 * s, K.FERRO)
	for k in 7:
		var a := TAU * k / 7.0 + 0.2
		c.trave(Vector3(sin(a), 0, cos(a)) * 0.05, Vector3(sin(a), 0, cos(a)) * 0.33, 0.048, 0.034, K.TRAVE)
	c.prisma(Vector3.ZERO, 0.078, 0.062, -0.075, 0.085, K.TRAVE, 7, 0.0, K.FERRO, true)
	c.prisma(Vector3.ZERO, 0.084, 0.084, -0.02, 0.02, K.FERRO, 7)


## Un quadrilatero di tela (la vela dell'Approdo: grezza, con le cuciture e qualche toppa), dritto e rovescio.
static func _stoffa(c: Cantiere, p: Array, quale: int, mossa := [0.0, 0.0, 0.0, 0.0], buio := 0.5) -> void:
	var u := fposmod(quale * 0.274, 1.0)
	var v := (quale * 3 % 4) * 0.25 + 0.035
	var w := (p[0] as Vector3).distance_to(p[1]) / 2.9
	var h := minf((p[0] as Vector3).distance_to(p[3]) / 2.9, 0.185)
	if v < 0.2 and u < 0.92 and u + w > 0.73:       # lì sulla vela c'è la toppa verde: in cima a un telo rosso sembrava uno sbaglio
		v += 0.25
	c.quadro(p[0], p[1], p[2], p[3], K.VELA, PackedVector2Array([Vector2(u, v), Vector2(u + w, v), Vector2(u + w, v + h), Vector2(u, v + h)]))
	c.appeso(mossa[0], mossa[1], mossa[2], mossa[3])
	var n: Vector3 = ((p[2] as Vector3) - p[0]).cross((p[1] as Vector3) - p[0]).normalized() * 0.012
	c.quadro(p[1] - n, p[0] - n, p[3] - n, p[2] - n, K.VELA, PackedVector2Array([Vector2(u + w, v), Vector2(u, v), Vector2(u, v + h), Vector2(u + w, v + h)]))
	c.ombra(buio, buio, buio, buio)
	c.appeso(mossa[1], mossa[0], mossa[3], mossa[2])


## La tela, a strisce: s'insacca fra una stanga e l'altra, e l'orlo a punte si muove.
static func _tenda(c: Cantiere, campo: Color, segno: Color) -> void:
	var zz := [-0.68, -0.11, 0.46, 1.03]
	var n := 8
	var su := func(i: int, j: int) -> Vector3:
		var x := lerpf(-1.50, 1.50, float(i) / n)
		return Vector3(x, _falda(zz[j]) + 0.02 - 0.05 * absf(sin(x / 1.32 * PI)) - (0.03 if j in [1, 2] else 0.0), zz[j])
	for i in n:
		c.tinta = campo if i % 2 == 0 else segno
		for j in 3:
			_stoffa(c, [su.call(i, j), su.call(i + 1, j), su.call(i + 1, j + 1), su.call(i, j + 1)], i * 5 + j * 2)
		# l'orlo davanti: una punta per striscia
		var a: Vector3 = su.call(i, 3)
		var b: Vector3 = su.call(i + 1, 3)
		var m := (a + b) * 0.5
		var lunga := 0.20 + 0.035 * (i * 3 % 4)
		_stoffa(c, [a, m, m - Vector3(0, lunga, -0.01), a - Vector3(0, 0.10, -0.01)], i * 5 + 1, [0.0, 0.0, 0.35, 0.2], 0.65)
		_stoffa(c, [m, b, b - Vector3(0, 0.10, -0.01), m - Vector3(0, lunga, -0.01)], i * 5 + 1, [0.0, 0.0, 0.2, 0.35], 0.65)
	# i due fianchi
	for lato in 2:
		c.tinta = segno if lato == 0 else campo
		for j in 3:
			var a: Vector3 = su.call(n * lato, j if lato == 0 else j + 1)
			var b: Vector3 = su.call(n * lato, j + 1 if lato == 0 else j)
			_stoffa(c, [a, b, b - Vector3(0, 0.13 + 0.04 * (j % 2), 0), a - Vector3(0, 0.13 + 0.04 * ((j + 1) % 2), 0)], j * 7 + lato, [0.0, 0.0, 0.2, 0.2], 0.65)
	c.tinta = Color.WHITE


## La lanterna sta fuori dal montante di sinistra, su un braccio di ferro: davanti al banco copriva la faccia di chi vende.
static func _lanterna(c: Cantiere) -> void:
	c.trave(Vector3(-1.15, 2.62, 0.42), Vector3(-1.74, 2.70, 0.56), 0.030, 0.030, K.FERRO)
	c.trave(Vector3(-1.16, 2.32, 0.42), Vector3(-1.56, 2.67, 0.52), 0.022, 0.022, K.FERRO)
	c.lanterna_carta(Vector3(-1.70, 2.69, 0.55), Color(1.0, 0.46, 0.17), 0.86)


# ------------------------------------------------------------------ di chi è
static func _di_chi(c: Cantiere, chi: String) -> void:
	match chi:
		"sesamo":                  # le spezie: sacchi aperti ai piedi del carro, mazzi d'erbe messi a seccare sulle stanghe
			_sacco(c, Vector3(-0.98, 0, 0.74), 0.25, Color(0.80, 0.20, 0.06))
			_sacco(c, Vector3(-0.44, 0, 0.80), 0.21, Color(0.90, 0.56, 0.12))
			_sacco(c, Vector3(0.96, 0, 0.72), 0.23, Color(0.34, 0.42, 0.14))
			for k in 4:
				c.tinta = [Color(0.80, 0.72, 0.42), Color(0.95, 0.60, 0.34), Color(0.62, 0.70, 0.40), Color(0.85, 0.66, 0.44)][k]
				c.fronda(Vector3(1.34, _falda(-0.40 + 0.34 * k) - 0.06, -0.40 + 0.34 * k), 0.46 + 0.06 * (k % 2), k * 1.3)
				c.fronda(Vector3(-1.34, _falda(-0.40 + 0.30 * k) - 0.06, -0.40 + 0.30 * k), 0.40 + 0.06 * (k % 2), k * 1.7 + 0.5)
			c.tinta = Color.WHITE
			for k in 9:            # una treccia d'aglio e di peperoni
				c.tinta = Color(0.95, 0.90, 0.80) if k % 2 == 0 else Color(0.75, 0.12, 0.06)
				c.prisma(Vector3(1.17 + 0.035 * (1 if k % 2 == 0 else -1), 2.56 - 0.075 * k, 0.47), 0.028, 0.045, 0.0, 0.07, K.CALCE, 5, 0.0, K.CALCE, true)
			c.tinta = Color.WHITE
		"kin":                     # il ferro: barre legate, una catena coi ganci, e la gruccia appoggiata al banco
			for k in 7:
				var z := 0.66 + 0.10 * (k % 4) if k < 4 else 0.71 + 0.10 * (k - 4)
				c.trave(Vector3(0.52 + 0.03 * (k % 3), 0.05 + (0.09 if k >= 4 else 0.0), z), Vector3(1.30 - 0.04 * (k % 2), 0.05 + (0.09 if k >= 4 else 0.0), z), 0.085, 0.085, K.FERRO)
			for x in [0.70, 1.10]:
				c.trave(Vector3(x, 0.10, 0.60), Vector3(x, 0.10, 1.02), 0.04, 0.20, K.CORDA)
			for k in 3:
				var z := -0.30 + 0.36 * k
				c.catena(Vector3(1.34, _falda(z) - 0.06, z), Vector3(1.34, _falda(z) - 0.62 - 0.16 * (k % 2), z), 0.095)
				c.curva([Vector3(1.34, _falda(z) - 0.62 - 0.16 * (k % 2), z), Vector3(1.34, _falda(z) - 0.74 - 0.16 * (k % 2), z + 0.02), Vector3(1.34, _falda(z) - 0.72 - 0.16 * (k % 2), z + 0.10)], [0.018, 0.018, 0.006], K.FERRO, 4, 3)
			c.palo(Vector3(-0.92, 0, 0.98), Vector3(-0.80, 1.18, 0.53), 0.026, 0.030, K.TRAVE, 6)
			c.palo(Vector3(-0.97, 1.17, 0.51), Vector3(-0.63, 1.20, 0.54), 0.042, 0.042, K.CORDA, 6, -1, true)
		"moneta":                  # tre monete grandi come piatti, filze di monete vere, e i sacchetti chiusi
			c.palo(Vector3(1.17, 2.70, 0.40), Vector3(1.17, 4.32, 0.40), 0.034, 0.026, K.TRAVE, 6, -1, true)          # l'insegna spunta sopra il telo: si vede dalla porta
			for k in 3:
				_moneta(c, Vector3(1.17, 4.12 - 0.36 * k, 0.45), 0.165)
			for k in 4:
				var z := -0.44 + 0.30 * k
				for j in 6:
					_moneta(c, Vector3(1.34, _falda(z) - 0.13 - 0.105 * j, z), 0.050, PI * 0.5)
				c.palo(Vector3(1.34, _falda(z) - 0.74, z), Vector3(1.34, _falda(z) - 0.03, z), 0.006, 0.006, K.CORDA, 4)
			for p: Array in [[-1.00, 0.72, 0.0, 0.0], [-0.70, 0.80, 0.0, 1.1], [-0.86, 0.75, 0.30, 0.5], [0.98, 0.74, 0.0, 2.0]]:
				_sacchetto(c, Vector3(p[0], p[2], p[1]), 0.17, p[3])
		"vedova":                  # il lutto: due cortine nere legate ai montanti, e le candele accese
			for s: float in [-1.0, 1.0]:
				c.tinta = Color(0.16, 0.14, 0.18)
				var cima: float = _falda(0.44) - 0.08
				for k in 3:
					var x0 := lerpf(1.42, 0.92, k / 3.0) * s
					var x1 := lerpf(1.42, 0.92, (k + 1) / 3.0) * s
					var g0 := lerpf(1.25, 1.13, k / 3.0) * s
					var g1 := lerpf(1.25, 1.13, (k + 1) / 3.0) * s
					var a := [Vector3(x0, cima, 0.46 + 0.03 * (k % 2)), Vector3(x1, cima, 0.46 + 0.03 * ((k + 1) % 2)), Vector3(g1, 1.62, 0.47), Vector3(g0, 1.62, 0.47)]
					var b := [Vector3(g0, 1.62, 0.47), Vector3(g1, 1.62, 0.47), Vector3(lerpf(1.34, 1.06, (k + 1) / 3.0) * s, 0.96, 0.49), Vector3(lerpf(1.34, 1.06, k / 3.0) * s, 0.98, 0.49)]
					if s < 0.0:
						_stoffa(c, a, k, [0.0, 0.0, 0.0, 0.0], 0.7)
						_stoffa(c, b, k + 5, [0.0, 0.0, 0.15, 0.15], 0.7)
					else:
						_stoffa(c, [a[1], a[0], a[3], a[2]], k, [0.0, 0.0, 0.0, 0.0], 0.7)
						_stoffa(c, [b[1], b[0], b[3], b[2]], k + 5, [0.0, 0.0, 0.15, 0.15], 0.7)
				c.tinta = Color.WHITE
				c.prisma(Vector3(1.19 * s, 0, 0.45), 0.085, 0.085, 1.58, 1.66, K.CORDA, 7, 1.0, K.CORDA, true)
			for p: Array in [[-1.12, 0.16, 0.20], [-1.02, 0.30, 0.12], [-1.17, -0.04, 0.27], [1.12, 0.12, 0.24], [1.02, 0.28, 0.15]]:
				c.candela(Vector3(p[0], PIANO, p[1]), p[2])
		"cieco":                   # le lame appese per il manico, che suonano toccandosi, e le strisce di carta coi nomi
			for k in 5:
				var z := -0.46 + 0.26 * k
				var y := _falda(z) - 0.10
				var l := 0.62 + 0.16 * (k * 2 % 3)
				c.palo(Vector3(1.34, y - 0.10, z), Vector3(1.34, y + 0.06, z), 0.007, 0.007, K.CORDA, 4)
				c.palo(Vector3(1.34, y - 0.32, z), Vector3(1.34, y - 0.10, z), 0.021, 0.021, K.CORDA, 5)
				c.trave(Vector3(1.34, y - 0.335, z - 0.055), Vector3(1.34, y - 0.335, z + 0.055), 0.05, 0.022, K.BRONZO)
				c.trave(Vector3(1.34, y - 0.34 - l, z), Vector3(1.34, y - 0.34, z), 0.052, 0.012, K.PIETRA)
			for k in 4:
				c.carta(Vector3(-1.02 + 0.17 * k, _falda(1.03) - 0.10, 1.05), 0.10, 0.34 + 0.06 * (k % 2), k * 3 + 1)
			c.prisma(Vector3(-1.30, 0, 1.03), 0.085, 0.045, _falda(1.03) - 0.36, _falda(1.03) - 0.20, K.BRONZO, 7, 0.0, K.BRONZO, true)          # la campanella: chi non vede sente chi arriva
			c.palo(Vector3(-1.30, _falda(1.03) - 0.21, 1.03), Vector3(-1.30, _falda(1.03), 1.03), 0.007, 0.007, K.CORDA, 4)
			c.botte(Vector3(-0.96, 0, 0.78), 0.20, 0.52)
			for k in 4:
				var a := 0.7 + k * 1.5
				c.palo(Vector3(-0.96 + 0.05 * sin(a), 0.30, 0.78 + 0.05 * cos(a)), Vector3(-0.96 + 0.17 * sin(a), 1.02 + 0.07 * (k % 2), 0.78 + 0.13 * cos(a)), 0.022, 0.020, [K.CORDA, K.TRAVE, K.LACCA, K.CORDA][k], 5, -1, true)
		"bottone":                 # le pezze di stoffa in piedi nel cesto, la filza dei bottoni, le forbici
			c.prisma(Vector3(-0.94, 0, 0.78), 0.21, 0.27, 0.0, 0.40, K.PAGLIA, 8, 1.0)
			c.prisma(Vector3(-0.94, 0, 0.78), 0.285, 0.285, 0.36, 0.42, K.CORDA, 8, 2.0, K.CARBONE)
			var tinte := [Color(0.55, 0.10, 0.08), Color(0.13, 0.30, 0.34), Color(0.80, 0.58, 0.20), Color(0.30, 0.16, 0.34), Color(0.24, 0.36, 0.18), Color(0.80, 0.74, 0.62)]
			for k in 6:
				var a := k * TAU / 6.0
				c.tinta = tinte[k]
				c.palo(Vector3(-0.94 + 0.10 * sin(a), 0.20, 0.78 + 0.10 * cos(a)), Vector3(-0.94 + 0.19 * sin(a), 0.94 + 0.13 * (k * 2 % 3), 0.78 + 0.16 * cos(a)), 0.062, 0.062, K.VELA, 6, -1, true)
			var fila := c.corda(Vector3(-1.40, _falda(1.03) - 0.13, 1.07), Vector3(1.40, _falda(1.03) - 0.13, 1.07), 0.14, 0.006, K.CORDA, 14)
			for k in range(1, 14):
				c.tinta = tinte[k * 5 % 6]
				_disco(c, fila[k] + Vector3(0, -0.035, 0.01), 0.038 + 0.010 * (k % 3), 0.012, K.CALCE)
			c.tinta = Color.WHITE
			for s: float in [-1.0, 1.0]:
				c.trave(Vector3(1.36, 2.46, 0.16 + 0.05 * s), Vector3(1.36, 1.90, 0.16 - 0.10 * s), 0.045, 0.014, K.PIETRA)
				for k in 6:
					var a := TAU * k / 6.0
					var b := TAU * (k + 1) / 6.0
					var o := Vector3(1.36, 2.53, 0.16 + 0.085 * s)
					c.trave(o + Vector3(0, cos(a), sin(a)) * 0.07, o + Vector3(0, cos(b), sin(b)) * 0.07, 0.022, 0.022, K.FERRO)
			c.palo(Vector3(1.36, 2.54, 0.16), Vector3(1.36, _falda(0.16), 0.16), 0.007, 0.007, K.CORDA, 4)
		_:                         # uno dei tre regni: la cassa con cui ha portato la roba, e una striscia di carta col nome
			c.cassa(Vector3(-0.92, 0, 0.76), Vector3(0.46, 0.34, 0.34), 0.16)
			c.cassa(Vector3(-0.96, 0.36, 0.74), Vector3(0.32, 0.22, 0.26), -0.25)
			c.carta(Vector3(1.17, 2.60, 0.46), 0.13, 0.46, 2)
	c.tinta = Color.WHITE


static func _sacco(c: Cantiere, o: Vector3, r: float, dentro: Color) -> void:
	c.tinta = Color(0.86, 0.78, 0.62)
	c.prisma(o, r * 0.86, r * 1.05, 0.0, r * 0.7, K.VELA, 8, 0.7)
	c.prisma(o, r * 1.05, r * 0.92, r * 0.7, r * 1.45, K.VELA, 8, 0.7)
	c.prisma(o, r * 1.12, r * 1.12, r * 1.38, r * 1.58, K.VELA, 8, 0.7)          # la bocca arrotolata
	c.tinta = dentro
	c.prisma(o, r * 1.05, r * 0.10, r * 1.50, r * 2.0, K.CALCE, 8, 0.0, K.CALCE)
	c.tinta = Color.WHITE


## Un sacchetto chiuso, legato in cima.
static func _sacchetto(c: Cantiere, o: Vector3, r: float, giro: float) -> void:
	c.qui(o, giro)
	c.tinta = Color(0.58, 0.40, 0.62)
	var prof := [[0.0, 0.74], [0.45, 1.05], [1.05, 0.92], [1.45, 0.34], [1.75, 0.55]]
	for j in 4:
		c.prisma(Vector3.ZERO, r * prof[j][1], r * prof[j + 1][1], r * prof[j][0], r * prof[j + 1][0], K.VELA, 7, 0.6, K.VELA if j == 3 else -1)
	c.tinta = Color.WHITE
	c.prisma(Vector3.ZERO, r * 0.42, r * 0.42, r * 1.38, r * 1.54, K.CORDA, 7, 0.6, K.CORDA, true)
	c.qui()


## Un disco sottile che guarda verso +z (`giro` attorno a y).
static func _disco(c: Cantiere, o: Vector3, r: float, spesso: float, strato: int, giro := 0.0) -> void:
	c.casa = Transform3D(Basis(Vector3.UP, giro), o)
	c.qui(Vector3.ZERO, 0.0, Vector3(PI * 0.5, 0, 0))
	c.prisma(Vector3.ZERO, r, r, -spesso * 0.5, spesso * 0.5, strato, 9, 0.0, strato, true)
	c.casa = Transform3D.IDENTITY
	c.qui()


## Una moneta col buco quadrato.
static func _moneta(c: Cantiere, o: Vector3, r: float, giro := 0.0) -> void:
	c.tinta = Color(0.66, 0.42, 0.13)
	_disco(c, o, r, r * 0.16, K.CALCE, giro)
	c.tinta = Color.WHITE
	c.qui(o, giro)
	for k in 2:
		c.qui(o, giro + PI * k)
		c.quadretto(-r * 0.24, -r * 0.24, r * 0.24, r * 0.24, r * 0.085, K.CARBONE, Rect2(0.1, 0.1, 0.05, 0.05))
		c.ombra(0.3, 0.3, 0.3, 0.3)
	c.qui()


## Nessuno vende: la roba sotto la tela, legata, e il telo arrotolato sulla stanga di dietro.
static func _chiuso(c: Cantiere) -> void:
	var xs := [-0.98, -0.80, -0.42, -0.05, 0.36, 0.70, 0.94]
	var alt := [0.02, 0.30, 0.44, 0.36, 0.48, 0.33, 0.02]
	var zz := [-0.37, -0.31, -0.13, 0.12, 0.31, 0.38]
	var prof := [0.0, 0.62, 1.0, 0.96, 0.66, 0.0]
	c.tinta = Color(0.62, 0.56, 0.44)
	var p := func(i: int, j: int) -> Vector3:
		return Vector3(xs[i], PIANO + alt[i] * prof[j] * (1.0 + 0.10 * sin(i * 2.3 + j * 1.7)), zz[j] * (0.86 if i in [0, 6] else 1.0))
	for i in 6:
		for j in 5:
			c.quadro(p.call(i, j), p.call(i + 1, j), p.call(i + 1, j + 1), p.call(i, j + 1), K.VELA, PackedVector2Array([Vector2(xs[i] * 0.4, j * 0.05 + 0.29), Vector2(xs[i + 1] * 0.4, j * 0.05 + 0.29),
					Vector2(xs[i + 1] * 0.4, j * 0.05 + 0.33), Vector2(xs[i] * 0.4, j * 0.05 + 0.33)]))
			if j == 4:
				c.ombra(1.0, 1.0, 0.55, 0.55)
	c.tinta = Color.WHITE
	for i in [2, 4]:
		for j in 5:
			c.palo((p.call(i, j) as Vector3) + Vector3(0, 0.012, 0.0), (p.call(i, j + 1) as Vector3) + Vector3(0, 0.012, 0.0), 0.018, 0.018, K.CORDA, 5)
	for i in 6:
		c.palo((p.call(i, 3) as Vector3) + Vector3(0, 0.014, 0), (p.call(i + 1, 3) as Vector3) + Vector3(0, 0.014, 0), 0.016, 0.016, K.CORDA, 5)
	c.tinta = Color(0.62, 0.56, 0.44)
	var su := _falda(-0.40) + 0.06
	c.palo(Vector3(-1.42, su, -0.40), Vector3(1.42, su + 0.01, -0.40), 0.092, 0.088, K.VELA, 7, -1, true)
	c.tinta = Color.WHITE
	for x in [-1.05, -0.35, 0.40, 1.08]:
		c.palo(Vector3(x - 0.03, su, -0.40), Vector3(x + 0.03, su, -0.40), 0.100, 0.100, K.CORDA, 7)


## Le armi in piedi sul gradino di dietro, il resto davanti; quello che non ci sta davanti va dietro.
func _merci(tutte: Array) -> void:
	var dietro: Array = []
	var davanti: Array = []
	for o in tutte:
		if not (o is Dictionary) or not Dati.ITEMS.has(String(o.get("id", ""))):
			continue
		var arma := String(Dati.ITEMS[String(o.id)].get("type", "")) == "weapon"
		(dietro if (arma and dietro.size() < 4) or davanti.size() >= 3 else davanti).append(o)
	for fila in [[dietro, -0.27, GRADINO], [davanti, 0.13, PIANO]]:
		var l: Array = fila[0]
		for k in l.size():
			var cosa := OggettoTerra.in_mostra(l[k])
			var x := lerpf(-0.80, 0.80, (k + 0.5) / l.size())
			var in_piedi: bool = cosa.get_meta("in_piedi", false)
			cosa.position = Vector3(x, float(fila[2]) + (0.03 if in_piedi else 0.0), float(fila[1]))
			cosa.rotation = Vector3(-0.06 if in_piedi else 0.0, 0.35 * sin(k * 2.1 + 1.0), 0.0)
			add_child(cosa)
			for mi: MeshInstance3D in cosa.find_children("*", "MeshInstance3D", true, false):
				mi.visibility_range_end = 26.0
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
