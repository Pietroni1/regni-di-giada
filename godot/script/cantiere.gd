class_name Cantiere
extends Mattoni
## I mattoni dei villaggi nello stile antico (villaggio_antico.gd): quelli della Cripta (mattoni.gd) più quello che serve fuori: travi da un punto a un altro, pali tondi, muri a scarpa,
## falde curve coi colmi, finestre, porte, stoffe che si muovono, cesti di fuoco. Tutto quello che si aggiunge finisce in una mesh sola, con le texture di texture/antico/villaggio.png.
##
## `casa` mette il pezzo nel villaggio; `qui(o, giro)` sposta l'origine dentro il pezzo: da lì x va a destra di chi lo guarda, y in alto, z verso chi guarda.

enum { PIETRA, SECCO, ZOCCOLO, ASSI, RITTE, CALCE, TELAIO, TRAVE, TEGOLE, COLMO, TIGRE, FINESTRA, FINESTRA_BUIA, PORTONE, FERRO, BRONZO,
	CANNE, PAGLIA, LASTRE, CIOTTOLI, TERRA, STENDARDI, TELE, TENDONE, FREGIO, TESCHI, MATTONE, BRACE, CARTE, CEPPI, SCAFFALE, GRAFFI,
	OSSO, CORTECCIA, FOGLIE, CORDA, ACQUA, LACCA, CARBONE, RAME,
	# il Borgo delle Braci (tools/antico/villaggio_fenice.py)
	ROSSE, PIUME, FENICE, DRAPPI, DRAPPI_ARSI, CENERE, FORNACE, LINGUE,
	# l'Approdo delle Nebbie (tools/antico/villaggio_drago.py)
	FASCIAME, VELA, RETE, DRAGO, SCAGLIE, BANDIERE, PONTILE, ONDE,
	# il Borgo dell'Aurora (tools/antico/villaggio_aurora.py); da ORLO in poi sono ritagliate
	NEVE, PAGLIONE, GHIACCIO, GRANITO, GRATICCI, ORLO, PINO, ORME }

var casa := Transform3D.IDENTITY
var caso := RandomNumberGenerator.new()
var fuochi: Array = []               # [punto nel villaggio, quanto è alta la fiamma, colore]
var lumi: Array = []                 # [punto, energia, raggio, colore]

# quello che cambia da un villaggio all'altro (lo dice `VillaggioAntico._vesti`)
var stoffe := [STENDARDI, TELE]              # gli stendardi 0 e 1 stanno nel primo strato, 2 e 3 nel secondo
var muso := TIGRE                            # il muso sulle formelle in fondo ai colmi
var colmi := COLMO                           # il corrente di tegole in cima ai tetti
enum { LOTO, MEZZALUNA, ARTIGLI, PIUMA }      # che cosa c'è dipinto sulle lanterne di carta (antico_carta.gdshader)
var insegna := MEZZALUNA
var vampa := Color(1.0, 0.70, 0.40, 0.0)     # la fiamma: l'alfa dice quanto prende questo colore (0: è fuoco)
var chiarore := Color(1.0, 0.70, 0.40)       # la luce che fa

static var _buio: StandardMaterial3D = null  # quello delle sole ombre: nero e basta
static var _carta: ShaderMaterial = null     # quello delle lanterne di carta


func qui(o := Vector3.ZERO, giro := 0.0, piega := Vector3.ZERO) -> Cantiere:
	_t = casa * Transform3D(Basis(Vector3.UP, giro) * Basis.from_euler(piega), o)
	return self


## Scurisce (o schiarisce) i quattro vertici dell'ultimo quadrilatero: l'ombra che si raccoglie sotto le gronde e negli angoli.
func ombra(a: float, b: float, c: float, d: float) -> void:
	var n := _c.size()
	for k in 4:
		var q: float = [a, b, c, d][k]
		var t := _c[n - 4 + k]
		_c[n - 4 + k] = Color(t.r * q, t.g * q, t.b * q, t.a)


## L'ombra di un villaggio intero in pochi disegni (`aperti`: [cantiere, vista, fa ombra, …]). Prima ogni cantiere rifaceva la sua a ogni cascata, chiodi compresi e con lo shader dei mattoni addosso:
## adesso la fanno solo i quadri che in terra si riconoscono (grandi, oppure lunghi e grossi come un palo), a riquadri di `lato` metri, con un materiale che non guarda nemmeno la texture. Quello che
## si muove e quello che è ritagliato tiene il materiale vero: le fronde farebbero ombre da lastra, gli stendardi la terrebbero ferma. Chi si disegna non ne fa più (il terzo posto va a falso).
static func ombra_unica(aperti: Array, genitore: Node3D, vivo: Material, vista := 330.0, lato := 45.0) -> void:
	var fermi := {}
	var mossi := {}
	for a: Array in aperti:
		if not a[2]:
			continue
		a[2] = false
		var c: Cantiere = a[0]
		var v := c._v
		var u2 := c._u2
		var ix := c._i
		var n := 0
		while n < ix.size():                         # si va per indici, non di quattro in quattro: teste, becchi e vertebre scolpite arrivano a triangoli, e da lì in poi i quadri erano presi a cavallo
			var q := ix[n]
			var quattro := n + 5 < ix.size() and ix[n + 3] == q and ix[n + 5] == q + 3
			n += 6 if quattro else 3
			var p0 := v[q]
			var p1 := v[q + 1]
			var p2 := v[q + 2]
			var p3 := v[q + 3] if quattro else p2
			var area := (p2 - p0).cross(p3 - p1).length() * 0.5
			if quattro and area < 0.30:
				var lungo := sqrt(maxf(maxf(p0.distance_squared_to(p1), p1.distance_squared_to(p2)), maxf(p2.distance_squared_to(p3), p3.distance_squared_to(p0))))
				if lungo < 0.90 or area < lungo * 0.05:
					continue
			elif not quattro and area < 0.004:          # un triangolo fa parte di una forma intera: si lasciano solo le briciole
				continue
			var strato := int(u2[q].x)
			var sciolto := u2[q].y > 1.5 or strato == FOGLIE or strato == RETE or strato >= ORLO
			if strato == ORME:
				continue
			var case_ := mossi if sciolto else fermi
			var k := Vector2i(floori((p0.x + p2.x) * 0.5 / lato), floori((p0.z + p2.z) * 0.5 / lato))
			if not case_.has(k):
				case_[k] = Mattoni.new()
			var b: Mattoni = case_[k]
			var da := b._v.size()
			for m in range(q, q + (4 if quattro else 3)):
				b._v.append(v[m])
				b._n.append(c._n[m])
				if sciolto:
					b._u.append(c._u[m])
					b._u2.append(u2[m])
					b._c.append(c._c[m])
			b._i.append_array([da, da + 1, da + 2])
			if quattro:
				b._i.append_array([da, da + 2, da + 3])
	if _buio == null:
		_buio = StandardMaterial3D.new()
		_buio.cull_mode = BaseMaterial3D.CULL_DISABLED
	for k: Vector2i in fermi:
		(fermi[k] as Mattoni).sola_ombra(genitore, _buio, vista)
	for k: Vector2i in mossi:
		(mossi[k] as Mattoni).sola_ombra(genitore, vivo, vista)


## Quanto l'ultimo quadrilatero è lontano da dove è legato (metri, per ogni vertice): lo shader lo fa muovere.
func appeso(a: float, b: float, c: float, d: float) -> void:
	var n := _u2.size()
	for k in 4:
		_u2[n - 4 + k].y = 2.0 + float([a, b, c, d][k])


## Una parete da (x0, y0) a (x1, y1): più scura in basso (`sotto`) e in alto (`sopra`), dov'è la gronda.
func muro(x0: float, y0: float, x1: float, y1: float, z: float, strato: int, sotto := 0.72, sopra := 0.62) -> void:
	if x1 - x0 < 0.01 or y1 - y0 < 0.01:
		return
	var m := (y0 + y1) * 0.5
	faccia(x0, m, x1, y1, z, strato)
	ombra(sopra, sopra, 1.0, 1.0)
	faccia(x0, y0, x1, m, z, strato)
	ombra(1.0, 1.0, sotto, sotto)


## Quattro pareti (mezza larghezza, mezza profondità).
func corpo(w: float, d: float, y0: float, y1: float, strato: int, sotto := 0.72, sopra := 0.62, dietro := true) -> void:
	var t := _t
	for k in 4:
		if k == 2 and not dietro:
			continue
		_t = t * Transform3D(Basis(Vector3.UP, k * PI * 0.5), Vector3.ZERO)
		var l := w if k % 2 == 0 else d
		muro(-l, y0, l, y1, d if k % 2 == 0 else w, strato, sotto, sopra)
	_t = t


## Un muro a scarpa: si allarga verso terra con la curva dei castelli. `w`, `d` in cima, `larga` quanto di più in basso. `conci`: le pietre lunghe e corte che si incastrano agli spigoli.
func scarpa(w: float, d: float, y0: float, y1: float, larga: float, strato := SECCO, conci := true, passi := 3) -> void:
	var t := _t
	var fuori := func(f: float) -> float: return larga * pow(1.0 - f, 1.8)
	for k in 4:
		_t = t * Transform3D(Basis(Vector3.UP, k * PI * 0.5), Vector3.ZERO)
		var l := w if k % 2 == 0 else d
		var z := d if k % 2 == 0 else w
		for j in passi:
			var a := float(j) / passi
			var b := float(j + 1) / passi
			var fa: float = fuori.call(a)
			var fb: float = fuori.call(b)
			var ya := lerpf(y0, y1, a)
			var yb := lerpf(y0, y1, b)
			quadro(Vector3(-l - fb, yb, z + fb), Vector3(l + fb, yb, z + fb), Vector3(l + fa, ya, z + fa), Vector3(-l - fa, ya, z + fa), strato)
			if j == 0:
				ombra(1.0, 1.0, 0.66, 0.66)
	if conci:
		var alto := 0.46
		var n := int((y1 - y0) / alto)
		var era := tinta
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				_t = t
				for j in n:
					var y := y0 + (j + 0.5) * (y1 - y0) / n
					var f: float = fuori.call((y - y0) / (y1 - y0))
					var lungo := 1.25 if (j % 2 == 0) == (sx * sz > 0.0) else 0.62
					var corto := 0.62 if (j % 2 == 0) == (sx * sz > 0.0) else 1.25
					tinta = era * caso.randf_range(0.88, 1.12)
					scatola(Vector3(sx * (w + f + 0.07 - lungo * 0.5), y, sz * (d + f + 0.07 - corto * 0.5)), Vector3(lungo, (y1 - y0) / n - 0.035, corto), PIETRA, "s", Vector2(j * 1.3, sx * 0.7))
		tinta = era
	_t = t


## Una trave da `a` a `b`, larga `lx` e alta `ly`: la vena corre per il lungo. `banda`: la fascia della texture da usare sui fianchi (0-1), sennò una a caso.
func trave(a: Vector3, b: Vector3, lx: float, ly: float, strato := TRAVE, banda := Vector2(-1, -1), passo := 4.0) -> void:
	var lung := a.distance_to(b)
	if lung < 0.01:
		return
	var z := (b - a) / lung
	var x := (Vector3.UP if absf(z.y) < 0.95 else Vector3.BACK).cross(z).normalized()
	var y := z.cross(x)
	var hx := x * lx * 0.5
	var hy := y * ly * 0.5
	var u := lung / passo
	var v := fposmod(a.x * 0.37 + a.y * 0.61 + a.z * 0.29, 0.75)
	for k in 4:
		var n: Vector3 = [hy, hx, -hy, -hx][k]
		var r: Vector3 = [-hx, hy, hx, -hy][k]
		var larga: float = (lx if k % 2 == 0 else ly) * 0.25
		var v0 := v if banda.x < 0.0 else banda.x
		var v1 := v + larga if banda.x < 0.0 else banda.y
		if banda.x >= 0.0 and k == 1:                       # i due fianchi col dritto dalla stessa parte
			quadro(b + n - r, b + n + r, a + n + r, a + n - r, strato, PackedVector2Array([Vector2(u, v1), Vector2(u, v0), Vector2(0, v0), Vector2(0, v1)]))
		else:
			quadro(b + n - r, b + n + r, a + n + r, a + n - r, strato, PackedVector2Array([Vector2(u, v0), Vector2(u, v1), Vector2(0, v1), Vector2(0, v0)]))
		if k == 2:
			ombra(0.6, 0.6, 0.6, 0.6)
	var c := PackedVector2Array([Vector2(v, 0.02), Vector2(v + lx * 0.25, 0.02), Vector2(v + lx * 0.25, 0.02 + ly * 0.25), Vector2(v, 0.02 + ly * 0.25)])
	quadro(b - hx + hy, b + hx + hy, b + hx - hy, b - hx - hy, strato, c)
	quadro(a + hx + hy, a - hx + hy, a - hx - hy, a + hx - hy, strato, c)


## Un palo tondo da `a` a `b`. `canna` da 0 a 7: quale delle otto canne di CANNE; per le altre materie la vena segue il palo.
func palo(a: Vector3, b: Vector3, ra: float, rb: float, strato := TRAVE, lati := 6, canna := -1, capo := false) -> void:
	var lung := a.distance_to(b)
	if lung < 0.01:
		return
	var z := (b - a) / lung
	var x := (Vector3.BACK if absf(z.y) > 0.7 else Vector3.UP).cross(z).normalized()
	var y := z.cross(x)
	var u := lung * 0.25
	var da := fposmod(a.x * 0.31 + a.z * 0.47, 1.0)
	for k in lati:
		var g := TAU * k / lati
		var h := TAU * (k + 1) / lati
		var p := x * cos(g) + y * sin(g)
		var q := x * cos(h) + y * sin(h)
		var uv := PackedVector2Array()
		if canna >= 0:
			var c0 := (canna + 0.04 + 0.92 * absf(1.0 - 2.0 * k / lati)) / 8.0
			var c1 := (canna + 0.04 + 0.92 * absf(1.0 - 2.0 * (k + 1) / lati)) / 8.0
			uv = PackedVector2Array([Vector2(c0, da), Vector2(c1, da), Vector2(c1, da + u), Vector2(c0, da + u)])
		elif strato in [RITTE, FERRO, CARTE]:
			uv = PackedVector2Array([Vector2(da + 0.16 * k, 0), Vector2(da + 0.16 * (k + 1), 0), Vector2(da + 0.16 * (k + 1), u), Vector2(da + 0.16 * k, u)])
		else:
			uv = PackedVector2Array([Vector2(u, da + 0.11 * k), Vector2(u, da + 0.11 * (k + 1)), Vector2(0, da + 0.11 * (k + 1)), Vector2(0, da + 0.11 * k)])
		quadro(b + p * rb, b + q * rb, a + q * ra, a + p * ra, strato, uv)
		if capo:
			quadro(b, b + q * rb, b + p * rb, b, strato)


# ------------------------------------------------------------------ i tetti
## Un punto di una falda: u da -1 a 1 lungo la gronda, t da 0 (gronda) a 1 (cima).
static func _su_falda(w0: float, d0: float, w1: float, d1: float, y0: float, h: float, alza: float, u: float, t: float) -> Vector3:
	return Vector3(u * lerpf(w0, w1, t), y0 + h * pow(t, 1.32) + alza * pow(absf(u), 5.0) * (1.0 - t) * (1.0 - t), lerpf(d0, d1, t))


## Una falda curva verso +z: mezza larghezza e distanza dal mezzo alla gronda (w0, d0) e in cima (w1, d1). Gli angoli si alzano di `alza`. Sotto ha le assi e i travicelli.
func falda(w0: float, d0: float, w1: float, d1: float, y0: float, h: float, alza := 0.4, strato := TEGOLE, fino_a := 1.0, travicelli := true) -> void:
	var nx := maxi(4, int(w0 * 1.1))
	var nt := 5
	var era := tinta
	var alta := 0.24
	grande = true
	var lungo := PackedFloat32Array([0.0])
	for j in nt:
		var a := _su_falda(w0, d0, w1, d1, y0, h, 0.0, 0.0, fino_a * j / nt)
		var b := _su_falda(w0, d0, w1, d1, y0, h, 0.0, 0.0, fino_a * (j + 1) / nt)
		lungo.append(lungo[j] + a.distance_to(b))
	for i in nx:
		var u0 := -1.0 + 2.0 * i / nx
		var u1 := -1.0 + 2.0 * (i + 1) / nx
		tinta = era * caso.randf_range(0.93, 1.06)
		for j in nt:
			var t0 := fino_a * j / nt
			var t1 := fino_a * (j + 1) / nt
			var a := _su_falda(w0, d0, w1, d1, y0, h, alza, u0, t1)
			var b := _su_falda(w0, d0, w1, d1, y0, h, alza, u1, t1)
			var c := _su_falda(w0, d0, w1, d1, y0, h, alza, u1, t0)
			var e := _su_falda(w0, d0, w1, d1, y0, h, alza, u0, t0)
			var v0 := (lungo[nt] - lungo[j]) * 0.25
			var v1 := (lungo[nt] - lungo[j + 1]) * 0.25
			quadro(a, b, c, e, strato, PackedVector2Array([Vector2(a.x * 0.25, v1), Vector2(b.x * 0.25, v1), Vector2(c.x * 0.25, v0), Vector2(e.x * 0.25, v0)]))
			if j < 2:                                            # il rovescio, che si vede da sotto
				var giu := Vector3(0, -alta, 0)
				quadro(b + giu, a + giu, e + giu, c + giu, ASSI if strato != PAGLIA else PAGLIA)
				ombra(0.45, 0.45, 0.72, 0.72)
		# l'orlo: i dischi delle tegole
		var g0 := _su_falda(w0, d0, w1, d1, y0, h, alza, u0, 0.0)
		var g1 := _su_falda(w0, d0, w1, d1, y0, h, alza, u1, 0.0)
		var sotto := Vector3(0, -alta, -0.03)
		if strato == PAGLIA:
			quadro(g0, g1, g1 + sotto * 1.6, g0 + sotto * 1.6, PAGLIA)
			ombra(0.8, 0.8, 0.5, 0.5)
		else:
			quadro(g0 + Vector3(0, 0.02, 0.02), g1 + Vector3(0, 0.02, 0.02), g1 + sotto, g0 + sotto, colmi, PackedVector2Array([Vector2(g0.x * 0.62, 0.045), Vector2(g1.x * 0.62, 0.045), Vector2(g1.x * 0.62, 0.205), Vector2(g0.x * 0.62, 0.205)]))
	tinta = era
	if travicelli:
		var quanti := maxi(3, int(w0 * 2.0 / 0.95))
		for i in quanti:
			var u := -0.94 + 1.88 * i / (quanti - 1)
			var fuori := _su_falda(w0, d0, w1, d1, y0, h, alza, u, 0.02) + Vector3(0, -alta - 0.08, 0)
			var dentro := _su_falda(w0, d0, w1, d1, y0, h, alza, u, 0.36) + Vector3(0, -alta - 0.10, 0)
			trave(fuori, dentro, 0.13, 0.15)
	grande = false


## Il colmo lungo uno spigolo del tetto (una fila di punti): tegole impilate, i dischi sui fianchi.
func colmo(punti: Array, larga := 0.34, alta := 0.34) -> void:
	grande = true
	for k in range(punti.size() - 1):
		var a: Vector3 = punti[k]
		var b: Vector3 = punti[k + 1]
		var piu := (b - a).normalized() * 0.05
		trave(a + Vector3(0, alta * 0.35, 0), b + piu + Vector3(0, alta * 0.35, 0), larga, alta, colmi, Vector2(0.25, 0.5), 3.0)
		palo(a + Vector3(0, alta * 0.80, 0), b + piu + Vector3(0, alta * 0.80, 0), larga * 0.30, larga * 0.30, colmi, 5)
	grande = false


## Il ceffo della Tigre in fondo a un colmo: la lastra, due corna, la punta.
func ceffo(o: Vector3, giro: float, m := 0.9) -> void:
	var t := _t
	_t = t * Transform3D(Basis(Vector3.UP, giro), o)
	scatola(Vector3(0, m * 0.5, -0.12), Vector3(m * 1.04, m * 1.02, 0.24), PIETRA, "")
	quadretto(-m * 0.5, 0.0, m * 0.5, m, 0.012, muso)
	for s in [-1.0, 1.0]:
		palo(Vector3(s * m * 0.34, m * 0.94, -0.10), Vector3(s * m * 0.62, m * 1.30, -0.06), m * 0.105, m * 0.075, PIETRA, 6)
		palo(Vector3(s * m * 0.62, m * 1.30, -0.06), Vector3(s * m * 0.58, m * 1.66, 0.04), m * 0.075, 0.006, PIETRA, 6)
	_t = t


## Un tetto a padiglione: `w`, `d` mezze misure alla gronda, `r` mezza lunghezza del colmo (che corre lungo x).
func tetto(w: float, d: float, y: float, h: float, r: float, alza := 0.45, strato := TEGOLE, m := 0.85) -> void:
	var t := _t
	for k in 4:
		_t = t * Transform3D(Basis(Vector3.UP, k * PI * 0.5), Vector3.ZERO)
		if k % 2 == 0:
			falda(w, d, r, 0.0, y, h, alza, strato)
		else:
			falda(d, w, 0.0, r, y, h, alza, strato)
	_t = t
	_spigoli(w, d, r, 0.0, y, h, alza, 1.0, strato)
	if strato == PAGLIA:
		for x in range(-2, 3):
			trave(Vector3(x * r * 0.42 - 0.55, y + h + 0.34, 0.75), Vector3(x * r * 0.42 + 0.55, y + h - 0.30, -0.75), 0.16, 0.16)
			trave(Vector3(x * r * 0.42 - 0.55, y + h + 0.34, -0.75), Vector3(x * r * 0.42 + 0.55, y + h - 0.30, 0.75), 0.16, 0.16)
		trave(Vector3(-r - 0.5, y + h + 0.02, 0), Vector3(r + 0.5, y + h + 0.02, 0), 0.34, 0.30)
	else:
		_cima(r, y + h, m)


func _spigoli(w: float, d: float, w1: float, d1: float, y: float, h: float, alza: float, fino_a: float, strato: int) -> void:
	if strato == PAGLIA:
		return
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var fila := []
			for j in 6:
				var p := _su_falda(w, d, w1, d1, y, h, alza, 1.0, fino_a * j / 5.0)
				fila.append(Vector3(p.x * sx, p.y, p.z * sz))
			colmo(fila, 0.30, 0.30)
			# la punta che si alza
			var g: Vector3 = fila[0]
			var via := Vector3(g.x, 0, g.z).normalized()
			palo(g + Vector3(0, 0.14, 0), g + via * 0.42 + Vector3(0, 0.42, 0), 0.13, 0.02, colmi, 5)


## Il colmo grande, coi ceffi alle due teste.
func _cima(r: float, y: float, m: float, corna := true) -> void:
	grande = true
	trave(Vector3(-r - 0.12, y + 0.10, 0), Vector3(r + 0.12, y + 0.10, 0), 0.46, 0.42, colmi, Vector2(0.25, 0.5), 3.0)
	trave(Vector3(-r - 0.16, y + 0.46, 0), Vector3(r + 0.16, y + 0.46, 0), 0.40, 0.36, colmi, Vector2(0.03, 0.22), 2.0)
	palo(Vector3(-r - 0.18, y + 0.72, 0), Vector3(r + 0.18, y + 0.72, 0), 0.15, 0.15, colmi, 6)
	grande = false
	if corna:
		for s in [-1.0, 1.0]:
			ceffo(Vector3(s * (r + 0.26), y - 0.12, 0), s * PI * 0.5, m)


## Un tetto coi timpani (padiglione sotto, due falde sopra): `g` a che punto della salita cominciano i timpani, `strato_t` di che sono fatti.
func tetto_timpani(w: float, d: float, y: float, h: float, r: float, g := 0.46, alza := 0.45, m := 1.0, strato_t := TELAIO) -> void:
	var t := _t
	var wg := lerpf(w, r, g)
	for k in 4:
		_t = t * Transform3D(Basis(Vector3.UP, k * PI * 0.5), Vector3.ZERO)
		if k % 2 == 1:
			falda(d, w, 0.0, r, y, h, alza, TEGOLE, g)
			continue
		falda(w, d, r, 0.0, y, h, alza, TEGOLE, g)
		# sopra il timpano le due falde restano larghe uguali, e sporgono
		grande = true
		var passi := 4
		var wt := wg + 0.42
		for j in passi:
			var t0 := lerpf(g, 1.0, float(j) / passi)
			var t1 := lerpf(g, 1.0, float(j + 1) / passi)
			var a := _su_falda(w, d, r, 0.0, y, h, 0.0, 0.0, t1)
			var b := _su_falda(w, d, r, 0.0, y, h, 0.0, 0.0, t0)
			for i in 4:
				var x0 := lerpf(-wt, wt, i / 4.0)
				var x1 := lerpf(-wt, wt, (i + 1) / 4.0)
				quadro(Vector3(x0, a.y, a.z), Vector3(x1, a.y, a.z), Vector3(x1, b.y, b.z), Vector3(x0, b.y, b.z), TEGOLE, PackedVector2Array([Vector2(x0, (1.0 - t1) * d) * 0.25, Vector2(x1, (1.0 - t1) * d) * 0.25,
						Vector2(x1, (1.0 - t0) * d) * 0.25, Vector2(x0, (1.0 - t0) * d) * 0.25]))
			for s in [-1.0, 1.0]:                                          # il colmo che scende sull'orlo, e il suo rovescio
				trave(Vector3(s * (wt - 0.10), b.y + 0.10, b.z), Vector3(s * (wt - 0.10), a.y + 0.10, a.z), 0.30, 0.30, colmi, Vector2(0.03, 0.22), 2.0)
				trave(Vector3(s * (wt - 0.02), b.y - 0.20, b.z), Vector3(s * (wt - 0.02), a.y - 0.20, a.z), 0.12, 0.34)
		grande = false
	_t = t
	_spigoli(w, d, r, 0.0, y, h, alza, g, TEGOLE)
	# i due timpani: il triangolo, la trave ai piedi, il ceffo
	var zg := d * (1.0 - g)
	var yg := y + h * pow(g, 1.32)
	for s in [-1.0, 1.0]:
		_t = t * Transform3D(Basis(Vector3.UP, s * PI * 0.5), Vector3.ZERO)
		var x := wg - 0.10
		for j in 4:
			var t0 := lerpf(g, 1.0, j / 4.0)
			var t1 := lerpf(g, 1.0, (j + 1) / 4.0)
			var za := d * (1.0 - t1)
			var zb := d * (1.0 - t0)
			quadro(Vector3(-za, y + h * pow(t1, 1.32), x), Vector3(za, y + h * pow(t1, 1.32), x), Vector3(zb, y + h * pow(t0, 1.32), x), Vector3(-zb, y + h * pow(t0, 1.32), x), strato_t)
			ombra(0.6, 0.6, 0.85, 0.85)
		trave(Vector3(-zg, yg + 0.10, x + 0.10), Vector3(zg, yg + 0.10, x + 0.10), 0.24, 0.30)
		var mt := minf(m * 1.25, (h - h * pow(g, 1.32)) * 0.62)
		quadretto(-mt * 0.5, yg + 0.30, mt * 0.5, yg + 0.30 + mt, x + 0.10, TIGRE)
	_t = t
	_cima(wg + 0.36, y + h, m)


## Quanto è alto il tetto sopra un muro che sta a `z` dal mezzo: la gronda a `g0`, la cima a `g1`. Dove la falda è già finita (timpani, colmo) non c'è limite.
static func alta(g0: float, g1: float, y: float, h: float, z: float, fino_a := 1.0) -> float:
	var t := (g0 - z) / maxf(g0 - g1, 0.01)
	return INF if t >= fino_a else y + h * pow(maxf(t, 0.0), 1.32)


## Le quattro pareti da `y0` fin dentro il tetto (`gw`, `gd` la gronda, `cw`, `cd` la cima, `y` e `h` come in `tetto` e `gonna`): fra il muro e le tegole non resta aria. `g`: dove cominciano
## i timpani; `oz`: di quanto il corpo della casa è spostato rispetto al suo tetto.
func fascia(w: float, d: float, y0: float, gw: float, gd: float, cw: float, cd: float, y: float, h: float, strato: int, g := 1.0, sopra := 0.45, oz := 0.0) -> void:
	var t := _t
	for k in 4:
		_t = t * Transform3D(Basis(Vector3.UP, k * PI * 0.5), Vector3.ZERO)
		var pari := k % 2 == 0
		var l := w if pari else d
		var z := d if pari else w
		var mio := alta(gd, cd, y, h, d + (oz if k == 0 else -oz)) if pari else alta(gw, cw, y, h, w, g)
		for i in 8:
			var x0 := lerpf(-l, l, i / 8.0)
			var x1 := lerpf(-l, l, (i + 1) / 8.0)
			var q := []
			for x: float in [x0, x1]:
				var lui := alta(gw, cw, y, h, absf(x), g) if pari else alta(gd, cd, y, h, absf((-x if k == 1 else x) + oz))
				q.append(minf(minf(mio, lui), y + h) - 0.14)
			quadro(Vector3(x0, q[0], z), Vector3(x1, q[1], z), Vector3(x1, y0, z), Vector3(x0, y0, z), strato)
			ombra(sopra, sopra, 1.0, 1.0)
	_t = t


# ------------------------------------------------------------------ porte, finestre, stoffe, fuoco
func finestra(x: float, y: float, w: float, h: float, z: float, accesa := true, tettuccio := false) -> void:
	quadretto(x - w * 0.5, y, x + w * 0.5, y + h, z + 0.015, FINESTRA if accesa else FINESTRA_BUIA, Rect2(0, 0, 0.5 if w < h * 0.8 else 1.0, 1))
	for s in [-1.0, 1.0]:
		trave(Vector3(x + s * (w * 0.5 + 0.05), y - 0.10, z + 0.05), Vector3(x + s * (w * 0.5 + 0.05), y + h + 0.10, z + 0.05), 0.14, 0.16)
	trave(Vector3(x - w * 0.5 - 0.18, y + h + 0.06, z + 0.06), Vector3(x + w * 0.5 + 0.18, y + h + 0.06, z + 0.06), 0.18, 0.15)
	trave(Vector3(x - w * 0.5 - 0.22, y - 0.07, z + 0.10), Vector3(x + w * 0.5 + 0.22, y - 0.07, z + 0.10), 0.26, 0.13)
	if tettuccio:
		var a := y + h + 0.42
		quadro(Vector3(x - w * 0.62, a, z), Vector3(x + w * 0.62, a, z), Vector3(x + w * 0.72, a - 0.30, z + 0.62), Vector3(x - w * 0.72, a - 0.30, z + 0.62), TEGOLE)
		quadro(Vector3(x + w * 0.62, a - 0.08, z), Vector3(x - w * 0.62, a - 0.08, z), Vector3(x - w * 0.72, a - 0.38, z + 0.62), Vector3(x + w * 0.72, a - 0.38, z + 0.62), ASSI)
		for s in [-1.0, 1.0]:
			trave(Vector3(x + s * w * 0.55, y + h * 0.62, z + 0.04), Vector3(x + s * w * 0.60, a - 0.40, z + 0.54), 0.09, 0.10)


## Un portone a due battenti dentro un telaio pesante. `carte_`: le strisce coi segni incollate agli stipiti.
func uscio(x: float, y: float, w: float, h: float, z: float, carte_ := 2, telaio := 0.30) -> void:
	quadretto(x - w * 0.5, y, x + w * 0.5, y + h, z + 0.02, PORTONE)
	for s in [-1.0, 1.0]:
		trave(Vector3(x + s * (w * 0.5 + telaio * 0.4), y - 0.05, z + 0.10), Vector3(x + s * (w * 0.5 + telaio * 0.4), y + h + 0.1, z + 0.10), telaio, telaio)
	trave(Vector3(x - w * 0.5 - telaio * 1.5, y + h + telaio * 0.5, z + 0.13), Vector3(x + w * 0.5 + telaio * 1.5, y + h + telaio * 0.5, z + 0.13), telaio * 1.15, telaio * 1.15)
	scatola(Vector3(x, y - 0.06, z + 0.26), Vector3(w + 0.7, 0.16, 0.55), PIETRA)
	for k in carte_:
		var s := -1.0 if k % 2 == 0 else 1.0
		carta(Vector3(x + s * (w * 0.5 + telaio * 0.4), y + h * (0.86 - 0.05 * k), z + 0.10 + telaio * 0.52), 0.22, 0.66 + 0.12 * (k % 3), k)


## Una striscia di carta che pende da `p` (guarda verso +z).
func carta(p: Vector3, w := 0.22, h := 0.8, quale := 0, molla := true) -> void:
	var u := (quale % 8) / 8.0
	for faccia_ in 2:
		for j in 2:
			var a := p + Vector3(-w * 0.5, -h * j * 0.5, 0.0)
			var b := p + Vector3(w * 0.5, -h * (j + 1) * 0.5, 0.0)
			var uv := [Vector2(u, 0.02 + 0.48 * j), Vector2(u + 0.125, 0.02 + 0.48 * j), Vector2(u + 0.125, 0.02 + 0.48 * (j + 1)), Vector2(u, 0.02 + 0.48 * (j + 1))]
			if faccia_ == 0:
				quadro(Vector3(a.x, a.y, a.z), Vector3(b.x, a.y, a.z), Vector3(b.x, b.y, a.z), Vector3(a.x, b.y, a.z), CARTE, PackedVector2Array(uv))
			else:
				quadro(Vector3(b.x, a.y, a.z - 0.01), Vector3(a.x, a.y, a.z - 0.01), Vector3(a.x, b.y, a.z - 0.01), Vector3(b.x, b.y, a.z - 0.01), CARTE, PackedVector2Array([uv[1], uv[0], uv[3], uv[2]]))
			if molla:
				appeso(h * j * 0.6, h * j * 0.6, h * (j + 1) * 0.6, h * (j + 1) * 0.6)


## Uno stendardo che pende da un'asta orizzontale, con l'orlo stracciato. `quale`: 0 l'artigliata sul rosso, 1 sul nero, 2 il teschio, 3 le strisce.
func stendardo(x: float, y: float, w: float, h: float, z: float, quale := 0, asta := true) -> void:
	var strato: int = stoffe[0 if quale < 2 else 1]
	var u0 := 0.5 * (quale % 2)
	var nx := 5
	var ny := 5
	if asta:
		palo(Vector3(x - w * 0.5 - 0.22, y + 0.03, z), Vector3(x + w * 0.5 + 0.22, y + 0.03, z), 0.05, 0.05, FERRO, 5)
	for i in nx:
		var xa := x - w * 0.5 + w * i / nx
		var xb := x - w * 0.5 + w * (i + 1) / nx
		var lunga := h * (1.0 - caso.randf_range(0.0, 0.16) - (0.05 if i % 2 == 0 else 0.0))
		for j in ny:
			var t0 := float(j) / ny
			var t1 := float(j + 1) / ny
			var ya := y - lunga * t0
			var yb := y - lunga * t1
			var p := [Vector3(xa, ya, z), Vector3(xb, ya, z), Vector3(xb, yb, z), Vector3(xa, yb, z)]
			var uv := [Vector2(u0 + 0.5 * i / nx, ya), Vector2(u0 + 0.5 * (i + 1) / nx, ya), Vector2(u0 + 0.5 * (i + 1) / nx, yb), Vector2(u0 + 0.5 * i / nx, yb)]
			for k in 4:
				uv[k].y = clampf((y - uv[k].y) / h, 0.0, 1.0)
			quadro(p[0], p[1], p[2], p[3], strato, PackedVector2Array(uv))
			appeso(h * t0 * 0.5, h * t0 * 0.5, h * t1 * 0.5, h * t1 * 0.5)
			quadro(p[1] - Vector3(0, 0, 0.015), p[0] - Vector3(0, 0, 0.015), p[3] - Vector3(0, 0, 0.015), p[2] - Vector3(0, 0, 0.015), strato, PackedVector2Array([uv[1], uv[0], uv[3], uv[2]]))
			appeso(h * t0 * 0.5, h * t0 * 0.5, h * t1 * 0.5, h * t1 * 0.5)


## Una fiamma, e la sua luce vera di notte (`luce` 0: solo la fiamma).
func fiamma(p: Vector3, alta := 1.0, luce := 1.0, raggio := 9.0) -> void:
	fuochi.append([_t * p, alta, vampa])
	if luce > 0.0:
		lumi.append([_t * (p + Vector3(0, 0.55 * alta, 0)), 3.0 * luce, raggio, chiarore])


## Una torcia sul muro (che sta a z): staffa, coppa di ferro, fuoco.
func torcia(x: float, y: float, z: float, luce := 1.0, m := 1.0) -> void:
	scatola(Vector3(x, y - 0.1, z + 0.05), Vector3(0.26, 0.7, 0.1) * m, FERRO, "")
	trave(Vector3(x, y - 0.30 * m, z + 0.06), Vector3(x, y - 0.16 * m, z + 0.46 * m), 0.09, 0.09, FERRO)
	prisma(Vector3(x, 0, z + 0.46 * m), 0.08 * m, 0.22 * m, y - 0.30 * m, y + 0.14 * m, FERRO, 6, 0.0, -1, true)
	fiamma(Vector3(x, y + 0.02, z + 0.46 * m), 1.05 * m, 0.0)
	if luce > 0.0:
		lumi.append([_t * Vector3(x, y + 0.6, z + 1.0 * m), 2.9 * luce, 9.0, Color(1.0, 0.70, 0.40)])


## Un cesto di ferro pieno di brace accesa (come quelli delle feste sul fiume): `o` è il fondo del cesto.
func cesto(o: Vector3, m := 1.0, luce := 1.0, raggio := 11.0) -> void:
	for g in 2:
		prisma(o, (0.24 + 0.16 * g) * m, (0.26 + 0.16 * g) * m, (0.02 + 0.42 * g) * m, (0.08 + 0.42 * g) * m, FERRO, 8, 0.0, -1, true)
	for k in 8:
		var a := TAU * k / 8.0
		trave(o + Vector3(sin(a) * 0.20 * m, 0.0, cos(a) * 0.20 * m), o + Vector3(sin(a) * 0.47 * m, 0.66 * m, cos(a) * 0.47 * m), 0.05 * m, 0.05 * m, FERRO)
	prisma(o, 0.26 * m, 0.36 * m, 0.10 * m, 0.36 * m, BRACE, 7, 0.0, BRACE)
	for k in 3:
		trave(o + Vector3(sin(k * 2.1) * 0.40, 0.22, cos(k * 2.1) * 0.40) * m, o + Vector3(sin(k * 2.1 + 2.7) * 0.22, 0.72, cos(k * 2.1 + 2.7) * 0.22) * m, 0.12 * m, 0.12 * m, TRAVE)
	fiamma(o + Vector3(0, 0.26 * m, 0), 1.9 * m, luce, raggio)


func catena(a: Vector3, b: Vector3, m := 0.22, freccia := 0.0) -> void:
	var n := maxi(1, int(a.distance_to(b) / m))
	for k in n:
		var t0 := (k + 0.08) / n
		var t1 := (k + 0.96) / n
		var p := a.lerp(b, t0) - Vector3(0, freccia * 4.0 * t0 * (1.0 - t0), 0)
		var q := a.lerp(b, t1) - Vector3(0, freccia * 4.0 * t1 * (1.0 - t1), 0)
		trave(p, q, 0.045 if k % 2 == 0 else 0.13, 0.13 if k % 2 == 0 else 0.045, FERRO)


## Una corda che pende fra due punti.
func corda(a: Vector3, b: Vector3, freccia: float, r := 0.035, strato := PAGLIA, passi := 7) -> Array:
	var fila := []
	for k in passi + 1:
		var t := float(k) / passi
		fila.append(a.lerp(b, t) - Vector3(0, freccia * 4.0 * t * (1.0 - t), 0))
	for k in passi:
		palo(fila[k], fila[k + 1], r, r, strato, 5)
	return fila


## Una lanterna di carta (rossa, o del colore che si vuole) appesa a `p`, alta 0,84 m per `m` = 1. Non sta nei mattoni: la disegna `accendi` con tutte le altre del posto, di carta vera (antico_carta.gdshader),
## col segno a pennello di `insegna`. `accesa` falso: la carta c'è, la fiamma no.
func lanterna_carta(p: Vector3, colore := Color(1.0, 0.36, 0.20), m := 1.0, accesa := true) -> void:
	fuochi.append(lanterna(_t * Transform3D(Basis.from_scale(Vector3.ONE * m), p), colore, insegna, accesa))


## La voce di una lanterna fra i `fuochi`: [dove, tinta della carta (lineare; l'alfa è il segno più un numero a caso, sotto zero se è spenta)].
static func lanterna(dove: Transform3D, colore: Color, segno := MEZZALUNA, accesa := true) -> Array:
	var h := fposmod(dove.origin.x * 12.9898 + dove.origin.y * 37.719 + dove.origin.z * 78.233, 1.0)
	var c := colore.srgb_to_linear()
	c.a = (float(segno) + 0.02 + 0.96 * h) * (1.0 if accesa else -1.0)
	return [dove * Transform3D(Basis(Vector3.UP, PI * 0.5 + (h - 0.5) * 1.1).scaled(Vector3.ONE * 0.453), Vector3.ZERO), c]


# ------------------------------------------------------------------ la roba
func cassa(o: Vector3, m: Vector3, giro := 0.0, strato := RITTE) -> void:
	var t := _t
	_t = t * Transform3D(Basis(Vector3.UP, giro), o)
	var c := Vector3(0, m.y * 0.5, 0)
	for k in 4:
		var u := _t
		_t = u * Transform3D(Basis(Vector3.UP, k * PI * 0.5), Vector3.ZERO)
		var l := m.x if k % 2 == 0 else m.z
		quadretto(-l * 0.5, 0.0, l * 0.5, m.y, (m.z if k % 2 == 0 else m.x) * 0.5, strato, Rect2(0.02, 0.06, 0.5, 0.88))
		_t = u
	quadro(Vector3(-m.x, m.y * 2, -m.z) * 0.5, Vector3(m.x, m.y * 2, -m.z) * 0.5, Vector3(m.x, m.y * 2, m.z) * 0.5, Vector3(-m.x, m.y * 2, m.z) * 0.5, strato, PackedVector2Array([Vector2(0, 0.2), Vector2(0.4, 0.2), Vector2(0.4, 0.45), Vector2(0, 0.45)]))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			trave(Vector3(sx * m.x * 0.5, 0, sz * m.z * 0.5), Vector3(sx * m.x * 0.5, m.y + 0.02, sz * m.z * 0.5), 0.09, 0.09)
	c = c
	_t = t


func botte(o: Vector3, r := 0.42, h := 1.0, giacente := false, giro := 0.0) -> void:
	var t := _t
	_t = t * Transform3D(Basis(Vector3.UP, giro) * (Basis.from_euler(Vector3(PI * 0.5, 0, 0)) if giacente else Basis()), o)
	var prof := [[0.0, 0.84], [0.28, 1.0], [0.72, 1.0], [1.0, 0.84]]
	for j in 3:
		for k in 9:
			var a := TAU * k / 9.0
			var b := TAU * (k + 1) / 9.0
			var ra: float = r * prof[j][1]
			var rb: float = r * prof[j + 1][1]
			var ya: float = h * prof[j][0]
			var yb: float = h * prof[j + 1][0]
			quadro(Vector3(sin(a) * rb, yb, cos(a) * rb), Vector3(sin(b) * rb, yb, cos(b) * rb), Vector3(sin(b) * ra, ya, cos(b) * ra), Vector3(sin(a) * ra, ya, cos(a) * ra), RITTE,
					PackedVector2Array([Vector2(k * 0.166, 0.62 - 0.12 * (j + 1)), Vector2((k + 1) * 0.166, 0.62 - 0.12 * (j + 1)), Vector2((k + 1) * 0.166, 0.62 - 0.12 * j), Vector2(k * 0.166, 0.62 - 0.12 * j)]))
	for y in [0.16, 0.84]:
		prisma(Vector3.ZERO, r * 0.955, r * 0.955, h * y - 0.035, h * y + 0.035, FERRO, 9)
	for y in ([1.0] if not giacente else [0.0, 1.0]):
		prisma(Vector3.ZERO, r * 0.80, r * 0.80, h * y - 0.05, h * y - 0.04 if y > 0.5 else 0.04, RITTE, 9, 0.0, RITTE, y < 0.5)
	_t = t


## Un mucchio di ceppi contro un muro (che sta a z), largo `w` e alto `h`.
func legna(x: float, w: float, h: float, z: float, fondo := 0.7) -> void:
	scatola(Vector3(x, h * 0.5, z + fondo * 0.5), Vector3(w, h, fondo), CEPPI, "sd", Vector2.ZERO, TRAVE)
	for s in [-1.0, 1.0]:
		trave(Vector3(x + s * (w * 0.5 + 0.06), 0, z + fondo * 0.7), Vector3(x + s * (w * 0.5 + 0.06), h + 0.25, z + fondo * 0.7), 0.12, 0.12)


# ------------------------------------------------------------------ tetti a piani, forme scolpite, piante
## Una gonna di tetto attorno a un piano: `w`, `d` mezze misure alla gronda; `wi`, `di` quelle del muro a cui si appoggia.
func gonna(w: float, d: float, wi: float, di: float, y: float, h: float, alza := 0.35) -> void:
	var t := _t
	for k in 4:
		_t = t * Transform3D(Basis(Vector3.UP, k * PI * 0.5), Vector3.ZERO)
		if k % 2 == 0:
			falda(w, d, wi, di, y, h, alza)
		else:
			falda(d, w, di, wi, y, h, alza)
	_t = t
	_spigoli(w, d, wi, di, y, h, alza, 1.0, TEGOLE)


## Due falde dritte e un colmo, lungo x: la copertura di un muro, di una porta, di un pozzo. `l` mezza lunghezza, `d` quanto sporge.
func tettuccio(l: float, d: float, y: float, h: float, ceffi := 0.0) -> void:
	var t := _t
	for k in 2:
		_t = t * Transform3D(Basis(Vector3.UP, k * PI), Vector3.ZERO)
		var a := y + h
		quadro(Vector3(-l, a, 0), Vector3(l, a, 0), Vector3(l, y, d), Vector3(-l, y, d), TEGOLE)
		quadro(Vector3(l, a - 0.14, 0), Vector3(-l, a - 0.14, 0), Vector3(-l, y - 0.14, d - 0.02), Vector3(l, y - 0.14, d - 0.02), ASSI)
		ombra(0.5, 0.5, 0.7, 0.7)
		quadro(Vector3(-l, y + 0.02, d + 0.01), Vector3(l, y + 0.02, d + 0.01), Vector3(l, y - 0.15, d - 0.01), Vector3(-l, y - 0.15, d - 0.01), colmi, PackedVector2Array([Vector2(-l * 0.62, 0.045), Vector2(l * 0.62, 0.045), Vector2(l * 0.62, 0.205), Vector2(-l * 0.62, 0.205)]))
		quadro(Vector3(-l, a, 0), Vector3(-l, y, d), Vector3(-l, y - 0.14, d), Vector3(-l, a - 0.14, 0), TRAVE)
		quadro(Vector3(l, y, d), Vector3(l, a, 0), Vector3(l, a - 0.14, 0), Vector3(l, y - 0.14, d), TRAVE)
	_t = t
	trave(Vector3(-l - 0.06, y + h + 0.07, 0), Vector3(l + 0.06, y + h + 0.07, 0), 0.30, 0.28, colmi, Vector2(0.03, 0.22), 2.0)
	if ceffi > 0.0:
		for s in [-1.0, 1.0]:
			ceffo(Vector3(s * (l + 0.10), y + h - 0.10, 0), s * PI * 0.5, ceffi)


## Una forma scolpita (tools/effetti) messa in opera come il resto: facce piane e la materia distesa dalla parte in cui guardano, `larga` metri per texture. Il rosso dei vertici è la luce che arriva.
## `sopra`: la materia delle facce che guardano in su (la neve che ci si è posata).
func scolpito(m: Mesh, dove: Transform3D, strato: int, larga := 4.0, buio := 0.35, sopra := -1) -> void:
	var arr := m.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var c: PackedColorArray = arr[Mesh.ARRAY_COLOR] if arr[Mesh.ARRAY_COLOR] != null else PackedColorArray()
	var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var lisce: PackedVector3Array = arr[Mesh.ARRAY_NORMAL] if arr[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
	var t := _t * dove
	var tn := t.basis.inverse().transposed()
	var vv := t * v
	var g := 1.0 if grande else 0.0
	for k in range(0, ix.size(), 3):
		var a := vv[ix[k]]
		var b := vv[ix[k + 1]]
		var d := vv[ix[k + 2]]
		var n := (d - a).cross(b - a).normalized()
		var q := _v.size()
		var piu := n.abs()
		for j in 3:
			var p := vv[ix[k + j]]
			_v.append(p)
			_n.append(n if lisce.is_empty() else (tn * lisce[ix[k + j]]).normalized())
			_u.append((Vector2(p.x, p.z) if piu.y > piu.x and piu.y > piu.z else (Vector2(p.z, -p.y) if piu.x > piu.z else Vector2(p.x, -p.y))) / larga)
			_u2.append(Vector2(sopra if sopra >= 0 and n.y > 0.45 else strato, g))
			var l := lerpf(buio, 1.0, c[ix[k + j]].r) if not c.is_empty() else 1.0
			_c.append(Color(tinta.r * l, tinta.g * l, tinta.b * l, tinta.a))
		_i.append_array([q, q + 1, q + 2])


## Una curva morbida per i punti dati, con un raggio a ogni punto: costole, zanne, rami.
func curva(punti: Array, raggi: Array, strato: int, lati := 6, passi := 3) -> void:
	var fila := []
	var rr := []
	for i in range(punti.size() - 1):
		var a: Vector3 = punti[maxi(i - 1, 0)]
		var b: Vector3 = punti[i]
		var c: Vector3 = punti[i + 1]
		var d: Vector3 = punti[mini(i + 2, punti.size() - 1)]
		for j in passi:
			var t := float(j) / passi
			fila.append(b.cubic_interpolate(c, a, d, t))
			rr.append(lerpf(raggi[i], raggi[i + 1], t))
	fila.append(punti[-1])
	rr.append(raggi[-1])
	for i in range(fila.size() - 1):
		palo(fila[i], fila[i + 1], rr[i], rr[i + 1], strato, lati, -1, i == fila.size() - 2)


## Un ciuffo di foglie ritagliate, a croce, che si muovono: `p` è dove sono attaccate, `m` quanto è largo.
func fronda(p: Vector3, m: float, giro: float, giu := 0.0) -> void:
	for k in 2:
		var x := Vector3(cos(giro + k * 1.75), 0, -sin(giro + k * 1.75)) * m * 0.5
		var z := Vector3(-x.z, 0, x.x).normalized() * giu * m
		var a := p - x + Vector3(0, m * 0.06, 0)
		var b := p + x + Vector3(0, m * 0.06, 0)
		var c := p + x + z - Vector3(0, m * 0.94, 0)
		var d := p - x + z - Vector3(0, m * 0.94, 0)
		quadro(a, b, c, d, FOGLIE, PackedVector2Array([Vector2(0.02, 0.01), Vector2(0.98, 0.01), Vector2(0.98, 0.86), Vector2(0.02, 0.86)]))
		appeso(0.2, 0.2, m * 0.55, m * 0.55)
		quadro(b, a, d, c, FOGLIE, PackedVector2Array([Vector2(0.98, 0.01), Vector2(0.02, 0.01), Vector2(0.02, 0.86), Vector2(0.98, 0.86)]))
		appeso(0.2, 0.2, m * 0.55, m * 0.55)


## Una macchia di bambù vivo: canne che si allargano salendo, le foglie da metà in su.
func bambu(o: Vector3, quante := 5, alto := 7.0, largo := 0.5) -> void:
	for k in quante:
		var a := caso.randf() * TAU
		var r := largo * sqrt(caso.randf())
		var h := alto * caso.randf_range(0.7, 1.12)
		var p := o + Vector3(sin(a) * r, -0.1, cos(a) * r)
		var via := Vector3(sin(a), 0, cos(a)) * h * caso.randf_range(0.06, 0.16)
		var m := p + Vector3(0, h * 0.55, 0) + via * 0.30
		var q := p + Vector3(0, h, 0) + via
		var canna: int = [2, 5, 1, 7][k % 4]
		palo(p, m, 0.062, 0.052, CANNE, 5, canna)
		palo(m, q, 0.052, 0.016, CANNE, 5, canna)
		for j in 4:
			var t := 0.42 + 0.19 * j
			var dove := m.lerp(q, (t - 0.42) / 0.58)
			fronda(dove + Vector3(0, 0.2, 0), caso.randf_range(1.3, 2.0) * (1.05 - 0.10 * j), caso.randf() * TAU, caso.randf_range(-0.25, 0.25))


func candela(p: Vector3, alta := 0.22) -> void:
	prisma(p, 0.045, 0.038, 0.0, alta, OSSO, 5, 0.0, OSSO)
	fuochi.append([_t * (p + Vector3(0, alta - 0.02, 0)), 0.22, vampa])


## Un teschio piccolo dipinto non basta da vicino: qualche teschio vero, in fila o appeso (modelli/ossa.glb).
func teschio(m: Mesh, p: Vector3, giro: float, misura := 1.0, piega := 0.0) -> void:
	scolpito(m, Transform3D(Basis(Vector3.UP, giro) * Basis(Vector3.RIGHT, piega) * Basis.from_scale(Vector3.ONE * misura), p), OSSO, 1.1, 0.12)


## Tutti i fuochi di un posto in un disegno solo (`fuochi`, come li raccolgono i cantieri: punto, altezza, colore), e in un altro tutte le lanterne di carta (`lanterna`).
static func accendi(tutti: Array, dove: Node3D) -> void:
	var quali: Array = []
	var carte: Array = []
	for f: Array in tutti:
		(carte if f[0] is Transform3D else quali).append(f)
	if not carte.is_empty():
		if _carta == null:
			_carta = ShaderMaterial.new()
			_carta.shader = load("res://shader/antico_carta.gdshader")
		var lm := MultiMesh.new()
		lm.transform_format = MultiMesh.TRANSFORM_3D
		lm.use_custom_data = true
		lm.mesh = ArenaLoto.lanterna_grande(12, 6)
		lm.instance_count = carte.size()
		for i in range(carte.size()):
			lm.set_instance_transform(i, carte[i][0])
			lm.set_instance_custom_data(i, carte[i][1])
		var li := MultiMeshInstance3D.new()
		li.name = "lanterne_di_carta"
		li.multimesh = lm
		li.material_override = _carta
		li.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		dove.add_child(li)
	if quali.is_empty():
		return
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = q
	mm.instance_count = quali.size()
	for i in range(quali.size()):
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * float(quali[i][1])), quali[i][0]))
		mm.set_instance_color(i, quali[i][2])
	var mi := MultiMeshInstance3D.new()
	mi.name = "fuochi"
	mi.multimesh = mm
	mi.material_override = Antico.fiamma()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dove.add_child(mi)
