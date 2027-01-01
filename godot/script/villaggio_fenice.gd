extends VillaggioAntico
## Il Borgo delle Braci (regno della Fenice), rifatto nello stile antico il 31 dicembre. La Fenice è scesa qui a bruciare, una volta sola, e quel rogo non si è più spento: attorno ci è cresciuto un borgo di
## carbonai, fornaciai, tintori e tegolai, che di fuoco vivono. Sopra la porta grande i fabbri l'hanno rifatta di ferro, come se la ricordavano: le ali aperte da una torre all'altra e il fuoco nella gabbia
## del petto. Assi bruciate apposta (così non bruciano più), pali di lacca scrostata, mattoni anneriti, tegole rosse, e brace dappertutto: nei canaletti ai lati della strada, sotto l'uovo in piazza, in cima
## alla Torre del Rogo.
## (Prima era tutto scolpito, con due ventagli ai lati della porta: all'autore non è piaciuto.)

const K := preload("res://script/cantiere.gd")
const LANTERNA := Color(1.0, 0.36, 0.14)
const CALDA := Color(1.0, 0.58, 0.30)

var _case := 0
var _ferro := {}
var _insieme := {}                    # i cantieri che ospitano anche altro: meno disegni, senza mettere insieme cose lontane


## Il cantiere del Borgo: quello di tutti, con le tegole rosse anche dove quello di tutti mette le nere, le formelle della Fenice e i colmi coi dischi della fiamma (la metà di sopra di LINGUE).
class CantiereBraci extends Cantiere:
	func palo(a: Vector3, b: Vector3, ra: float, rb: float, strato := TRAVE, lati := 6, canna := -1, capo := false) -> void:
		if strato != LINGUE:
			super(a, b, ra, rb, strato, lati, canna, capo)
			return
		var lung := a.distance_to(b)
		if lung < 0.01:
			return
		var z := (b - a) / lung
		var x := (Vector3.BACK if absf(z.y) > 0.7 else Vector3.UP).cross(z).normalized()
		var y := z.cross(x)
		for k in lati:                                              # solo la fascia delle tegole piatte: sotto comincia il fregio
			var p := x * cos(TAU * k / lati) + y * sin(TAU * k / lati)
			var q := x * cos(TAU * (k + 1) / lati) + y * sin(TAU * (k + 1) / lati)
			var v0 := 0.26 + 0.22 * absf(1.0 - 2.0 * k / lati)
			var v1 := 0.26 + 0.22 * absf(1.0 - 2.0 * (k + 1) / lati)
			quadro(b + p * rb, b + q * rb, a + q * ra, a + p * ra, strato, PackedVector2Array([Vector2(lung * 0.3, v0), Vector2(lung * 0.3, v1), Vector2(0, v1), Vector2(0, v0)]))

	func gonna(w: float, d: float, wi: float, di: float, y: float, h: float, alza := 0.35) -> void:
		var t := _t
		for k in 4:
			_t = t * Transform3D(Basis(Vector3.UP, k * PI * 0.5), Vector3.ZERO)
			if k % 2 == 0:
				falda(w, d, wi, di, y, h, alza, ROSSE)
			else:
				falda(d, w, di, wi, y, h, alza, ROSSE)
		_t = t
		_spigoli(w, d, wi, di, y, h, alza, 1.0, ROSSE)

	func tettuccio(l: float, d: float, y: float, h: float, ceffi := 0.0) -> void:
		var t := _t
		var a := y + h
		for k in 2:
			_t = t * Transform3D(Basis(Vector3.UP, k * PI), Vector3.ZERO)
			quadro(Vector3(-l, a, 0), Vector3(l, a, 0), Vector3(l, y, d), Vector3(-l, y, d), ROSSE)
			quadro(Vector3(l, a - 0.14, 0), Vector3(-l, a - 0.14, 0), Vector3(-l, y - 0.14, d - 0.02), Vector3(l, y - 0.14, d - 0.02), CARBONE)
			ombra(0.6, 0.6, 0.8, 0.8)
			quadro(Vector3(-l, y + 0.02, d + 0.01), Vector3(l, y + 0.02, d + 0.01), Vector3(l, y - 0.15, d - 0.01), Vector3(-l, y - 0.15, d - 0.01), colmi, PackedVector2Array([Vector2(-l * 0.62, 0.045), Vector2(l * 0.62, 0.045), Vector2(l * 0.62, 0.205), Vector2(-l * 0.62, 0.205)]))
			quadro(Vector3(-l, a, 0), Vector3(-l, y, d), Vector3(-l, y - 0.14, d), Vector3(-l, a - 0.14, 0), LACCA)
			quadro(Vector3(l, y, d), Vector3(l, a, 0), Vector3(l, a - 0.14, 0), Vector3(l, y - 0.14, d), LACCA)
		_t = t
		trave(Vector3(-l - 0.06, a + 0.07, 0), Vector3(l + 0.06, a + 0.07, 0), 0.30, 0.28, colmi, Vector2(0.03, 0.22), 2.0)
		if ceffi > 0.0:
			for s in [-1.0, 1.0]:
				ceffo(Vector3(s * (l + 0.10), a - 0.10, 0), s * PI * 0.5, ceffi)

	## I conci agli spigoli sono di pietra annerita: chiara, si mangiava il mattone.
	func scarpa(w: float, d: float, y0: float, y1: float, larga: float, strato := MATTONE, conci := true, passi := 3) -> void:
		super(w, d, y0, y1, larga, strato, false, passi)
		if not conci:
			return
		var era := tinta
		var n := maxi(1, int((y1 - y0) / 0.58))
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				for j in n:
					var y := y0 + (j + 0.5) * (y1 - y0) / n
					var f := larga * pow(1.0 - (y - y0) / (y1 - y0), 1.8)
					var a: bool = (j % 2 == 0) == (sx * sz > 0.0)
					var m := Vector3(1.10 if a else 0.58, (y1 - y0) / n - 0.035, 0.58 if a else 1.10)
					tinta = Color(0.66, 0.46, 0.35) * caso.randf_range(0.78, 1.12)
					tinta.a = era.a
					scatola(Vector3(sx * (w + f + 0.07 - m.x * 0.5), y, sz * (d + f + 0.07 - m.z * 0.5)), m, PIETRA, "s", Vector2(j * 1.3, sx * 0.7))
		tinta = era

	## In fondo ai colmi: la formella della Fenice su una lastra di ferro, con tre lame per cresta.
	func ceffo(o: Vector3, giro: float, m := 0.9) -> void:
		var t := _t
		_t = t * Transform3D(Basis(Vector3.UP, giro), o)
		scatola(Vector3(0, m * 0.5, -0.12), Vector3(m * 1.04, m * 1.02, 0.24), FERRO, "")
		quadretto(-m * 0.5, 0.0, m * 0.5, m, 0.012, muso)
		for k in 3:
			var via := Vector3((k - 1) * 0.42, 1.0, 0.10).normalized()
			trave(Vector3((k - 1) * m * 0.30, m * 0.98, -0.12), Vector3((k - 1) * m * 0.30, m * 0.98, -0.12) + via * m * (0.52 if k == 1 else 0.36), m * 0.17, 0.07, BRONZO if k != 1 else FERRO)
			palo(Vector3((k - 1) * m * 0.30, m * 0.98, -0.12) + via * m * (0.50 if k == 1 else 0.34), Vector3((k - 1) * m * 0.30, m * 0.98, -0.12) + via * m * (0.86 if k == 1 else 0.62), m * 0.085, 0.004, FERRO, 4)
		_t = t

	## Il legno bruciato di tutti ha i lustri freddi: qui, coi rossi attorno, si scaldano.
	func quadro(a: Vector3, b: Vector3, c: Vector3, d: Vector3, strato: int, uv := PackedVector2Array(), sposta := Vector2.ZERO) -> void:
		var era := tinta
		if strato == CARBONE:
			tinta = Color(era.r, era.g * 0.86, era.b * 0.76, era.a)
		super(a, b, c, d, strato, uv, sposta)
		tinta = era
		if d.is_equal_approx(a) or d.is_equal_approx(c):                 # gli spicchi dei tappi: il secondo triangolo non ha area, e di spicchi ce ne sono quattromila
			_i.resize(_i.size() - 3)

	## Il tetto coi timpani di tutti, con le tegole rosse e la formella della Fenice.
	func tetto_timpani(w: float, d: float, y: float, h: float, r: float, g := 0.46, alza := 0.45, m := 1.0, strato_t := CARBONE) -> void:
		var t := _t
		var wg := lerpf(w, r, g)
		for k in 4:
			_t = t * Transform3D(Basis(Vector3.UP, k * PI * 0.5), Vector3.ZERO)
			if k % 2 == 1:
				falda(d, w, 0.0, r, y, h, alza, ROSSE, g)
				continue
			falda(w, d, r, 0.0, y, h, alza, ROSSE, g)
			grande = true
			var wt := wg + 0.42
			for j in 4:
				var t0 := lerpf(g, 1.0, j / 4.0)
				var t1 := lerpf(g, 1.0, (j + 1) / 4.0)
				var a := _su_falda(w, d, r, 0.0, y, h, 0.0, 0.0, t1)
				var b := _su_falda(w, d, r, 0.0, y, h, 0.0, 0.0, t0)
				for i in 4:
					var x0 := lerpf(-wt, wt, i / 4.0)
					var x1 := lerpf(-wt, wt, (i + 1) / 4.0)
					quadro(Vector3(x0, a.y, a.z), Vector3(x1, a.y, a.z), Vector3(x1, b.y, b.z), Vector3(x0, b.y, b.z), ROSSE, PackedVector2Array([Vector2(x0, (1.0 - t1) * d) * 0.25, Vector2(x1, (1.0 - t1) * d) * 0.25,
							Vector2(x1, (1.0 - t0) * d) * 0.25, Vector2(x0, (1.0 - t0) * d) * 0.25]))
				for s in [-1.0, 1.0]:
					trave(Vector3(s * (wt - 0.10), b.y + 0.10, b.z), Vector3(s * (wt - 0.10), a.y + 0.10, a.z), 0.30, 0.30, colmi, Vector2(0.03, 0.22), 2.0)
					trave(Vector3(s * (wt - 0.02), b.y - 0.20, b.z), Vector3(s * (wt - 0.02), a.y - 0.20, a.z), 0.12, 0.34, LACCA)
			grande = false
		_t = t
		_spigoli(w, d, r, 0.0, y, h, alza, g, ROSSE)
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
			trave(Vector3(-zg, yg + 0.10, x + 0.10), Vector3(zg, yg + 0.10, x + 0.10), 0.24, 0.30, LACCA)
			var mt := minf(m * 1.25, (h - h * pow(g, 1.32)) * 0.62)
			quadretto(-mt * 0.5, yg + 0.30, mt * 0.5, yg + 0.30 + mt, x + 0.10, muso)
		_t = t
		_cima(wg + 0.36, y + h, m)

	## Il colmo sugli spigoli: quattro facce per pezzo invece di undici. Sotto i tetti non si vede, e di tetti ce ne sono venti.
	func colmo(punti: Array, larga := 0.34, alta := 0.34) -> void:
		grande = true
		var u0 := 0.0
		for k in range(punti.size() - 1):
			var a: Vector3 = punti[k]
			var b: Vector3 = punti[k + 1]
			var u1 := u0 + a.distance_to(b) / 3.0
			b += (b - a).normalized() * 0.05
			var x := Vector3.UP.cross(b - a).normalized() * larga * 0.5
			var giro := [[x * 1.08, -0.28], [x * 0.88, alta * 0.78], [Vector3.ZERO, alta * 1.18], [x * -0.88, alta * 0.78], [x * -1.08, -0.28]]      # i fianchi entrano nelle tegole: accanto allo spigolo il tetto scende
			var alto := Vector3(0, 0.16 if k == 0 else 0.0, 0)          # all'angolo della gronda no, sennò pendono davanti ai dischi
			for j in 4:                                                  # due fianchi e due spioventi: niente sotto, niente teste nascoste
				var p: Vector3 = giro[j][0] + Vector3(0, giro[j][1], 0)
				var q: Vector3 = giro[j + 1][0] + Vector3(0, giro[j + 1][1], 0)
				var pa := p + (alto if j == 0 else Vector3.ZERO)
				var qa := q + (alto if j == 3 else Vector3.ZERO)
				var va: float = [0.49, 0.32, 0.26, 0.32][j]
				var vb: float = [0.32, 0.26, 0.32, 0.49][j]
				quadro(b + p, b + q, a + qa, a + pa, colmi, PackedVector2Array([Vector2(u1, va), Vector2(u1, vb), Vector2(u0, vb), Vector2(u0, va)]))
			if k == 0:
				var su := Vector3(0, alta * 0.78, 0)
				quadro(a + x * 0.88 + su, a - x * 0.88 + su, a - x * 1.08, a + x * 1.08, colmi, PackedVector2Array([Vector2(0, 0.27), Vector2(0.1, 0.27), Vector2(0.1, 0.37), Vector2(0, 0.37)]))
				ombra(0.7, 0.7, 0.7, 0.7)
			u0 = u1
		grande = false

	## I travicelli delle gronde (li mette `falda`) senza le facce che stanno contro le assi; tutto il resto com'era.
	func trave(a: Vector3, b: Vector3, lx: float, ly: float, strato := TRAVE, banda := Vector2(-1, -1), passo := 4.0) -> void:
		if not grande or strato != TRAVE or lx != 0.13 or ly != 0.15:
			super(a, b, lx, ly, strato, banda, passo)
			return
		var z := (b - a).normalized()
		var x := Vector3.UP.cross(z).normalized() * lx * 0.5
		var y := z.cross(x).normalized() * ly * 0.5
		var u := a.distance_to(b) * 0.25
		var v := fposmod(a.x * 0.37 + a.z * 0.29, 0.75)
		for j in 3:
			var n: Vector3 = [x, -y, -x][j]
			var r: Vector3 = [y, x, -y][j]
			quadro(b + n - r, b + n + r, a + n + r, a + n - r, TRAVE, PackedVector2Array([Vector2(u, v), Vector2(u, v + 0.04), Vector2(0, v + 0.04), Vector2(0, v)]))
			if j == 1:
				ombra(0.6, 0.6, 0.6, 0.6)
		quadro(a + x + y, a - x + y, a - x - y, a + x - y, TRAVE, PackedVector2Array([Vector2(v, 0.02), Vector2(v + 0.03, 0.02), Vector2(v + 0.03, 0.06), Vector2(v, 0.06)]))

	## Le corde stanno sopra i sei metri: tre facce bastano.
	func corda(a: Vector3, b: Vector3, freccia: float, r := 0.035, strato := PAGLIA, passi := 7) -> Array:
		var fila := []
		for k in passi + 1:
			var t := float(k) / passi
			fila.append(a.lerp(b, t) - Vector3(0, freccia * 4.0 * t * (1.0 - t), 0))
		for k in passi:
			palo(fila[k], fila[k + 1], r * 1.15, r * 1.15, strato, 3)
		return fila

	## Il cesto della brace, coi ferri tondi e più leggeri: ce ne sono ventitré.
	func cesto(o: Vector3, m := 1.0, luce := 1.0, raggio := 11.0) -> void:
		for g in 2:
			prisma(o, (0.24 + 0.16 * g) * m, (0.26 + 0.16 * g) * m, (0.02 + 0.42 * g) * m, (0.08 + 0.42 * g) * m, FERRO, 7, 0.0, -1, true)
		for k in 7:
			var via := Vector3(sin(TAU * k / 7.0), 0, cos(TAU * k / 7.0)) * m
			palo(o + via * 0.20, o + via * 0.47 + Vector3(0, 0.66 * m, 0), 0.034 * m, 0.028 * m, FERRO, 3)
		prisma(o, 0.26 * m, 0.36 * m, 0.10 * m, 0.36 * m, BRACE, 7, 0.0, BRACE)
		for k in 2:
			trave(o + Vector3(sin(k * 2.1) * 0.40, 0.22, cos(k * 2.1) * 0.40) * m, o + Vector3(sin(k * 2.1 + 2.7) * 0.22, 0.72, cos(k * 2.1 + 2.7) * 0.22) * m, 0.12 * m, 0.12 * m, CARBONE)
		fiamma(o + Vector3(0, 0.26 * m, 0), 1.9 * m, luce, raggio)


func prepara() -> void:
	_ferro = forme("res://modelli/fenice_ferro.glb")


func _vesti(c: Cantiere) -> void:
	c.stoffe = [K.DRAPPI, K.DRAPPI_ARSI]
	c.muso = K.FENICE
	c.insegna = K.PIUMA
	c.colmi = K.LINGUE
	c.chiarore = Color(1.0, 0.66, 0.36)


## Come nel telaio, ma con il cantiere del Borgo.
func apri(dove := Vector3.ZERO, giro := 0.0, vista := VISTA, ombra := true, terra := false) -> Cantiere:
	var c := CantiereBraci.new()
	c.casa = Transform3D(Basis(Vector3.UP, giro), dove)
	c.caso.seed = hash(regno) + _aperti.size() * 77
	_vesti(c)
	c.qui()
	_aperti.append([c, 95.0 if vista == 200.0 else vista, ombra, terra])      # duecento sono campana, altarino e albero: dietro le mura, da novanta metri, non si vedono
	return c


## Quello che si vede sempre insieme sta in un disegno solo: il primo che chiede `nome` presta il cantiere, gli altri ci disegnano dentro, ognuno al suo posto.
func _con(c: Cantiere, nome: String) -> Cantiere:
	if not _insieme.has(nome):
		_insieme[nome] = c
		return c
	var altro: Cantiere = _insieme[nome]
	altro.casa = c.casa
	return altro.qui() as Cantiere


# ------------------------------------------------------------------ gli attrezzi del Borgo
## Un punto su una curva morbida che passa per `p` (u da 0 a 1).
static func _su_curva(p: Array, u: float) -> Vector3:
	var n := p.size() - 1
	var f := clampf(u, 0.0, 1.0) * n
	var i := mini(int(f), n - 1)
	return (p[i] as Vector3).cubic_interpolate(p[i + 1], p[maxi(i - 1, 0)], p[mini(i + 2, n)], f - i)


## Una penna di lamiera: una lastra a due acque, a punta, che parte da `p` e va verso `d`; `su` è la parte che guarda. Si vede davanti e dietro (il rovescio è piatto). `quarto`: 0 ferro con la costola calda, 1 bronzo (PIUME).
## `piega` di quanto la punta viene avanti, `falce` di quanto si torce di lato (metri); `calda`: la brace sta in punta invece che alla radice. `corta`: tre pezzi invece di cinque, per le piccole.
func _penna(c: Cantiere, p: Vector3, d: Vector3, su: Vector3, lunga: float, larga: float, quarto := 0, piega := 0.0, falce := 0.0, calda := false, corta := false) -> void:
	d = d.normalized()
	var lato := d.cross(su).normalized()
	su = lato.cross(d).normalized()
	var tt := [0.0, 0.40, 0.80, 1.0] if corta else [0.0, 0.14, 0.40, 0.66, 0.86, 1.0]
	var ww := [0.29, 0.50, 0.41, 0.0] if corta else [0.27, 0.38, 0.50, 0.50, 0.36, 0.0]
	var mezzo := []
	for t: float in tt:
		mezzo.append(p + d * lunga * t + su * (piega * t * t) + lato * (falce * t * t))
	var u0 := 0.25 * quarto + 0.006
	var um := 0.25 * quarto + 0.125
	var u1 := 0.25 * quarto + 0.244
	for j in tt.size() - 1:
		var a: Vector3 = mezzo[j]
		var b: Vector3 = mezzo[j + 1]
		var la := lato * larga * float(ww[j])
		var lb := lato * larga * float(ww[j + 1])
		var ca := su * larga * 0.40 * float(ww[j])
		var cb := su * larga * 0.40 * float(ww[j + 1])
		var va := lerpf(0.98, 0.085, tt[j]) if calda else lerpf(0.0, 0.99, tt[j])
		var vb := lerpf(0.98, 0.085, tt[j + 1]) if calda else lerpf(0.0, 0.99, tt[j + 1])
		c.quadro(b - lb, b + cb, a + ca, a - la, K.PIUME, PackedVector2Array([Vector2(u0, vb), Vector2(um, vb), Vector2(um, va), Vector2(u0, va)]))
		c.quadro(b + cb, b + lb, a + la, a + ca, K.PIUME, PackedVector2Array([Vector2(um, vb), Vector2(u1, vb), Vector2(u1, va), Vector2(um, va)]))
		c.quadro(b + lb, b - lb, a - la, a + la, K.PIUME, PackedVector2Array([Vector2(u1, vb), Vector2(u0, vb), Vector2(u0, va), Vector2(u1, va)]))


## Un collare di penne corte (la metà destra di PIUME) attorno a un tubo da `a` a `b`; `fitto` quante volte più piccole del vero.
func _piumaggio(c: Cantiere, a: Vector3, b: Vector3, ra: float, rb: float, lati := 12, fitto := 2.0) -> void:
	var lung := a.distance_to(b)
	var z := (b - a) / lung
	var x := (Vector3.BACK if absf(z.y) > 0.7 else Vector3.UP).cross(z).normalized()
	var y := z.cross(x)
	var v := lung * 0.25 * fitto
	for k in lati:
		var p := x * cos(TAU * k / lati) + y * sin(TAU * k / lati)
		var q := x * cos(TAU * (k + 1) / lati) + y * sin(TAU * (k + 1) / lati)
		var u := 0.5 + 0.25 * (k % 2)
		c.quadro(b + p * rb, b + q * rb, a + q * ra, a + p * ra, K.PIUME, PackedVector2Array([Vector2(u, 0), Vector2(u + 0.25, 0), Vector2(u + 0.25, v), Vector2(u, v)]))


## Una forma scolpita come in `Cantiere.scolpito`, ma la materia si pesca solo in un pezzo della sua texture (`zona`): il liscio dell'osso, tinto, è bronzo; la metà destra di PIUME è una testa pennuta.
## `larga`: quanti metri fa la texture intera.
func _forma(c: Cantiere, m: Mesh, dove: Transform3D, strato: int, zona: Rect2, larga: float, buio := 0.05) -> void:
	var arr := m.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var luce: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var lisce: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var t := c._t * dove
	var tn := t.basis.inverse().transposed()
	var vv := t * v
	var gira := c.casa.basis.inverse()
	for k in range(0, ix.size(), 3):
		var piu := (gira * (vv[ix[k + 2]] - vv[ix[k]]).cross(vv[ix[k + 1]] - vv[ix[k]])).abs()
		var uv := []
		for j in 3:
			var p := gira * vv[ix[k + j]]
			uv.append((Vector2(p.x, p.z) if piu.y > piu.x and piu.y > piu.z else (Vector2(p.z, -p.y) if piu.x > piu.z else Vector2(p.x, -p.y))) / larga)
		var da: Vector2 = (uv[0] as Vector2).min(uv[1]).min(uv[2])
		var a: Vector2 = (uv[0] as Vector2).max(uv[1]).max(uv[2])
		var giu := (da / zona.size).floor() * zona.size
		giu += (a - giu - zona.size).max(Vector2.ZERO)                      # chi passa il bordo rientra: un triangolo è piccolo, il salto non si vede
		var q := c._v.size()
		for j in 3:
			c._v.append(vv[ix[k + j]])
			c._n.append((tn * lisce[ix[k + j]]).normalized())
			c._u.append(zona.position + (uv[j] as Vector2) - giu)
			c._u2.append(Vector2(strato, 1.0 if c.grande else 0.0))
			var l := lerpf(buio, 1.0, luce[ix[k + j]].r)
			c._c.append(Color(c.tinta.r * l, c.tinta.g * l, c.tinta.b * l, c.tinta.a))
		c._i.append_array([q, q + 1, q + 2])


## Un mucchio di brace, più fitto della texture vera: un tronco di cono da `y0` a `y1`.
func _brace(c: Cantiere, p: Vector3, r0: float, r1: float, y0: float, y1: float, lati := 9, fitto := 2.4) -> void:
	for k in lati:
		var a := TAU * (k - 0.5) / lati
		var b := TAU * (k + 0.5) / lati
		var da := Vector3(sin(a), 0, cos(a))
		var fa := Vector3(sin(b), 0, cos(b))
		var u0 := r0 * TAU * k / lati * 0.25 * fitto
		var u1 := r0 * TAU * (k + 1) / lati * 0.25 * fitto
		var v := Vector2(r0 - r1, y1 - y0).length() * 0.25 * fitto
		c.quadro(p + da * r1 + Vector3(0, y1, 0), p + fa * r1 + Vector3(0, y1, 0), p + fa * r0 + Vector3(0, y0, 0), p + da * r0 + Vector3(0, y0, 0), K.BRACE, PackedVector2Array([Vector2(u0, 0), Vector2(u1, 0), Vector2(u1, v), Vector2(u0, v)]))
		var o := Vector2(0.5, 0.5)
		c.quadro(p + Vector3(0, y1, 0), p + fa * r1 + Vector3(0, y1, 0), p + da * r1 + Vector3(0, y1, 0), p + Vector3(0, y1, 0), K.BRACE, PackedVector2Array([o, o + Vector2(fa.x, fa.z) * r1 * 0.25 * fitto, o + Vector2(da.x, da.z) * r1 * 0.25 * fitto, o]))


## Una fascia col fregio delle lingue di fiamma (la metà di sotto di LINGUE), da x0 a x1, alta quanto si vuole: il disegno si ripete ogni due altezze.
func _fregio(c: Cantiere, x0: float, x1: float, y0: float, y1: float, z: float) -> void:
	var n := maxi(1, roundi((x1 - x0) / ((y1 - y0) * 2.0)))
	for k in n:
		c.quadretto(lerpf(x0, x1, float(k) / n), y0, lerpf(x0, x1, float(k + 1) / n), y1, z, K.LINGUE, Rect2(0, 0.504, 1, 0.492))


## La direzione di una penna nel piano dell'ala: gradi da terra, `s` da che parte.
static func _verso(gradi: float, s: float, avanti := 0.0) -> Vector3:
	return Vector3(s * cos(deg_to_rad(gradi)), sin(deg_to_rad(gradi)), avanti).normalized()


# ------------------------------------------------------------------ altri attrezzi: muri, tetti, forni
## Le facce di un pezzo quadrato, una alla volta: `fai` riceve il fianco (0 davanti) e la distanza dal mezzo.
func _attorno(c: Cantiere, o: Vector3, w: float, d: float, fai: Callable) -> void:
	for k in 4:
		c.qui(o, k * PI * 0.5)
		fai.call(k, d if k % 2 == 0 else w)
	c.qui()


## I ritti tondi di lacca agli spigoli, con la base bruciata.
func _ritti(c: Cantiere, w: float, d: float, y0: float, y1: float, r := 0.20, ox := 0.0, oz := 0.0) -> void:
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_ritto(c, Vector3(ox + sx * w, y0, oz + sz * d), y1, r)


func _ritto(c: Cantiere, p: Vector3, y1: float, r := 0.20, lati := 8) -> void:
	var nero := minf(0.55, (y1 - p.y) * 0.22)
	c.palo(p, p + Vector3(0, nero, 0), r * 1.12, r * 1.06, K.CARBONE, lati)
	c.palo(p + Vector3(0, nero, 0), Vector3(p.x, y1, p.z), r, r * 0.94, K.LACCA, lati)


## Una superficie che arde: un punto caldo della bocca di FORNACE, steso su quattro vertici.
func _ardente(c: Cantiere, a: Vector3, b: Vector3, d: Vector3, e: Vector3) -> void:
	c.quadro(a, b, d, e, K.FORNACE, PackedVector2Array([Vector2(0.24, 0.52), Vector2(0.32, 0.52), Vector2(0.32, 0.70), Vector2(0.24, 0.70)]))


## La bocca di un forno in un muro che sta a `z`: la grata accesa dentro una cassa di ferro, il davanzale, la cappa. `sporge` quanto esce dal muro.
func _bocca(c: Cantiere, x: float, y: float, w: float, h: float, z: float, sporge := 0.34) -> void:
	c.scatola(Vector3(x, y + h * 0.5, z + sporge * 0.5), Vector3(w + 0.44, h + 0.36, sporge), K.MATTONE, "sd")
	c.quadretto(x - w * 0.5, y, x + w * 0.5, y + h, z + sporge + 0.02, K.FORNACE)
	c.scatola(Vector3(x, y - 0.12, z + sporge + 0.02), Vector3(w + 0.62, 0.16, 0.40), K.PIETRA, "")
	c.scatola(Vector3(x, y + h + 0.24, z + sporge * 0.5 + 0.10), Vector3(w + 0.70, 0.16, sporge + 0.32), K.PIETRA, "")


## Il soffitto d'assi dei tetti aperti: verso l'alto le falde il rovescio non ce l'hanno, e da sotto si vedeva il cielo. Tocca le assi della gronda a mezzo metro dal filo dei ritti.
func _soffitto(c: Cantiere, w: float, d: float, y: float) -> void:
	c.quadro(Vector3(-w, y, d), Vector3(w, y, d), Vector3(w, y, -d), Vector3(-w, y, -d), K.ASSI)
	c.ombra(0.62, 0.62, 0.62, 0.62)


## Un tetto a due acque che corre lungo x da `x0` a `x1`, con la gronda a `d` dal mezzo e la curva degli altri tetti. `coperto`: ci sono le tegole; sennò si vedono travicelli e correnti (la casa del tegolaio).
func _due_acque(c: Cantiere, x0: float, x1: float, d: float, y: float, h: float, coperto := true, passi := 5) -> void:
	c.grande = true
	for s in 2:
		var t := c._t
		c._t = t * Transform3D(Basis(Vector3.UP, PI * s), Vector3.ZERO)
		var a := x0 if s == 0 else -x1
		var b := x1 if s == 0 else -x0
		var lungo := 0.0
		for j in passi:
			var p := Vector3(0, y + h * pow(float(j) / passi, 1.32), d * (1.0 - float(j) / passi))
			var q := Vector3(0, y + h * pow(float(j + 1) / passi, 1.32), d * (1.0 - float(j + 1) / passi))
			var l := p.distance_to(q)
			if coperto:
				c.quadro(Vector3(a, q.y, q.z), Vector3(b, q.y, q.z), Vector3(b, p.y, p.z), Vector3(a, p.y, p.z), K.ROSSE, PackedVector2Array([Vector2(a, -lungo - l) * 0.25, Vector2(b, -lungo - l) * 0.25, Vector2(b, -lungo) * 0.25, Vector2(a, -lungo) * 0.25]))
				if j < 2:
					c.quadro(Vector3(b, q.y - 0.24, q.z), Vector3(a, q.y - 0.24, q.z), Vector3(a, p.y - 0.24, p.z), Vector3(b, p.y - 0.24, p.z), K.CARBONE)
					c.ombra(0.5, 0.5, 0.8, 0.8)
			else:
				for i in int((b - a) / 0.62) + 1:
					var x := minf(a + 0.08 + i * 0.62, b - 0.08)
					c.trave(Vector3(x, p.y - 0.10, p.z), Vector3(x, q.y - 0.10, q.z), 0.12, 0.16)
				c.trave(Vector3(a, lerpf(p.y, q.y, 0.5), lerpf(p.z, q.z, 0.5)), Vector3(b, lerpf(p.y, q.y, 0.5), lerpf(p.z, q.z, 0.5)), 0.12, 0.06)
			lungo += l
		if coperto:
			c.quadro(Vector3(a, y + 0.03, d + 0.02), Vector3(b, y + 0.03, d + 0.02), Vector3(b, y - 0.24, d - 0.01), Vector3(a, y - 0.24, d - 0.01), K.LINGUE, PackedVector2Array([Vector2(a * 0.62, 0.045), Vector2(b * 0.62, 0.045), Vector2(b * 0.62, 0.205), Vector2(a * 0.62, 0.205)]))
		c._t = t
	c.grande = false


## Il timpano di un tetto a due acque, nel piano x = `x`; `verso` da che parte guarda.
func _timpano(c: Cantiere, x: float, verso: float, d: float, y: float, h: float, strato: int, passi := 5) -> void:
	var t := c._t
	c._t = t * Transform3D(Basis(Vector3.UP, verso * PI * 0.5), Vector3.ZERO)
	var z := x * verso
	for j in passi:
		var za := d * (1.0 - float(j + 1) / passi)
		var zb := d * (1.0 - float(j) / passi)
		var ya := y + h * pow(float(j + 1) / passi, 1.32) - 0.06
		var yb := y + h * pow(float(j) / passi, 1.32) - 0.06
		c.quadro(Vector3(-za, ya, z), Vector3(za, ya, z), Vector3(zb, yb, z), Vector3(-zb, yb, z), strato)
		c.ombra(0.62, 0.62, 0.9, 0.9)
		c.grande = true
		for s in [-1.0, 1.0]:                                            # la tavola che segue la falda, e il colmo sopra l'orlo
			c.trave(Vector3(s * zb, yb - 0.10, z + 0.36), Vector3(s * za, ya - 0.10, z + 0.36), 0.12, 0.36, K.LACCA)
			c.trave(Vector3(s * zb, yb + 0.20, z + 0.30), Vector3(s * za, ya + 0.20, z + 0.30), 0.30, 0.26, K.LINGUE, Vector2(0.03, 0.22), 2.0)
		c.grande = false
	c._t = t


## Una balla di carbone legata con la paglia, coricata lungo x.
func _balla(c: Cantiere, p: Vector3, l := 0.95, r := 0.27) -> void:
	c.palo(p - Vector3(l * 0.5, 0, 0), p + Vector3(l * 0.5, 0, 0), r, r, K.PAGLIA, 8)
	for s in [-1.0, 1.0]:
		var o := p + Vector3(s * l * 0.5, 0, 0)
		for k in 8:                                                      # il fondo: si vede il carbone
			var a := TAU * k / 8.0
			var b := TAU * (k + 1) / 8.0
			var pa := o + Vector3(0, cos(a), sin(a)) * r
			var pb := o + Vector3(0, cos(b), sin(b)) * r
			if s > 0.0:
				c.quadro(o, pb, pa, o, K.CARBONE)
			else:
				c.quadro(o, pa, pb, o, K.CARBONE)
		c.palo(o - Vector3(s * 0.24, 0, 0), o - Vector3(s * 0.17, 0, 0), r * 1.07, r * 1.07, K.CORDA, 8)


## Un vaso: profilo [altezza, raggio] in metri, il collo aperto e scuro.
func _vaso(c: Cantiere, p: Vector3, m := 1.0, strato := K.MATTONE, colore := Color.WHITE) -> void:
	var prof := [[0.0, 0.16], [0.18, 0.27], [0.42, 0.29], [0.60, 0.17], [0.68, 0.13], [0.74, 0.18]]
	var era := c.tinta
	c.tinta = colore
	for j in 5:
		c.prisma(p, prof[j][1] * m, prof[j + 1][1] * m, prof[j][0] * m, prof[j + 1][0] * m, strato, 9, 0.0)
	c.tinta = Color(0.25, 0.20, 0.18)
	c.prisma(p, 0.17 * m, 0.02, 0.735 * m, 0.70 * m, strato, 9)
	c.quadro(p + Vector3(-0.12, 0.72, -0.12) * m, p + Vector3(0.12, 0.72, -0.12) * m, p + Vector3(0.12, 0.72, 0.12) * m, p + Vector3(-0.12, 0.72, 0.12) * m, strato)
	c.tinta = era


## Un telo steso, con l'orlo libero che si muove: `r` è il pezzo di texture.
func _telo(c: Cantiere, x0: float, x1: float, y1: float, y0: float, z: float, strato: int, r: Rect2, nx := 4, ny := 5) -> void:
	for i in nx:
		var a := lerpf(x0, x1, float(i) / nx)
		var b := lerpf(x0, x1, float(i + 1) / nx)
		var h := (y1 - y0) * (1.0 - c.caso.randf_range(0.0, 0.10))
		for j in ny:
			var t0 := float(j) / ny
			var t1 := float(j + 1) / ny
			var p := [Vector3(a, y1 - h * t0, z), Vector3(b, y1 - h * t0, z), Vector3(b, y1 - h * t1, z), Vector3(a, y1 - h * t1, z)]
			var uv := [r.position + Vector2(r.size.x * i / nx, r.size.y * t0), r.position + Vector2(r.size.x * (i + 1) / nx, r.size.y * t0), r.position + Vector2(r.size.x * (i + 1) / nx, r.size.y * t1), r.position + Vector2(r.size.x * i / nx, r.size.y * t1)]
			var d0 := h * t0 * 0.45
			var d1 := h * t1 * 0.45
			c.quadro(p[0], p[1], p[2], p[3], strato, PackedVector2Array(uv))
			c.appeso(d0, d0, d1, d1)
			var g := Vector3(0, 0, 0.015)
			c.quadro(p[1] - g, p[0] - g, p[3] - g, p[2] - g, strato, PackedVector2Array([uv[1], uv[0], uv[3], uv[2]]))
			c.appeso(d0, d0, d1, d1)


## La testina della Fenice (tetti, torri, campana): bronzo, coi fuochi negli occhi se `accesa`.
func _testina(c: Cantiere, dove: Transform3D, accesa := false) -> void:
	c.tinta = Color(0.80, 0.36, 0.08)
	_forma(c, _ferro.testina, dove, K.OSSO, Rect2(0.60, 0.06, 0.36, 0.30), 5.0, 0.03)
	c.tinta = Color.WHITE
	if accesa:
		c.fiamma(dove * Vector3(0, -0.27, 0.22), 0.34 * dove.basis.get_scale().x, 0.0)


## Quello che si muove attorno a un fuoco grande: le faville (`taglia`), la colonna di fumo, e la voce (chi passa vicino lo sente scoppiettare: ambiente_sonoro.gd). `dove` nelle coordinate del villaggio.
func _sprizza(dove: Vector3, taglia: float, fumo := 0.0, voce := false) -> void:
	if taglia > 0.0:
		var f := Fuoco._faville(taglia, Fuoco.TINTE.fuoco.faville)
		f.position += dove
		radice.add_child(f)
	if fumo > 0.0:
		var s := Fuoco._fumo(fumo)
		s.position += dove
		radice.add_child(s)
	if voce:
		var v := Node3D.new()
		v.position = dove
		v.add_to_group("fuochi")
		radice.add_child(v)


## Un uovo intero attorno a `o`, coi raggi di quello scolpito: è il fuoco che ci si vede dentro.
func _tuorlo(c: Cantiere, o: Vector3, m: float) -> void:
	var punto := func(a: float, t: float) -> Vector3:
		var y := -cos(t)
		return o + Vector3(sin(a) * sin(t) * 0.400, y * (0.570 if y > 0.0 else 0.430), cos(a) * sin(t) * 0.400) * m
	for j in 8:
		for k in 12:
			var a0 := TAU * k / 12.0
			var a1 := TAU * (k + 1) / 12.0
			var caldo := lerpf(1.0, 0.42, j / 7.0) * c.caso.randf_range(0.70, 1.12)      # in fondo giallo, salendo arancio e rosso
			c.tinta = Color(1.0, clampf(caldo, 0.14, 1.0), clampf(caldo * caldo * 0.8, 0.02, 1.0), c.caso.randf_range(0.75, 1.0))
			_ardente(c, punto.call(a0, PI * (j + 1) / 8.0), punto.call(a1, PI * (j + 1) / 8.0), punto.call(a1, PI * j / 8.0), punto.call(a0, PI * j / 8.0))
	c.tinta = Color.WHITE


# ------------------------------------------------------------------ le case
func _edificio(c: Cantiere, b: Dictionary, w: float, d: float) -> void:
	match String(b.kind):
		"pagoda":
			_rogo(c)
		"hall":
			_sala(c)
		"forge":
			_fucina(c)
		_:
			[_carbonaio, _tegolaio, _tintora, _vasaio][_case % 4].call(c, w * 0.5, d * 0.5)
			_case += 1


## La Torre del Rogo: lo zoccolo è un forno solo, coi fuochi su tre fianchi; due piani di carbone e lacca; in cima, sotto l'ultimo tetto, il braciere che non si è mai spento.
func _rogo(c: Cantiere) -> void:
	c.scarpa(4.2, 4.2, 0.0, 3.6, 0.66, K.MATTONE)
	c.scatola(Vector3(0, 3.70, 0), Vector3(9.0, 0.26, 9.0), K.PIETRA, "")
	for k in [1, 2, 3]:
		c.qui(Vector3.ZERO, k * PI * 0.5)
		for x in [-2.1, 2.1]:
			_bocca(c, x, 0.45, 1.9, 2.0, 4.28, 0.62)
	c.qui()
	# l'androne
	c.scatola(Vector3(0, 1.85, 4.5), Vector3(4.6, 3.7, 1.0), K.MATTONE, "sd")
	c.uscio(0.0, 0.14, 2.5, 2.7, 5.0, 4, 0.34)
	for s in [-1.0, 1.0]:
		c.torcia(s * 1.95, 2.2, 5.0, 0.0)
		_ritto(c, Vector3(s * 2.42, 0.0, 4.95), 3.75, 0.20)
	c.qui(Vector3(0, 0, 4.7)).tettuccio(2.9, 1.15, 3.90, 0.80, 0.62)
	c.qui()
	c.lumi.append([c._t * Vector3(0, 2.7, 7.2), 3.2, 11.0, CALDA])
	# primo piano
	c.corpo(3.85, 3.85, 3.83, 6.0, K.CARBONE, 0.85, 1.0)
	_attorno(c, Vector3.ZERO, 3.85, 3.85, func(k: int, z: float) -> void:
		for x: float in [-3.85, -1.30, 1.30]:
			_ritto(c, Vector3(x, 3.83, z), 6.65, 0.19)
		for x: float in ([-2.58, 0.0, 2.58] if k > 0 else [-2.58, 2.58]):
			c.finestra(x, 4.35, 1.35, 1.2, z, (k + int(x)) % 2 == 0)
		c.trave(Vector3(-4.05, 3.98, z + 0.14), Vector3(4.05, 3.98, z + 0.14), 0.26, 0.22, K.LACCA)
		_fregio(c, -3.85, 3.85, 5.95, 6.55, z + 0.06))
	c.fascia(3.87, 3.87, 6.0, 5.6, 5.6, 3.3, 3.3, 6.65, 1.45, K.CARBONE)
	for s in [-1.0, 1.0]:
		c.stendardo(s * 3.4, 6.35, 1.2, 4.0, 5.12, 0 if s < 0.0 else 1)
	c.gonna(5.6, 5.6, 3.3, 3.3, 6.65, 1.45, 0.55)
	# secondo piano
	c.corpo(3.15, 3.15, 7.6, 9.3, K.CARBONE, 0.85, 1.0)
	_attorno(c, Vector3.ZERO, 3.15, 3.15, func(k: int, z: float) -> void:
		for x: float in [-3.15, 0.0]:
			_ritto(c, Vector3(x, 7.7, z), 9.95, 0.17)
		for x: float in [-1.58, 1.58]:
			c.finestra(x, 8.25, 1.35, 1.0, z, k != 2)
		_fregio(c, -3.15, 3.15, 9.32, 9.86, z + 0.06))
	c.fascia(3.17, 3.17, 9.3, 4.75, 4.75, 2.6, 2.6, 9.95, 1.3, K.CARBONE)
	c.gonna(4.75, 4.75, 2.6, 2.6, 9.95, 1.3, 0.5)
	# la loggia del rogo: quattro ritti, il braciere di mattoni e di bronzo, tre metri di fuoco
	c.scatola(Vector3(0, 11.20, 0), Vector3(6.3, 0.22, 6.3), K.CARBONE, "")
	_ritti(c, 2.7, 2.7, 11.3, 16.0, 0.22)
	_attorno(c, Vector3.ZERO, 2.95, 2.95, func(_k: int, z: float) -> void:
		for y: float in [11.75, 12.15]:
			c.trave(Vector3(-3.1, y, z), Vector3(3.1, y, z), 0.11, 0.12, K.LACCA)
		for i in 7:
			c.trave(Vector3(-2.95 + i * 0.985, 11.3, z), Vector3(-2.95 + i * 0.985, 12.15, z), 0.11, 0.11, K.LACCA)
		c.trave(Vector3(-2.7, 15.75, z - 0.25), Vector3(2.7, 15.75, z - 0.25), 0.26, 0.34, K.LACCA))
	c.prisma(Vector3.ZERO, 1.05, 1.25, 11.3, 12.05, K.MATTONE, 10)
	c.prisma(Vector3.ZERO, 1.25, 2.05, 12.05, 12.70, K.FERRO, 10, 0.0, -1, true)
	_brace(c, Vector3.ZERO, 1.95, 1.0, 12.55, 13.10, 10)
	for q: Array in [[0.0, 0.0, 3.5], [-0.85, 0.35, 2.8], [0.85, 0.25, 3.0], [0.1, -0.85, 2.7], [-0.15, 0.95, 2.4]]:
		c.fiamma(Vector3(q[0], 12.75, q[1]), q[2], 0.0)
	c.lumi.append([c._t * Vector3(0, 13.8, 4.4), 4.2, 20.0, CALDA])
	_sprizza(c._t * Vector3(0, 13.4, 0), 1.6, 1.3)
	c.tetto(4.5, 4.5, 16.0, 2.7, 0.7, 0.62, K.ROSSE, 0.8)
	_soffitto(c, 3.6, 3.6, 16.12)
	# le penne di bronzo che salgono dagli angoli, e sul colmo la Fenice, piccola, che guarda la strada
	for k in 4:
		c.qui(Vector3.ZERO, PI * 0.25 + k * PI * 0.5)
		for j in 3:
			_penna(c, Vector3((j - 1) * 0.42, 16.25, 5.55), Vector3((j - 1) * 0.30, 1.0, 0.42 - 0.12 * absf(j - 1)), Vector3(0, 0.3, 1), 2.7 - 0.6 * absf(j - 1), 0.66, 1 if j == 1 else 0, -0.75)
			_penna(c, Vector3((j - 1) * 0.36, 6.95, 7.10), Vector3((j - 1) * 0.30, 1.0, 0.42 - 0.12 * absf(j - 1)), Vector3(0, 0.3, 1), 1.8 - 0.4 * absf(j - 1), 0.52, 1 if j == 1 else 0, -0.45)
	c.qui(Vector3(0, 18.9, 0))
	_uccello(c, 1.0)
	c.qui()


## Una Fenice da tetto: il corpo, le ali alzate, tre penne di coda. Alta due metri e mezzo quando `m` è uno.
func _uccello(c: Cantiere, m := 1.0) -> void:
	_piumaggio(c, Vector3(0, 0.15, -0.10) * m, Vector3(0, 1.35, 0.25) * m, 0.42 * m, 0.24 * m, 8, 3.0)
	_testina(c, Transform3D(Basis(Vector3.RIGHT, 0.2) * Basis.from_scale(Vector3.ONE * 1.15 * m), Vector3(0, 1.65, 0.36) * m))
	for s in [-1.0, 1.0]:
		c.curva([Vector3(s * 0.25, 1.05, 0.05) * m, Vector3(s * 0.85, 1.25, 0.0) * m, Vector3(s * 1.45, 1.95, 0.0) * m], [0.13 * m, 0.11 * m, 0.05 * m], K.FERRO, 5, 2)
		for k in 7:
			var u := k / 6.0
			_penna(c, Vector3(s * lerpf(1.45, 0.35, u), lerpf(1.95, 1.05, u), -0.04 - 0.02 * (k % 2)) * m, _verso(lerpf(62.0, -78.0, u), s), Vector3.BACK, lerpf(1.55, 0.95, u) * m, 0.42 * m, k % 2, 0.1, 0.0, false, true)
	for k in 3:
		_penna(c, Vector3((k - 1) * 0.12, 0.35, -0.35) * m, Vector3((k - 1) * 0.35, 0.10, -1.0), Vector3.UP, 1.7 * m, 0.40 * m, k % 2, 0.7 * m, 0.0, false, true)


## La sala grande: portico di lacca, due gronde, le finestre alte accese, gli stendardi d'oro.
func _sala(c: Cantiere) -> void:
	c.scatola(Vector3(0, 0.22, 0), Vector3(9.0, 0.44, 6.0), K.MATTONE, "s", Vector2.ZERO, K.LASTRE)
	c.scatola(Vector3(0, 0.12, 2.85), Vector3(3.0, 0.24, 0.5), K.PIETRA)
	c.qui(Vector3(0, 0, -0.5))
	c.corpo(4.05, 2.25, 0.44, 3.2, K.CARBONE, 0.85, 0.9)
	_ritti(c, 4.05, 2.25, 0.44, 5.2, 0.20)
	for x in [-1.35, 1.35]:
		_ritto(c, Vector3(x, 0.44, 2.25), 5.2, 0.18)
		_ritto(c, Vector3(x, 0.44, -2.25), 5.2, 0.18)
	c.trave(Vector3(-4.1, 0.62, 2.36), Vector3(4.1, 0.62, 2.36), 0.22, 0.30, K.LACCA)
	c.uscio(0.0, 0.46, 2.0, 2.1, 2.27, 4, 0.26)
	for s in [-1.0, 1.0]:
		c.finestra(s * 2.70, 1.10, 1.9, 1.45, 2.25)
		c.qui(Vector3(0, 0, -0.5), s * PI * 0.5)
		c.finestra(0.0, 1.30, 1.9, 1.25, 4.05, s > 0.0)
		c.qui(Vector3(0, 0, -0.5))
	# fra le due gronde: la fascia alta, tutta finestre, e il fregio sopra
	c.corpo(4.0, 2.2, 3.9, 5.15, K.CARBONE, 0.9, 1.0)
	_attorno(c, Vector3(0, 0, -0.5), 4.0, 2.2, func(k: int, z: float) -> void:
		for x: float in ([-2.68, 0.0, 2.68] if k % 2 == 0 else [0.0]):
			c.finestra(x, 4.15, 2.0, 0.62, z, k != 2)
		var l := 4.0 if k % 2 == 0 else 2.2
		_fregio(c, -l, l, 4.88, 5.34, z + 0.05))
	c.qui(Vector3(0, 0, -0.5))
	c.fascia(4.02, 2.22, 5.1, 5.15, 3.5, 3.0, 0.0, 5.30, 3.0, K.CARBONE, 0.42)
	c.tetto_timpani(5.15, 3.5, 5.30, 3.0, 3.0, 0.42, 0.5, 1.0, K.CARBONE)
	c.qui()
	c.qui(Vector3(0, 0, 0.0))
	c.gonna(5.6, 4.1, 3.9, 1.72, 3.30, 0.95, 0.45)
	c.qui()
	for x in [-4.2, -1.55, 1.55, 4.2]:
		c.prisma(Vector3(x, 0, 2.62), 0.34, 0.27, 0.42, 0.66, K.PIETRA, 8)
		_ritto(c, Vector3(x, 0.62, 2.62), 3.28, 0.18)
		c.quadretto(x - 0.23, 2.52, x + 0.23, 2.98, 2.83, K.FENICE)
	c.trave(Vector3(-4.9, 3.14, 2.62), Vector3(4.9, 3.14, 2.62), 0.28, 0.32, K.LACCA)
	for s in [-1.0, 1.0]:
		c.stendardo(s * 2.88, 3.02, 1.25, 1.75, 2.76, 0)
		c.lanterna_carta(Vector3(s * 0.95, 3.02, 3.05), LANTERNA, 1.2)
	c.lumi.append([c._t * Vector3(0, 2.2, 4.1), 2.7, 8.5, CALDA])


## La fucina: la bocca più grande del borgo, larga quanto un carro, e due camini che buttano fuoco.
func _fucina(c: Cantiere) -> void:
	c.scatola(Vector3(0, 0.08, 0), Vector3(8.0, 0.16, 6.0), K.PIETRA, "s", Vector2.ZERO, K.LASTRE)
	c.scatola(Vector3(0, 2.25, -2.72), Vector3(7.9, 4.5, 0.5), K.MATTONE)
	for s in [-1.0, 1.0]:
		c.scatola(Vector3(s * 3.72, 0.72, -0.9), Vector3(0.44, 1.35, 3.4), K.MATTONE, "")
		c.scatola(Vector3(s * 3.72, 1.46, -0.9), Vector3(0.58, 0.14, 3.5), K.PIETRA, "")
	# il forno: un arco solo, quasi quattro metri, con dentro un letto di brace
	c.scatola(Vector3(-0.3, 3.85, -1.45), Vector3(5.9, 0.9, 2.2), K.MATTONE, "")
	c.qui(Vector3(-0.3, 0, -0.45))
	c.arco(1.85, 1.10, 1.35, 3.5, 0.15, -1.1, K.MATTONE, K.MATTONE)
	c.anello(1.85, 1.10, 1.35, 0.38, 0.28, 0.12, K.PIETRA)
	for s in [-1.0, 1.0]:
		c.scatola(Vector3(s * 2.40, 1.75, -0.45), Vector3(1.10, 3.5, 1.20), K.MATTONE)
		c.palo(Vector3(s * 2.10, 3.0, 0.24), Vector3(s * 2.10, 3.35, 0.24), 0.16, 0.16, K.FERRO, 8)
	c.scatola(Vector3(0, 0.40, -0.25), Vector3(3.68, 0.72, 0.98), K.PIETRA, "s", Vector2.ZERO, K.BRACE)
	c.quadretto(-1.85, 0.70, 1.85, 2.62, -1.0, K.FORNACE, Rect2(0.15, 0.24, 0.70, 0.62))
	_brace(c, Vector3(-0.75, 0, -0.28), 0.66, 0.20, 0.77, 1.16, 8)
	_brace(c, Vector3(0.70, 0, -0.32), 0.74, 0.22, 0.77, 1.22, 8)
	for q: Array in [[-1.35, 1.4], [-0.80, 2.1], [-0.20, 1.7], [0.40, 2.2], [0.95, 1.9], [1.42, 1.3]]:
		c.fiamma(Vector3(q[0], 0.84, -0.30), q[1], 0.0)
	c.lumi.append([c._t * Vector3(0.4, 1.7, 2.7), 4.4, 13.0, Color(1.0, 0.54, 0.26)])
	_sprizza(c._t * Vector3(0, 0.6, -0.1), 0.9, 0.0, true)
	c.scatola(Vector3(0, 3.62, 0.24), Vector3(1.42, 1.42, 0.16), K.FERRO, "d")
	c.quadretto(-0.64, 2.98, 0.64, 4.26, 0.335, K.FENICE)
	c.qui()
	for q: Array in [[-2.2, 9.4, 2.1], [1.6, 8.0, 1.7]]:
		var o := Vector3(q[0], 0, -1.75)
		c.prisma(o, 1.12, 0.70, 4.2, q[1], K.MATTONE, 4)
		c.prisma(o, 0.90, 0.95, float(q[1]) - 0.10, float(q[1]) + 0.26, K.PIETRA, 4, 0.0, K.BRACE, true)
		c.fiamma(o + Vector3(0, float(q[1]) + 0.12, 0), q[2], 0.0)
	_sprizza(c._t * Vector3(-2.2, 9.4, -1.75), 0.0, 0.8)
	# il tetto, su quattro ritti di lacca
	for x in [-3.72, 3.72]:
		_ritto(c, Vector3(x, 0.1, 2.65), 4.25, 0.22)
		_ritto(c, Vector3(x, 1.5, -2.2), 4.25, 0.18)
	c.trave(Vector3(-4.5, 4.12, 2.65), Vector3(4.5, 4.12, 2.65), 0.30, 0.38, K.LACCA)
	for s in [-1.0, 1.0]:
		c.trave(Vector3(s * 3.72, 3.1, 2.65), Vector3(s * 2.75, 3.98, 2.65), 0.16, 0.20, K.LACCA)
	c.tetto(5.0, 3.75, 4.25, 2.5, 2.7, 0.45, K.ROSSE, 0.8)
	_soffitto(c, 4.48, 2.90, 4.36)
	# l'incudine col ferro rosso, la botte dell'acqua, le penne battute e quelle da finire
	c.palo(Vector3(1.6, 0.1, 1.45), Vector3(1.6, 0.72, 1.45), 0.40, 0.36, K.TRAVE, 8)
	c.quadro(Vector3(1.3, 0.73, 1.15), Vector3(1.9, 0.73, 1.15), Vector3(1.9, 0.73, 1.75), Vector3(1.3, 0.73, 1.75), K.CEPPI, PackedVector2Array([Vector2(0.02, 0.02), Vector2(0.15, 0.02), Vector2(0.15, 0.15), Vector2(0.02, 0.15)]))
	c.scatola(Vector3(1.6, 0.82, 1.45), Vector3(0.34, 0.18, 0.26), K.FERRO, "")
	c.scatola(Vector3(1.64, 1.0, 1.45), Vector3(0.78, 0.18, 0.24), K.FERRO, "")
	c.palo(Vector3(1.28, 1.0, 1.45), Vector3(0.92, 1.05, 1.45), 0.10, 0.01, K.FERRO, 6)
	_ardente(c, Vector3(1.50, 1.10, 1.38), Vector3(2.12, 1.10, 1.50), Vector3(2.12, 1.10, 1.62), Vector3(1.50, 1.10, 1.50))
	c.botte(Vector3(3.1, 0.16, 2.0), 0.42, 0.95)
	for k in 6:                                                          # le penne battute, in piedi contro il muretto
		_penna(c, Vector3(-3.30, 0.18, 0.62 - k * 0.42), Vector3(-0.13, 1.0, 0.0), Vector3(1, 0, 0), 1.75, 0.42, k % 2)
	c.cassa(Vector3(-2.85, 0.16, 1.95), Vector3(0.9, 0.7, 0.7), 0.2)
	_balla(c, Vector3(2.85, 0.44, -1.65)); _balla(c, Vector3(2.85, 0.44, -1.08)); _balla(c, Vector3(2.85, 0.92, -1.36))
	for s in [-1.0, 1.0]:                                                # e due appese a finire, ai lati della bocca
		c.catena(Vector3(s * 3.05, 4.34, 1.3), Vector3(s * 3.05, 3.05, 1.3), 0.2)
		_penna(c, Vector3(s * 3.05, 3.10, 1.3), Vector3.DOWN, Vector3.BACK, 1.25, 0.44, 0 if s < 0.0 else 1)


## Il carbonaio: la fornace a cupola dove il legno diventa carbone, dalla parte della piazza, e attaccata la casa bassa.
func _carbonaio(c: Cantiere, w: float, d: float) -> void:
	var casa := Vector3(1.85, 0, -0.1)
	c.qui(casa)
	c.scarpa(2.85, 2.7, 0.0, 0.95, 0.22, K.MATTONE, true, 2)
	c.fascia(2.75, 2.6, 0.95, 3.65, 3.6, 1.4, 0.0, 3.05, 3.4, K.CARBONE, 1.0, 0.6)
	_ritti(c, 2.75, 2.6, 0.9, 3.3, 0.19)
	c.tinta = Color(0.70, 0.62, 0.56)
	c.corpo(2.77, 2.62, 2.50, 3.05, K.CALCE, 0.9, 0.7)
	c.tinta = Color.WHITE
	c.trave(Vector3(-2.85, 2.48, 2.68), Vector3(2.85, 2.48, 2.68), 0.20, 0.22, K.LACCA)
	c.uscio(-0.95, 0.08, 1.45, 2.1, 2.82, 3, 0.26)
	c.finestra(1.35, 1.25, 1.7, 1.05, 2.60)
	c.torcia(0.22, 2.0, 2.62, 0.0)
	_attorno(c, casa, 2.75, 2.6, func(k: int, z: float) -> void:
		if k == 1 or k == 2:
			c.finestra(0.0, 1.25, 1.5, 1.05, z, k == 1))
	c.qui(casa)
	c.tetto(3.65, 3.6, 3.05, 3.4, 1.4, 0.45, K.ROSSE, 0.75)
	# la fornace: una cupola di mattoni cerchiata di ferro, la bocca davanti, gli sfiati tutt'attorno, il buco in cima che butta fuoco
	var o := Vector3(-3.05, 0, -0.30)
	c.qui(o)
	var prof := [[0.0, 1.93], [0.95, 1.93], [1.85, 1.74], [2.65, 1.36], [3.25, 0.90], [3.60, 0.52]]
	for j in 5:
		c.tinta = Color.WHITE * [0.80, 1.0, 1.0, 0.80, 0.58][j]
		c.tinta.a = 1.0
		c.prisma(Vector3.ZERO, prof[j][1], prof[j + 1][1], prof[j][0], prof[j + 1][0], K.MATTONE, 14)
	c.tinta = Color(0.62, 0.54, 0.52)
	c.prisma(Vector3.ZERO, 0.68, 0.60, 3.50, 3.95, K.PIETRA, 9, 0.0, K.BRACE)
	c.tinta = Color.WHITE
	for q: Array in [[0.90, 1.99, 0.15], [1.82, 1.80, 0.13], [2.62, 1.42, 0.12]]:
		c.prisma(Vector3.ZERO, float(q[1]), float(q[1]) - 0.03, float(q[0]), float(q[0]) + float(q[2]), K.FERRO, 14)
	for q: Array in [[0.0, 0.0, 2.3], [-0.22, 0.12, 1.5]]:
		c.fiamma(Vector3(q[0], 3.86, q[1]), q[2], 0.0)
	_bocca(c, 0.0, 0.34, 1.55, 1.60, 1.55, 0.80)
	for a in [0.82, -0.82, 1.62, -1.62, 2.4, -2.4]:
		c.qui(o, a)
		c.scatola(Vector3(0, 1.38, 1.80), Vector3(0.50, 0.50, 0.20), K.FERRO, "d")
		c.quadretto(-0.18, 1.20, 0.18, 1.56, 1.915, K.FORNACE, Rect2(0.2, 0.45, 0.4, 0.4))
	c.qui(o)
	c.lumi.append([c._t * Vector3(0.9, 1.7, 4.4), 3.4, 10.0, Color(1.0, 0.56, 0.28)])
	_sprizza(c._t * Vector3(0, 3.9, 0), 0.8, 0.7)
	c.qui()
	# il carbone: il mucchio sciolto accanto alla bocca, le balle legate sotto la finestra, i tronchi che aspettano
	c.tinta = Color(0.62, 0.54, 0.52)
	c.prisma(Vector3(-1.05, 0, d - 0.72), 0.72, 0.12, 0.0, 0.62, K.CORTECCIA, 9, 0.0, K.CORTECCIA)
	c.tinta = Color.WHITE
	for q: Array in [[2.65, 0.27], [2.65, 0.80], [3.65, 0.27]]:
		_balla(c, Vector3(q[0], q[1], d - 0.32))
	_balla(c, Vector3(3.15, 0.80, d - 0.30))
	c.tinta = Color(0.46, 0.41, 0.40)
	c.legna(-3.0, 2.6, 1.5, -d + 0.05, 0.55)
	c.legna(4.55, 0.7, 1.25, -d + 0.05, 0.6)
	c.tinta = Color.WHITE
	c.stendardo(4.25, 2.95, 0.80, 1.9, d - 0.88, 1)


## Il tegolaio: il tetto è coperto a metà. L'altra metà sono travicelli e correnti, e le tegole aspettano a terra, a pile.
func _tegolaio(c: Cantiere, w: float, d: float) -> void:
	c.scarpa(w - 0.75, d - 0.65, 0.0, 0.8, 0.22, K.MATTONE, true, 1)
	c.corpo(w - 0.8, d - 0.7, 0.8, 3.0, K.CARBONE, 0.85, 1.0)
	c.tinta = Color(0.72, 0.64, 0.58)
	c.corpo(w - 0.78, d - 0.68, 2.35, 3.0, K.CALCE, 0.9, 0.7)
	c.tinta = Color.WHITE
	_ritti(c, w - 0.8, d - 0.7, 0.7, 3.2, 0.20)
	var z := d - 0.7
	for x in [-1.5, 1.35]:
		_ritto(c, Vector3(x, 0.7, z), 3.1, 0.17)
	c.trave(Vector3(-w + 0.7, 2.34, z + 0.08), Vector3(w - 0.7, 2.34, z + 0.08), 0.20, 0.22, K.LACCA)
	c.scatola(Vector3(0, 3.06, 0), Vector3((w - 0.8) * 2.0, 0.12, (d - 0.7) * 2.0), K.CARBONE, "")
	var y := 3.10
	var h := 3.5
	_due_acque(c, -w - 0.55, 0.35, d + 0.7, y, h, true)
	_due_acque(c, 0.35, w + 0.45, d + 0.7, y, h, false, 3)
	_timpano(c, -w + 0.55, -1.0, d + 0.2, y + 0.18, h - 0.45, K.CARBONE)
	# le tegole già posate in basso sulla metà nuda, a scalini
	for s in 2:
		c.qui(Vector3.ZERO, PI * s)
		for k in 5:
			var x0 := (0.35 + k * 0.92) if s == 0 else (-0.35 - (k + 1) * 0.92)
			var t1: float = [0.52, 0.44, 0.30, 0.30, 0.16][k]
			var q0 := Vector3(0, y + 0.04, d + 0.7)
			var q1 := Vector3(0, y + 0.06 + h * pow(t1, 1.32), (d + 0.7) * (1.0 - t1))
			c.quadro(Vector3(x0, q1.y, q1.z), Vector3(x0 + 0.92, q1.y, q1.z), Vector3(x0 + 0.92, q0.y, q0.z), Vector3(x0, q0.y, q0.z), K.ROSSE)
			c.quadro(Vector3(x0, q0.y + 0.03, q0.z + 0.02), Vector3(x0 + 0.92, q0.y + 0.03, q0.z + 0.02), Vector3(x0 + 0.92, q0.y - 0.2, q0.z), Vector3(x0, q0.y - 0.2, q0.z), K.LINGUE, PackedVector2Array([Vector2(x0 * 0.62, 0.045), Vector2((x0 + 0.92) * 0.62, 0.045), Vector2((x0 + 0.92) * 0.62, 0.205), Vector2(x0 * 0.62, 0.205)]))
	c.qui()
	c.trave(Vector3(-w - 0.6, y + h + 0.10, 0), Vector3(0.4, y + h + 0.10, 0), 0.42, 0.40, K.LINGUE, Vector2(0.25, 0.5), 3.0)
	c.trave(Vector3(-w - 0.62, y + h + 0.42, 0), Vector3(0.42, y + h + 0.42, 0), 0.36, 0.30, K.LINGUE, Vector2(0.03, 0.22), 2.0)
	c.trave(Vector3(0.3, y + h - 0.06, 0), Vector3(w + 0.75, y + h - 0.06, 0), 0.24, 0.28)
	c.ceffo(Vector3(-w - 0.62, y + h - 0.10, 0), -PI * 0.5, 0.85)
	c.trave(Vector3(w - 0.8, 3.1, 0), Vector3(w - 0.8, y + h - 0.1, 0), 0.22, 0.22)
	# la facciata, la scala appoggiata alla gronda, il ponteggio
	c.uscio(-0.05, 0.08, 1.7, 2.1, z + 0.22, 3, 0.26)
	c.finestra(-2.85, 1.2, 1.7, 1.0, z)
	c.finestra(2.75, 1.2, 1.7, 1.0, z)
	c.torcia(1.72, 2.05, z + 0.1, 0.0)
	for s in [-1.0, 1.0]:
		c.qui(Vector3.ZERO, s * PI * 0.5)
		c.finestra(0.0, 1.25, 1.6, 1.0, w - 0.8, s < 0.0)
	c.qui()
	for s in [-1.0, 1.0]:
		c.trave(Vector3(3.9 + s * 0.26, 0.0, d - 0.12), Vector3(3.9 + s * 0.26, 4.1, d - 0.75), 0.08, 0.10)
	for k in 9:
		c.trave(Vector3(3.62, 0.38 + k * 0.42, d - 0.16 - k * 0.064), Vector3(4.18, 0.38 + k * 0.42, d - 0.16 - k * 0.064), 0.06, 0.06)
	# le pile di tegole, una con la paglia sopra
	for q: Array in [[-4.25, 0.92, 0.85, 0.9], [-3.35, 0.62, 0.75, 0.6], [2.55, 0.74, 0.95, 0.75], [1.65, 0.36, 0.7, 0.62]]:
		var m := Vector3(q[2], q[1], q[3] * 0.72)
		c.qui()
		c.scatola(Vector3(q[0], m.y * 0.5, d - 0.38), m, K.LINGUE, "s", Vector2.ZERO, K.ROSSE)
		for k in 4:                                                      # le tegole di piatto, una sull'altra
			c.qui(Vector3(q[0], 0, d - 0.38), k * PI * 0.5)
			var l := (m.x if k % 2 == 0 else m.z) * 0.5
			c.quadretto(-l, 0.0, l, m.y, (m.z if k % 2 == 0 else m.x) * 0.5 + 0.012, K.LINGUE, Rect2(0, 0.255, l * 0.7, 0.235))
	c.qui()
	c.lumi.append([c._t * Vector3(-0.8, 2.0, d + 1.1), 2.6, 8.5, CALDA])


## La tintora: due piani, e davanti le pertiche alte coi teli rossi stesi ad asciugare.
func _tintora(c: Cantiere, w: float, d: float) -> void:
	c.scatola(Vector3(0, 0.18, -0.1), Vector3(w * 2.0 - 0.9, 0.36, d * 2.0 - 1.2), K.PIETRA, "s")
	c.qui(Vector3(0, 0, -0.35))
	var e := d - 0.95
	c.corpo(w - 0.8, e, 0.36, 2.7, K.MATTONE, 0.72, 0.6)
	_ritti(c, w - 0.8, e, 0.3, 2.8, 0.20)
	_attorno(c, Vector3(0, 0, -0.35), w - 0.8, e, func(k: int, q: float) -> void:
		var l := (w - 0.8) if k % 2 == 0 else e
		for i in 8 if k % 2 == 0 else 5:
			var x := lerpf(-l, l, i / (7.0 if k % 2 == 0 else 4.0))
			c.trave(Vector3(x, 2.84, q - 0.4), Vector3(x, 2.84, q + 0.40), 0.18, 0.20, K.LACCA))
	c.qui(Vector3(0, 0, -0.35))
	c.fascia(w - 0.45, e + 0.35, 2.96, w + 0.5, e + 1.35, 2.7, 0.0, 5.35, 3.3, K.CARBONE, 0.45, 0.6)
	c.scatola(Vector3(0, 2.97, 0), Vector3(w * 2.0 - 0.8, 0.10, e * 2.0 + 0.8), K.CARBONE, "")
	_ritti(c, w - 0.45, e + 0.35, 2.96, 5.5, 0.19)
	_attorno(c, Vector3(0, 0, -0.35), w - 0.45, e + 0.35, func(k: int, q: float) -> void:
		for x: float in ([-2.9, 0.0, 2.9] if k % 2 == 0 else [0.0]):
			c.finestra(x, 3.65, 1.5, 1.05, q, (k + int(x)) % 3 != 1)
		var l := (w - 0.45) if k % 2 == 0 else (e + 0.35)
		_fregio(c, -l, l, 4.98, 5.48, q + 0.05))
	c.qui(Vector3(0, 0, -0.35))
	c.tetto_timpani(w + 0.5, e + 1.35, 5.35, 3.3, 2.7, 0.45, 0.5, 0.95, K.CARBONE)
	c.uscio(1.5, 0.36, 1.6, 2.05, e, 4, 0.26)
	c.finestra(-2.1, 1.05, 2.2, 1.15, e)
	c.torcia(3.25, 2.05, e, 0.0)
	c.qui()
	# le pertiche: ritte davanti alla casa, e in cima la stanga coi teli
	for x in [-4.75, -0.15, 4.75]:
		c.palo(Vector3(x, 0, d - 0.12), Vector3(x, 7.6, d - 0.12), 0.11, 0.08, K.LACCA, 6)
		c.palo(Vector3(x, 0, d - 0.12), Vector3(x, 0.5, d - 0.12), 0.15, 0.14, K.CARBONE, 6)
	c.grande = true
	for y in [7.35, 5.3]:
		c.palo(Vector3(-5.2, y, d - 0.12), Vector3(5.2, y, d - 0.12), 0.065, 0.065, K.CANNE, 6, 1)
	c.grande = false
	for q: Array in [[-4.5, -3.35, 7.35, 3.2, 0.0], [-3.15, -2.25, 7.35, 4.0, 0.5], [-2.05, -0.95, 7.35, 3.0, 0.0], [0.35, 1.35, 7.35, 3.5, 0.5], [1.6, 2.75, 7.35, 2.9, 0.0], [3.0, 3.9, 7.35, 3.9, 0.5]]:
		_telo(c, q[0], q[1], q[2], q[3], d - 0.10, K.DRAPPI_ARSI, Rect2(q[4], 0.03, 0.5, 0.36))
	# le vasche, piene di rosso
	for q: Array in [[-4.1, 0.62], [-2.75, 0.70], [-0.75, 0.55]]:
		var o := Vector3(q[0], 0, d - 0.78)
		c.prisma(o, float(q[1]) * 0.92, q[1], 0.0, 0.82, K.RITTE, 10, 2.0)
		for y in [0.18, 0.62]:
			c.prisma(o, float(q[1]) * 0.985, float(q[1]) * 1.0, y, y + 0.07, K.FERRO, 10)
		c.tinta = Color(0.85, 0.30, 0.24)
		c.prisma(o, float(q[1]) * 0.9, float(q[1]) * 0.9, 0.70, 0.71, K.LACCA, 10, 0.0, K.LACCA)
		c.tinta = Color.WHITE
	c.palo(Vector3(-2.75, 0.75, d - 0.85), Vector3(-3.15, 1.75, d - 0.40), 0.035, 0.03, K.TRAVE, 5)
	c.lumi.append([c._t * Vector3(-0.6, 2.1, d + 1.2), 2.6, 8.5, CALDA])


## Il vasaio: tre volte di mattoni che salgono una dietro l'altra, col camino in fondo, e davanti la bottega coi vasi.
func _vasaio(c: Cantiere, w: float, d: float) -> void:
	# il forno che sale
	for k in 3:
		var z0 := d - 0.45 - k * 1.95
		var alta: float = [1.75, 2.35, 2.95][k]
		c.tinta = Color.WHITE * [1.0, 0.86, 0.72][k]
		c.tinta.a = 1.0
		for j in 8:
			var a := PI * j / 8.0
			var b := PI * (j + 1) / 8.0
			var p := func(t: float, z: float) -> Vector3: return Vector3(-3.35 - cos(t) * 1.55, minf(1.0, sin(t) * 1.25) * alta * (0.72 + 0.28 * sin(t)), z)
			var pa: Vector3 = p.call(a, z0)
			var pb: Vector3 = p.call(b, z0)
			var qa: Vector3 = p.call(a, z0 - 2.05)
			var qb: Vector3 = p.call(b, z0 - 2.05)
			c.quadro(qa, qb, pb, pa, K.MATTONE)
			c.quadro(pa, pb, Vector3(pb.x, 0, z0), Vector3(pa.x, 0, z0), K.MATTONE)
			c.quadro(qb, qa, Vector3(qa.x, 0, z0 - 2.05), Vector3(qb.x, 0, z0 - 2.05), K.MATTONE)
	c.tinta = Color.WHITE
	_bocca(c, -3.35, 0.38, 1.25, 1.10, d - 0.47, 0.36)
	for k in 2:
		c.quadretto(-3.75, [1.85, 2.42][k], -2.95, [2.18, 2.76][k], d - 0.42 - (k + 1) * 1.95, K.FORNACE, Rect2(0.14, 0.45, 0.72, 0.34))
	c.prisma(Vector3(-3.35, 0, -d + 0.55), 0.74, 0.52, 0.0, 6.6, K.MATTONE, 4)
	c.prisma(Vector3(-3.35, 0, -d + 0.55), 0.66, 0.70, 6.45, 6.75, K.PIETRA, 4, 0.0, K.BRACE, true)
	c.fiamma(Vector3(-3.35, 6.66, -d + 0.55), 1.7, 0.0)
	c.lumi.append([c._t * Vector3(-2.8, 1.6, d + 1.6), 3.2, 9.0, Color(1.0, 0.56, 0.28)])
	# la casa
	c.qui(Vector3(1.65, 0, -0.35))
	c.scarpa(3.05, 2.55, 0.0, 0.8, 0.22, K.MATTONE, true, 1)
	c.corpo(2.95, 2.45, 0.8, 2.6, K.CARBONE, 0.85, 1.0)
	c.fascia(2.97, 2.47, 2.55, 3.95, 3.65, 1.7, 0.0, 3.10, 2.9, K.CARBONE, 1.0, 0.7)
	c.tinta = Color(0.72, 0.64, 0.58)
	c.corpo(2.98, 2.48, 2.45, 3.05, K.CALCE, 0.9, 0.7)
	c.tinta = Color.WHITE
	_ritti(c, 2.95, 2.45, 0.7, 3.3, 0.19)
	c.trave(Vector3(-3.1, 2.44, 2.54), Vector3(3.1, 2.44, 2.54), 0.20, 0.22, K.LACCA)
	c.uscio(1.75, 0.08, 1.45, 2.1, 2.67, 3, 0.26)
	c.quadretto(-2.75, 1.0, 0.55, 2.25, 2.48, K.SCAFFALE, Rect2(0, 0, 1.0, 0.68))
	for x in [-2.85, -1.1, 0.65]:
		c.trave(Vector3(x, 0.8, 2.52), Vector3(x, 2.4, 2.52), 0.15, 0.15, K.LACCA)
	c.scatola(Vector3(-1.1, 0.90, 2.76), Vector3(3.7, 0.12, 0.62), K.TRAVE, "")
	for k in 6:
		_vaso(c, Vector3(-2.6 + k * 0.58, 0.96, 2.78), 0.42 + 0.12 * (k % 3), K.MATTONE if k % 2 == 0 else K.CALCE, [Color(1.0, 0.8, 0.7), Color(0.75, 0.68, 0.6), Color(0.8, 0.45, 0.35)][k % 3])
	c.quadro(Vector3(-2.95, 2.46, 2.52), Vector3(0.75, 2.46, 2.52), Vector3(0.75, 2.62, 3.45), Vector3(-2.95, 2.62, 3.45), K.RITTE)
	c.quadro(Vector3(0.75, 2.42, 2.52), Vector3(-2.95, 2.42, 2.52), Vector3(-2.95, 2.58, 3.45), Vector3(0.75, 2.58, 3.45), K.RITTE)
	c.tetto(3.95, 3.65, 3.10, 2.9, 1.7, 0.45, K.ROSSE, 0.75)
	for s in [-1.0, 1.0]:
		c.qui(Vector3(1.65, 0, -0.35), s * PI * 0.5)
		c.finestra(0.0, 1.25, 1.5, 1.0, 2.95, s > 0.0)
	c.qui()
	c.lanterna_carta(Vector3(4.75, 2.85, d - 0.15), LANTERNA, 1.2)
	# i vasi ad asciugare
	for q: Array in [[-1.75, 1.25, 0], [-1.25, 0.95, 1], [-0.75, 1.15, 2], [0.0, 0.85, 1], [4.55, 1.2, 0], [4.05, 0.85, 2]]:
		_vaso(c, Vector3(q[0], 0.0, d - 0.28), q[1], K.MATTONE if int(q[2]) != 1 else K.CALCE, [Color(1.0, 0.82, 0.72), Color(0.66, 0.58, 0.52), Color(0.72, 0.42, 0.34)][q[2]])


# ------------------------------------------------------------------ la Fenice di ferro
## Un'ala: il braccio di ferro che sale dalla spalla al polso e poi va in fuori, squarciato davanti, col fuoco dentro che esce per tutta la lunghezza; e tre ordini di penne: le lunghe di ferro, arroventate
## in punta, sopra quelle di bronzo, sopra ancora le corte.
func _ala(c: Cantiere, s: float) -> void:
	var braccio := [Vector3(s * 1.5, 9.3, 1.0), Vector3(s * 3.2, 9.35, 1.25), Vector3(s * 5.0, 10.6, 1.6), Vector3(s * 6.8, 12.0, 2.0), Vector3(s * 9.0, 12.3, 2.6)]
	c.curva(braccio, [0.46, 0.44, 0.40, 0.38, 0.18], K.FERRO, 8, 4)
	var dove := [1.0, 0.965, 0.925, 0.885, 0.845, 0.80, 0.755, 0.71, 0.655, 0.60, 0.54, 0.475, 0.41, 0.34, 0.27, 0.19]
	var gradi := [30.0, 16.0, 2.0, -12.0, -26.0, -39.0, -51.0, -62.0, -71.0, -77.0, -82.0, -85.0, -88.0, -90.0, -92.0, -95.0]
	var lunghe := [4.7, 5.2, 5.4, 5.4, 5.2, 5.0, 4.8, 4.7, 4.9, 5.0, 4.9, 4.7, 4.4, 4.2, 4.0, 3.5]
	for ordine in 3:
		var quante: int = [16, 14, 13][ordine]
		for i in quante:
			var f := (i + 0.5 * (ordine % 2)) / float(quante - 1) * 15.0
			var k := mini(int(f), 14)
			var r := f - k
			var o := _su_curva(braccio, lerpf(dove[k], dove[k + 1], r))
			var g := lerpf(gradi[k], gradi[k + 1], r) + c.caso.randf_range(-1.6, 1.6)
			var l := lerpf(lunghe[k], lunghe[k + 1], r) * float([1.0, 0.56, 0.32][ordine]) * c.caso.randf_range(0.95, 1.04)
			var d := _verso(g, s, 0.10)
			var storta := Vector3.BACK.rotated(d, s * 0.24)
			c.tinta = Color.WHITE * c.caso.randf_range(0.84, 1.10)
			c.tinta.a = 1.0
			_penna(c, o + d * float([0.0, 0.16, 0.28][ordine]) + Vector3(0, 0, -0.14 + 0.22 * ordine + 0.012 * (i % 2)), d, storta, l, [0.92, 0.80, 0.66][ordine], [0, 1, 0][ordine], [0.35, 0.18, 0.05][ordine], -s * [0.42, 0.18, 0.0][ordine], ordine == 0, ordine > 0)
	c.tinta = Color.WHITE
	# lo squarcio: la brace dentro il braccio
	var prima := _su_curva(braccio, 0.02)
	for k in range(1, 21):
		var u := k / 20.0
		var q := _su_curva(braccio, u * 0.97)
		var su := Vector3(-(q - prima).y, (q - prima).x, 0.0).normalized() * s
		var a := prima + Vector3(0, 0.05, lerpf(0.47, 0.26, u))
		var b := q + Vector3(0, 0.05, lerpf(0.47, 0.26, u))
		var m := lerpf(0.20, 0.10, u) * (1.0 if k % 2 == 0 else 0.72)
		if s > 0.0:
			c.quadro(a + su * m, b + su * m, b - su * m, a - su * m, K.BRACE)
		else:
			c.quadro(b + su * m, a + su * m, a - su * m, b - su * m, K.BRACE)
		prima = q
	for k in 10:
		var u := lerpf(0.10, 0.985, k / 9.0)
		c.fiamma(_su_curva(braccio, u) + Vector3(0, 0.12, 0.12 * (k % 3 - 1)), [1.7, 2.1, 1.8, 2.4, 2.0, 2.7, 2.3, 2.6, 2.0, 1.5][k], 0.0)
	# lo sperone al polso, e gli anelli che tengono insieme il braccio
	c.palo(_su_curva(braccio, 0.76), _su_curva(braccio, 0.76) + Vector3(s * 0.10, 1.25, 0.45), 0.20, 0.01, K.FERRO, 6)
	for u: float in [0.02, 0.27, 0.52, 0.75]:
		var o := _su_curva(braccio, u)
		var via := (_su_curva(braccio, u + 0.03) - o).normalized() * 0.14
		c.palo(o - via, o + via, 0.54 - 0.10 * u, 0.54 - 0.10 * u, K.PIETRA, 8)


func _fenice(c: Cantiere) -> void:
	c.grande = true
	for s in [-1.0, 1.0]:
		_ala(c, s)
	# il petto: la carena davanti, la spina dietro, cinque paia di costole larghe, e dentro il rogo
	c.curva([Vector3(0, 10.5, 1.5), Vector3(0, 9.5, 3.0), Vector3(0, 8.1, 3.45), Vector3(0, 6.8, 2.8), Vector3(0, 6.1, 1.7)], [0.16, 0.19, 0.22, 0.18, 0.14], K.FERRO, 6, 3)
	c.curva([Vector3(0, 10.8, 0.9), Vector3(0, 8.6, -0.35), Vector3(0, 6.2, 0.3)], [0.30, 0.30, 0.22], K.FERRO, 6, 3)
	for k in 5:
		var y := 10.0 - k * 0.82
		var w: float = [1.75, 2.12, 2.20, 2.00, 1.45][k]
		var z: float = [2.62, 3.18, 3.36, 3.20, 2.68][k]
		for s in [-1.0, 1.0]:
			c.curva([Vector3(0, y + 0.55, -0.15), Vector3(s * w * 0.86, y + 0.44, 0.40), Vector3(s * w, y, 1.50), Vector3(s * w * 0.64, y - 0.44, z - 0.42), Vector3(0, y - 0.72, z)], [0.12, 0.15, 0.17, 0.15, 0.11], K.FERRO, 6, 2)
	c.prisma(Vector3(0, 0, 1.40), 0.60, 1.45, 6.15, 6.75, K.FERRO, 9)
	_brace(c, Vector3(0, 0, 1.40), 1.45, 0.70, 6.75, 8.1)
	for q: Array in [[0.0, 6.9, 1.7, 4.2], [-1.0, 6.9, 1.4, 3.2], [1.0, 6.8, 1.45, 3.4], [-0.52, 6.6, 2.2, 2.6], [0.56, 6.6, 2.25, 2.8]]:
		c.fiamma(Vector3(q[0], q[1], q[2]), q[3], 0.0)
	# il collo, e la gorgiera che scende sulle spalle
	_piumaggio(c, Vector3(0, 10.4, 1.5), Vector3(0, 11.7, 2.4), 1.25, 0.95)
	for k in 9:
		var a := lerpf(-1.9, 1.9, k / 8.0)
		_penna(c, Vector3(sin(a) * 0.84, 11.25, 1.95 + cos(a) * 0.72), Vector3(sin(a) * 0.95, -0.66, cos(a) * 0.80), Vector3(sin(a), 0.6, cos(a)), 1.55, 0.72, 1 if k % 2 == 0 else 0, -0.10, 0.0, false, true)
	# le cosce, gli artigli sulla trave, la coda davanti
	for s in [-1.0, 1.0]:
		_piumaggio(c, Vector3(s * 1.35, 6.45, 1.05), Vector3(s * 1.15, 7.5, 1.15), 0.36, 0.70, 10)
		c.scolpito(_ferro.artiglio, Transform3D(Basis(Vector3.UP, s * 0.12) * Basis.from_scale(Vector3.ONE * 2.1), Vector3(s * 1.36, 5.62, 0.92)), K.FERRO, 2.0, 0.25)
	for k in 5:
		var x := (k - 2) * 0.46
		c.tinta = Color.WHITE * (1.0 if k % 2 == 0 else 0.86)
		c.tinta.a = 1.0
		_penna(c, Vector3(x * 0.7, 6.45, 2.05 + 0.05 * (k % 2)), Vector3((k - 2) * 0.13, -1.0, 0.0), Vector3.BACK, 2.35 - 0.22 * absf(k - 2), 0.62, 1 if k % 2 == 0 else 0, 0.10, 0.0, true)
	# la testa: il cranio coperto di piumette di bronzo, il becco e le ciglia d'oro
	var t := Transform3D(Basis(Vector3.RIGHT, 0.36) * Basis.from_scale(Vector3.ONE * 5.3), Vector3(0, 12.0, 3.3))
	c.tinta = Color(0.80, 0.74, 0.70)
	_forma(c, _ferro.testa, t, K.PIUME, Rect2(0.5, 0.0, 0.5, 1.0), 1.9)
	c.tinta = Color(1.0, 0.43, 0.055)                                     # le tinte dei vertici sono luce lineare: un oro va scritto molto più acceso di come lo si vede
	_forma(c, _ferro.becco, t, K.OSSO, Rect2(0.60, 0.06, 0.36, 0.30), 6.0)
	c.tinta = Color.WHITE
	for s in [-1.0, 1.0]:
		c.fiamma(t * Vector3(s * 0.162, 0.008, 0.235), 1.0, 0.0)
		for k in 4:                                                     # le guance: quattro penne che scendono indietro
			var a := 1.55 + k * 0.42
			_penna(c, t * Vector3(s * sin(a) * 0.200, cos(a) * 0.17 - 0.03, -0.04), Vector3(s * sin(a), cos(a), -0.50), Vector3(s * 0.3, 0.2, 1), 1.75, 0.72, k % 2, -0.12, 0.0, false, true)
	c.fiamma(t * Vector3(0, -0.275, 0.24), 1.6, 0.0)
	# la cresta: undici lame, le più lunghe nel mezzo
	for k in 11:
		var a := (k - 5) * 0.25
		var l: float = [1.5, 1.9, 2.3, 2.7, 3.0, 3.2, 3.0, 2.7, 2.3, 1.9, 1.5][k]
		_penna(c, t * Vector3(sin(a) * 0.14, 0.10 + cos(a) * 0.09, -0.06 - 0.02 * (k % 2)), Vector3(sin(a), cos(a), -0.42), Vector3(0, 0.45, 1), l, 0.70, k % 2, -0.30, 0.0, k % 2 == 0, true)
	c.grande = false
	c.lumi.append([c._t * Vector3(0, 8.0, 7.5), 3.8, 13.0, CALDA])
	_sprizza(c._t * Vector3(0, 7.4, 1.6), 1.6, 0.0, true)


# ------------------------------------------------------------------ la piazza e i banchi
## L'uovo: la Fenice l'ha lasciato qui prima di andarsene. Sta in un nido di lance e tizzoni sopra un forno tondo, è crepato, e nessuno sa quando.
func _piazza(c: Cantiere) -> void:
	c.prisma(Vector3.ZERO, 1.29, 1.12, 0.0, 0.95, K.MATTONE, 12)
	c.tinta = Color(0.74, 0.55, 0.43)
	c.prisma(Vector3.ZERO, 1.20, 1.20, 0.95, 1.10, K.PIETRA, 12, 0.0, K.PIETRA)
	c.tinta = Color.WHITE
	for k in 6:
		c.qui(Vector3.ZERO, TAU * k / 6.0)
		c.scatola(Vector3(0, 0.48, 1.14), Vector3(0.66, 0.72, 0.16), K.FERRO, "sd")
		c.quadretto(-0.27, 0.16, 0.27, 0.80, 1.23, K.FORNACE)
	c.qui()
	_brace(c, Vector3.ZERO, 1.08, 0.80, 1.08, 1.34, 12)
	# il nido
	for k in 22:
		var a := TAU * k / 22.0 + c.caso.randf_range(-0.10, 0.10)
		var b := a + (0.85 if k % 2 == 0 else -0.85) + c.caso.randf_range(-0.2, 0.2)
		var r := 0.98 + 0.05 * (k % 3)
		var p := Vector3(sin(a) * r, 1.10 + 0.05 * (k % 4), cos(a) * r)
		var q := Vector3(sin(b) * r * 1.10, 1.72 + 0.16 * (k % 3), cos(b) * r * 1.10)
		if k % 3 == 0:
			c.palo(p, q, 0.075, 0.05, K.CARBONE, 5)
		else:
			c.trave(p, q, 0.085, 0.085, K.FERRO)
	for k in 7:                                                          # le lance, piantate storte: sopra le teste si aprono; davanti no, che si veda l'uovo
		var a := lerpf(1.35, TAU - 0.95, k / 6.0)
		var via := Vector3(sin(a), 0, cos(a))
		var p := via * 1.02 + Vector3(0, 0.95, 0)
		var q := via * (1.34 + 0.22 * (k % 2)) + Vector3(0, 3.3 + 0.5 * (k % 3), 0)
		c.palo(p, q, 0.055, 0.045, K.FERRO, 5)
		_penna(c, q - (q - p).normalized() * 0.12, q - p, via, 0.95, 0.30, k % 2, 0.0, 0.0, false, true)
	# l'uovo di bronzo: il guscio è scolpito, e dalle crepe si vede quello che c'è dentro
	var o := Vector3(0, 2.12, 0)
	c.tinta = Color(0.50, 0.27, 0.055)                                    # oro vecchio e quasi liscio: con le penne incise, dentro il nido nero, non si capiva più che era un uovo
	_forma(c, _ferro.uovo, Transform3D(Basis.from_scale(Vector3.ONE * 2.1), o), K.OSSO, Rect2(0.0, 0.0, 1.0, 1.0), 3.0, 0.02)
	c.tinta = Color.WHITE
	_tuorlo(c, o, 2.1 * 0.89)
	c.fiamma(o + Vector3(0.20, 0.36, 0.44), 0.85, 0.0)                    # il fuoco che esce dal pezzo caduto
	for k in 5:
		var a := TAU * k / 5.0 + 0.5
		c.fiamma(Vector3(sin(a) * 0.86, 1.22, cos(a) * 0.86), 1.0 + 0.25 * (k % 3), 0.0)
	# quello che ci porta la gente: candele, segni di carta, un piatto di riso
	for k in 10:
		var a := TAU * (k + 0.5) / 10.0
		c.candela(Vector3(sin(a) * 1.13, 1.10, cos(a) * 1.13), 0.12 + 0.06 * (k % 3))
	for k in 7:                                                          # i segni di carta si legano alle lance
		var a := lerpf(1.35, TAU - 0.95, k / 6.0)
		c.qui(Vector3.ZERO, a)
		c.carta(Vector3(0, 2.75 + 0.14 * (k % 3), 1.30 + 0.12 * (k % 2)), 0.18, 0.72, k * 2 + 1)
	c.qui()
	c.lumi.append([c._t * Vector3(0, 2.4, 2.3), 3.2, 10.0, CALDA])
	_sprizza(c._t * Vector3(0, 2.2, 0), 1.2, 0.0, true)


## Il banco di un mercante: quattro ritti di lacca, il telo bruciato sull'orlo, la merce in vista.
func _banco(c: Cantiere, ruolo: String) -> void:
	c = _con(c, "banchi")
	for x in [-1.95, 1.95]:
		c.palo(Vector3(x, 0, 0.72), Vector3(x, 2.95, 0.72), 0.085, 0.075, K.LACCA, 6)
		c.palo(Vector3(x, 0, -0.70), Vector3(x, 3.41, -0.70), 0.085, 0.075, K.LACCA, 6)
		for z in [0.72, -0.70]:
			c.palo(Vector3(x, 0, z), Vector3(x, 0.42, z), 0.105, 0.10, K.CARBONE, 6)
		c.trave(Vector3(x, 3.38, -0.85), Vector3(x, 2.90, 0.95), 0.09, 0.10, K.CARBONE)
	c.trave(Vector3(-2.15, 2.94, 0.72), Vector3(2.15, 2.94, 0.72), 0.10, 0.12, K.LACCA)
	c.trave(Vector3(-2.15, 3.40, -0.70), Vector3(2.15, 3.40, -0.70), 0.10, 0.12, K.LACCA)
	for i in 6:
		var x0 := lerpf(-2.2, 2.2, i / 6.0)
		var x1 := lerpf(-2.2, 2.2, (i + 1) / 6.0)
		var u0 := 0.02 + 0.96 * i / 6.0
		var u1 := 0.02 + 0.96 * (i + 1) / 6.0
		c.quadro(Vector3(x0, 3.52, -1.0), Vector3(x1, 3.52, -1.0), Vector3(x1, 2.98, 1.05), Vector3(x0, 2.98, 1.05), K.DRAPPI_ARSI, PackedVector2Array([Vector2(u0, 0.02), Vector2(u1, 0.02), Vector2(u1, 0.42), Vector2(u0, 0.42)]))
		c.quadro(Vector3(x1, 3.49, -1.0), Vector3(x0, 3.49, -1.0), Vector3(x0, 2.95, 1.05), Vector3(x1, 2.95, 1.05), K.DRAPPI_ARSI, PackedVector2Array([Vector2(u1, 0.02), Vector2(u0, 0.02), Vector2(u0, 0.42), Vector2(u1, 0.42)]))
		c.ombra(0.6, 0.6, 0.7, 0.7)
		var orlo := 0.28 + 0.10 * (i % 2)                               # corto: con la visuale alta del gioco copriva la testa di chi vende
		for g in 2:
			if g == 0:
				c.quadro(Vector3(x0, 2.98, 1.06), Vector3(x1, 2.98, 1.06), Vector3(x1, 2.98 - orlo, 1.08), Vector3(x0, 2.98 - orlo, 1.08), K.DRAPPI_ARSI, PackedVector2Array([Vector2(u0, 0.42), Vector2(u1, 0.42), Vector2(u1, 0.70), Vector2(u0, 0.70)]))
			else:
				c.quadro(Vector3(x1, 2.98, 1.05), Vector3(x0, 2.98, 1.05), Vector3(x0, 2.98 - orlo, 1.07), Vector3(x1, 2.98 - orlo, 1.07), K.DRAPPI_ARSI, PackedVector2Array([Vector2(u1, 0.42), Vector2(u0, 0.42), Vector2(u0, 0.70), Vector2(u1, 0.70)]))
			c.appeso(0.0, 0.0, 0.4, 0.4)
	c.scatola(Vector3(0, 0.45, 0.42), Vector3(4.0, 0.9, 0.62), K.CARBONE, "s", Vector2.ZERO, K.TRAVE)
	c.scatola(Vector3(0, 0.95, 0.42), Vector3(4.15, 0.10, 0.76), K.LACCA, "")
	_fregio(c, -1.9, 1.9, 0.22, 0.74, 0.745)
	for s in [-1.0, 1.0]:                                    # fuori dai pali, su un braccio: appese davanti al banco coprivano la faccia di chi vende
		c.trave(Vector3(s * 1.95, 2.70, 0.72), Vector3(s * 2.52, 2.76, 0.80), 0.045, 0.045, K.CARBONE)
		c.trave(Vector3(s * 1.95, 2.36, 0.72), Vector3(s * 2.32, 2.74, 0.77), 0.032, 0.032, K.CARBONE)
		c.lanterna_carta(Vector3(s * 2.47, 2.75, 0.79), LANTERNA, 0.95)
	c.lumi.append([c._t * Vector3(0, 2.0, 1.6), 2.3, 7.5, CALDA])
	# di giorno i lumi del villaggio sono quasi spenti, e sotto il telo chi vende era una sagoma nera: questo, piccolo, gli resta sempre acceso davanti al viso
	var viso := Edifici.luce_notte(c._t * Vector3(0.85, 1.95, -0.45), CALDA, 1.5, 4.2, radice)
	viso.remove_from_group("luci_notte")
	if ruolo == "armi":
		# le lame stese su un'asse inclinata, lo scudo con la Fenice sopra la testa di chi vende, il braciere dove si scalda il ferro
		c.quadro(Vector3(-1.75, 1.42, 0.16), Vector3(0.75, 1.42, 0.16), Vector3(0.75, 1.02, 0.74), Vector3(-1.75, 1.02, 0.74), K.DRAPPI_ARSI, PackedVector2Array([Vector2(0.04, 0.08), Vector2(0.44, 0.08), Vector2(0.44, 0.20), Vector2(0.04, 0.20)]))
		c.quadro(Vector3(0.75, 1.42, 0.14), Vector3(-1.75, 1.42, 0.14), Vector3(-1.75, 1.0, 0.10), Vector3(0.75, 1.0, 0.10), K.CARBONE)
		for k in 6:
			var x := -1.52 + k * 0.40
			var giu := Vector3(x, 1.08, 0.72)
			var su := Vector3(x + 0.04, 1.41, 0.22)
			c.trave(giu, giu.lerp(su, 0.24), 0.045, 0.045, K.LACCA)
			c.trave(giu.lerp(su, 0.24), giu.lerp(su, 0.29), [0.17, 0.12, 0.20][k % 3], 0.05, K.FERRO)
			c.tinta = Color(0.60, 0.62, 0.66)                                 # l'osso tinto di grigio è acciaio pulito
			c.trave(giu.lerp(su, 0.29), giu.lerp(su, 1.12), [0.085, 0.13, 0.065][k % 3], 0.03, K.OSSO)
			c.tinta = Color.WHITE
		for lato in 2:
			c.qui(Vector3(-1.28, 0, -0.62), PI * lato)
			c.scatola(Vector3(0, 2.02, 0.05), Vector3(0.86, 0.86, 0.08), K.FERRO, "d")
			c.quadretto(-0.38, 1.64, 0.38, 2.40, 0.10, K.FENICE)
		c.qui()
		for s in [-1.0, 1.0]:                                            # due lance in croce dietro lo scudo
			c.palo(Vector3(-1.28 + s * 0.58, 1.18, -0.70), Vector3(-1.28 - s * 0.50, 2.80, -0.70), 0.035, 0.03, K.TRAVE, 5)
			_penna(c, Vector3(-1.28 - s * 0.48, 2.72, -0.70), Vector3(-s * 0.54, 0.84, 0.0), Vector3.BACK, 0.50, 0.20, 0, 0.0, 0.0, false, true)
		c.palo(Vector3(1.30, 1.10, -0.64), Vector3(1.30, 2.20, -0.64), 0.04, 0.035, K.LACCA, 6)      # e un falcione appeso
		c.palo(Vector3(1.30, 3.36, -0.66), Vector3(1.30, 2.20, -0.66), 0.012, 0.012, K.CORDA, 3)
		_penna(c, Vector3(1.30, 1.14, -0.64), Vector3.DOWN, Vector3.BACK, 0.72, 0.30, 0, 0.0, 0.22, false, true)
		c.prisma(Vector3(1.40, 0, 0.40), 0.30, 0.22, 0.99, 1.34, K.FERRO, 8, 0.0, K.FERRO)
		_brace(c, Vector3(1.40, 0, 0.40), 0.24, 0.12, 1.30, 1.42, 7)
		c.fiamma(Vector3(1.40, 1.34, 0.40), 0.55, 0.0)
		for k in 3:
			_ardente(c, Vector3(1.30 + k * 0.07, 1.72 - 0.05 * k, 0.30), Vector3(1.345 + k * 0.07, 1.72 - 0.05 * k, 0.30), Vector3(1.38 + k * 0.05, 1.36, 0.46), Vector3(1.335 + k * 0.05, 1.36, 0.46))
	else:
		# uno scaffale a tre piani coi vasetti di tutti i colori, tutto da una parte (chi vende sta nel mezzo, e largo com'era le arrivava al collo), il fuoco sotto la pentola, le erbe a seccare
		c.scatola(Vector3(-1.27, 1.53, 0.24), Vector3(1.25, 1.08, 0.22), K.CARBONE, "")
		c.quadretto(-1.84, 1.02, -0.70, 2.03, 0.36, K.SCAFFALE, Rect2(0.0, 0.0, 0.51, 1.0))
		for k in 5:
			_vaso(c, Vector3(-1.66 + k * 0.48, 1.0, 0.58), 0.30 + 0.06 * (k % 3), [K.LACCA, K.CALCE, K.MATTONE, K.PIETRA, K.LACCA][k])
		c.prisma(Vector3(1.25, 0, 0.42), 0.16, 0.24, 1.0, 1.20, K.FERRO, 8, 0.0, K.FERRO)
		c.fiamma(Vector3(1.25, 1.16, 0.42), 0.5, 0.0)
		c.prisma(Vector3(1.25, 0, 0.42), 0.20, 0.27, 1.42, 1.72, K.FERRO, 9, 0.0, -1, true)
		c.catena(Vector3(1.25, 3.06, 0.42), Vector3(1.25, 1.72, 0.42), 0.12)
		for k in 6:
			var x := -1.6 + k * 0.64
			c.palo(Vector3(x, 3.38, -0.62), Vector3(x, 2.98, -0.62), 0.02, 0.04, K.CORDA, 4)
			if k % 2 == 0:
				c.palo(Vector3(x, 2.98, -0.62), Vector3(x + 0.03, 2.40, -0.62), 0.05, 0.13, K.PAGLIA, 6)
			else:
				c.fronda(Vector3(x, 3.06, -0.62), 0.72, 0.3 * k, 0.0)


## Tre artigli di ferro che escono dal selciato e stringono un cesto di brace.
func _lampione(c: Cantiere, quale: int) -> void:
	for k in 3:
		var a := TAU * k / 3.0 + quale * 0.7
		var via := Vector3(sin(a), 0, cos(a))
		c.curva([via * 0.60, via * 0.34 + Vector3(0, 0.55, 0), via * 0.10 + Vector3(0, 1.45, 0), via * 0.44 + Vector3(0, 2.35, 0), via * 0.34 + Vector3(0, 3.02, 0)], [0.066, 0.074, 0.066, 0.058, 0.006], K.FERRO, 5, 2)
	c.palo(Vector3(0, 1.38, 0), Vector3(0, 1.54, 0), 0.17, 0.17, K.FERRO, 6)
	c.cesto(Vector3(0, 1.98, 0), 0.70, 0.9, 10.0)


# ------------------------------------------------------------------ altarino, campana, albero
func _elemento(c: Cantiere, tipo: String) -> void:
	match tipo:
		"altarino":
			c.scatola(Vector3(0, 0.14, 0), Vector3(2.4, 0.28, 2.0), K.PIETRA, "s", Vector2.ZERO, K.LASTRE)
			c.scatola(Vector3(0, 0.62, -0.30), Vector3(1.7, 0.70, 1.05), K.MATTONE, "s", Vector2.ZERO, K.PIETRA)
			c.quadretto(-0.40, 0.34, 0.40, 0.90, 0.235, K.FORNACE, Rect2(0.13, 0.10, 0.74, 0.84))
			for s in [-1.0, 1.0]:
				_ritto(c, Vector3(s * 0.74, 0.28, 0.10), 2.45, 0.085, 6)
				_ritto(c, Vector3(s * 0.74, 0.28, -0.72), 2.45, 0.085, 6)
			c.scatola(Vector3(0, 1.68, -0.74), Vector3(1.50, 1.50, 0.10), K.CARBONE, "")
			c.quadretto(-0.62, 1.12, 0.62, 2.32, -0.67, K.FENICE)
			c.trave(Vector3(-1.0, 2.42, 0.10), Vector3(1.0, 2.42, 0.10), 0.13, 0.15, K.LACCA)
			c.qui(Vector3(0, 0, -0.30)).tettuccio(1.10, 0.98, 2.46, 0.62, 0.42)
			c.qui()
			for k in 7:
				c.candela(Vector3(-0.72 + k * 0.24, 0.97, 0.06 - 0.10 * (k % 2)), 0.12 + 0.05 * (k % 3))
			c.prisma(Vector3(0, 0, -0.34), 0.10, 0.20, 0.97, 1.12, K.FERRO, 8, 0.0, K.FERRO)
			c.fiamma(Vector3(0, 1.08, -0.34), 0.7, 0.0)
			for k in 3:
				c.carta(Vector3(-0.46 + k * 0.46, 2.34, 0.20), 0.16, 0.5, k + 2)
			c.lumi.append([c._t * Vector3(0, 1.6, 1.4), 2.0, 6.5, CALDA])
		"campana":
			c.scatola(Vector3(0, 0.10, 0), Vector3(3.1, 0.20, 3.1), K.MATTONE, "s", Vector2.ZERO, K.LASTRE)
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					c.palo(Vector3(sx * 1.40, 0.2, sz * 1.40), Vector3(sx * 1.31, 1.2, sz * 1.31), 0.20, 0.19, K.CARBONE, 8)
					c.palo(Vector3(sx * 1.31, 1.2, sz * 1.31), Vector3(sx * 1.10, 4.5, sz * 1.10), 0.17, 0.15, K.LACCA, 8)
			for y in [3.95, 4.42]:
				for s in [-1.0, 1.0]:
					c.trave(Vector3(-1.5, y, s * 1.12), Vector3(1.5, y, s * 1.12), 0.18, 0.22, K.LACCA)
					c.trave(Vector3(s * 1.12, y, -1.5), Vector3(s * 1.12, y, 1.5), 0.18, 0.22, K.LACCA)
			c.trave(Vector3(-1.3, 4.40, 0), Vector3(1.3, 4.40, 0), 0.24, 0.28, K.CARBONE)
			c.tetto(2.5, 2.5, 4.55, 1.9, 0.5, 0.42, K.ROSSE, 0.62)
			_soffitto(c, 1.90, 1.87, 4.62)
			_uccello(c.qui(Vector3(0, 6.75, 0)), 0.55)
			c.qui()
			_bronzea(c)
			for s in [-1.0, 1.0]:
				c.lanterna_carta(Vector3(s * 1.12, 3.80, 1.25), LANTERNA, 0.9)
			c.lumi.append([c._t * Vector3(0, 3.0, 2.2), 2.3, 7.5, CALDA])
		"desideri":
			_desideri(c)


## La campana: bronzo brunito a pannelli, sull'orlo una cintura di lingue di fiamma. La bocca sta a due metri e sessanta: da lì pende la corda.
func _bronzea(c: Cantiere) -> void:
	var prof := [[2.62, 0.75], [2.74, 0.73], [3.02, 0.64], [3.45, 0.60], [3.80, 0.55], [3.98, 0.36], [4.04, 0.08]]
	for j in prof.size() - 1:
		c.tinta = [Color(0.90, 0.62, 0.36), Color.WHITE, Color(1.0, 0.72, 0.44), Color(1.0, 0.72, 0.44), Color(0.92, 0.64, 0.38), Color(0.80, 0.55, 0.33)][j]
		for k in 12:
			var a := Vector3(sin(TAU * k / 12.0), 0, cos(TAU * k / 12.0))
			var b := Vector3(sin(TAU * (k + 1) / 12.0), 0, cos(TAU * (k + 1) / 12.0))
			var y0 := Vector3(0, prof[j][0], 0)
			var y1 := Vector3(0, prof[j + 1][0], 0)
			var r: Rect2 = [Rect2(k * 0.25, 0.44, 0.25, 0.05), Rect2(k * 0.70, 0.504, 0.70, 0.492), Rect2(k * 0.25, 0.27, 0.25, 0.23), Rect2(k * 0.25, 0.0, 0.25, 0.27), Rect2(k * 0.25, 0.44, 0.25, 0.06), Rect2(k * 0.25, 0.06, 0.25, 0.06)][j]
			c.quadro(a * float(prof[j + 1][1]) + y1, b * float(prof[j + 1][1]) + y1, b * float(prof[j][1]) + y0, a * float(prof[j][1]) + y0, K.LINGUE if j == 1 else K.BRONZO, PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]))
	c.tinta = Color(0.5, 0.42, 0.38)
	c.prisma(Vector3.ZERO, 0.0, 0.72, 3.3, 2.63, K.FERRO, 12)
	c.tinta = Color.WHITE
	for s in [-1.0, 1.0]:
		c.palo(Vector3(s * 0.18, 4.0, 0), Vector3(s * 0.10, 4.32, 0), 0.05, 0.05, K.FERRO, 5)


## L'albero dei desideri: mezzo l'ha bruciato la Fenice passando, e dentro arde ancora; l'altra metà ha continuato a crescere, ed è lì che la gente lega i suoi segni.
func _desideri(c: Cantiere) -> void:
	c.prisma(Vector3.ZERO, 1.34, 1.24, 0.0, 0.44, K.MATTONE, 10, 0.0, K.CENERE)
	c.prisma(Vector3.ZERO, 1.38, 1.38, 0.38, 0.48, K.PIETRA, 10)
	var tronco := [Vector3(0, 0.2, 0), Vector3(0.20, 1.5, 0.05), Vector3(-0.14, 2.9, -0.05), Vector3(0.24, 4.4, 0.10), Vector3(0.05, 6.0, 0.0)]
	c.curva(tronco, [0.66, 0.46, 0.38, 0.27, 0.05], K.CARBONE, 9, 3)
	for k in 6:                                                          # le radici
		var a := TAU * k / 6.0 + 0.3
		c.curva([Vector3(sin(a) * 0.25, 0.95, cos(a) * 0.25), Vector3(sin(a) * 0.62, 0.62, cos(a) * 0.62), Vector3(sin(a) * 1.08, 0.42, cos(a) * 1.08)], [0.22, 0.16, 0.05], K.CARBONE if cos(a + 1.2) > 0.0 else K.CORTECCIA, 6, 2)
	for k in 12:                                                         # le crepe del tronco, dove il fuoco non si è spento
		var u := 0.08 + k * 0.066
		var p := _su_curva(tronco, u)
		var q := _su_curva(tronco, u + 0.060)
		var a := -0.35 + 0.55 * sin(k * 1.9)
		var r := lerpf(0.58, 0.25, u) + 0.012
		var via := Vector3(sin(a), 0, cos(a)) * r
		var lato := Vector3(cos(a), 0, -sin(a)) * lerpf(0.085, 0.035, u) * (1.0 if k % 2 == 0 else 0.6)
		_ardente(c, q + via * 0.94 - lato * 0.4, q + via * 0.94 + lato * 0.4, p + via + lato, p + via - lato)
	# i rami: [da che altezza, verso dove, quanto lungo, quanto sale]
	for r: Array in [[2.3, 1.2, 2.6, 1.7], [2.9, 0.1, 2.3, 1.6], [3.3, 2.3, 2.5, 1.8], [3.9, 0.9, 2.2, 1.6], [4.5, 1.9, 1.7, 1.5], [2.6, 4.4, 2.5, 1.6], [3.4, 5.4, 2.3, 1.9], [4.1, 3.9, 2.0, 1.7], [4.8, 5.0, 1.5, 1.4]]:
		var via := Vector3(sin(r[1]), 0, cos(r[1]))
		var vivo: bool = via.x > -0.2
		var strato := K.CORTECCIA if vivo else K.CARBONE
		var p := _su_curva(tronco, (float(r[0]) - 0.2) / 5.8)
		var q := p + via * float(r[2]) + Vector3(0, r[3], 0)
		var g := p + via * float(r[2]) * 0.45 + Vector3(0, float(r[3]) * 0.22, 0)
		var lato := via.cross(Vector3.UP)
		c.tinta = Color(1.0, 0.84, 0.74) if vivo else Color.WHITE
		c.curva([p, g, q], [0.24, 0.15, 0.02], strato, 6, 3)
		for s in [-1.0, 1.0]:
			c.curva([p.lerp(q, 0.50), p.lerp(q, 0.68) + lato * s * 0.45, p.lerp(q, 0.92) + lato * s * 0.95 + Vector3(0, 0.4, 0)], [0.10, 0.06, 0.012], strato, 5, 2)
		c.tinta = Color.WHITE
		if not vivo:
			c.fiamma(q - via * 0.30 - Vector3(0, 0.25, 0), 0.85, 0.0)
			c.fiamma(p.lerp(q, 0.55) - Vector3(0, 0.12, 0), 0.65, 0.0)
			continue
		for k in 15:                                                     # i nastri della tintora, uno per desiderio, e fra i nastri i segni di carta
			var u := 0.22 + 0.052 * k
			var fuori: float = [0.0, 0.42, -0.42][k % 3] * maxf(0.0, u - 0.40) * 2.4
			var o: Vector3 = p.lerp(q, u) + lato * fuori + Vector3(0, -0.10 + 0.55 * absf(fuori) - 0.62 * sin(minf(u, 0.9) * PI) * float(r[3]) * 0.20, 0)
			var t := c._t
			c._t = t * Transform3D(Basis(Vector3.UP, c.caso.randf_range(-1.2, 1.2)), o)
			if k % 4 == 2:
				c.palo(Vector3(0, 0.20, 0), Vector3.ZERO, 0.012, 0.012, K.CORDA, 3)
				c.carta(Vector3.ZERO, 0.21, 0.62 + 0.14 * (k % 3), k * 3 + int(r[0] * 5.0))
			elif k % 5 in [1, 3]:                                        # uno su tre di lino crudo o di zafferano: tutti rossi, davanti alla torre nera non si staccavano
				c.tinta = Color(1.0, 0.93, 0.80) if k % 5 == 1 else Color(1.0, 0.50, 0.10)
				_telo(c, -0.09, 0.09, 0.06, -1.20 - 0.28 * (k % 3), 0.0, K.OSSO, Rect2(0.52 + 0.05 * (k % 3), 0.04, 0.09, 0.40), 1, 3)
				c.tinta = Color.WHITE
			else:
				_telo(c, -0.09, 0.09, 0.06, -1.15 - 0.30 * (k % 3), 0.0, K.DRAPPI_ARSI, Rect2(0.04 + 0.13 * (k % 7), 0.03, 0.11, 0.34), 1, 3)
			c._t = t
	for k in 10:
		c.palo(Vector3(0.16 + sin(TAU * k / 10.0) * 0.52, 1.45, 0.05 + cos(TAU * k / 10.0) * 0.52), Vector3(0.16 + sin(TAU * (k + 1) / 10.0) * 0.52, 1.45, 0.05 + cos(TAU * (k + 1) / 10.0) * 0.52), 0.08, 0.08, K.CORDA, 6)
	for k in 9:
		var a := TAU * k / 9.0
		c.candela(Vector3(sin(a) * 1.12, 0.46, cos(a) * 1.12), 0.13 + 0.06 * (k % 3))
	c.lumi.append([c._t * Vector3(0, 2.2, 2.6), 2.5, 8.0, CALDA])


# ------------------------------------------------------------------ le mura
## Mattone a scarpa fino a due metri e trenta, annerito in cima; sopra, assi di carbone fra ritti di lacca e la tettoia rossa. Fuori, le lance piantate storte come penne; ogni tanto una feritoia, e dietro c'è la brace.
func _tratto(c: Cantiere, l: float, quale: int) -> void:
	for lato in 2:
		var y := 2.3 if lato == 0 else 0.95                              # verso il borgo la base è bassa: alle 13 da questa parte è tutta ombra, e contro l'intonaco chi passa si vede
		var t := c._t
		c._t = t * Transform3D(Basis(Vector3.UP, PI * lato), Vector3.ZERO)
		var fuori := 0.55 if lato == 0 else 0.30
		c.quadro(Vector3(-l, y * 0.5, 0.85 + fuori * 0.28), Vector3(l, y * 0.5, 0.85 + fuori * 0.28), Vector3(l, 0, 0.85 + fuori), Vector3(-l, 0, 0.85 + fuori), K.MATTONE)
		c.ombra(1.0, 1.0, 0.66 + 0.2 * lato, 0.66 + 0.2 * lato)
		c.quadro(Vector3(-l, y, 0.85), Vector3(l, y, 0.85), Vector3(l, y * 0.5, 0.85 + fuori * 0.28), Vector3(-l, y * 0.5, 0.85 + fuori * 0.28), K.MATTONE)
		c.ombra(0.50 + 0.25 * lato, 0.50 + 0.25 * lato, 1.0, 1.0)
		c.tinta = Color(0.68, 0.49, 0.38)
		c.scatola(Vector3(0, y + 0.07, 0.48), Vector3(l * 2.0, 0.16, 0.92), K.PIETRA, "sd")
		if lato == 0:
			c.tinta = Color.WHITE
			c.muro(-l, y + 0.14, l, 4.2, 0.34, K.CARBONE, 0.9, 0.8)
		else:                                                            # verso il borgo l'intonaco: chiaro in basso, affumicato sotto la gronda
			c.tinta = Color(0.80, 0.62, 0.46)
			c.muro(-l, y + 0.14, l, 4.2, 0.34, K.CALCE, 0.80, 0.40)
			c.tinta = Color.WHITE
		c.trave(Vector3(-l, 3.62, 0.40), Vector3(l, 3.62, 0.40), 0.14, 0.18, K.LACCA)
		for x in [-l + 0.12, 0.06]:
			c.scatola(Vector3(x, (y + 4.35) * 0.5, 0.44), Vector3(0.22, 4.15 - y, 0.20), K.LACCA, "std", Vector2(x * 1.7 + quale * 0.9, 0.0))
		c._t = t
	c.trave(Vector3(-l + 0.12, 1.02, -0.84), Vector3(-l + 0.12, 4.1, -0.42), 0.18, 0.18, K.CARBONE)
	c.tettuccio(l, 1.05, 4.22, 0.74)
	match quale % 4:
		0, 2:
			for k in 4:
				var x := lerpf(-l * 0.8, l * 0.8, k / 3.0) + c.caso.randf_range(-0.15, 0.15)
				var p := Vector3(x, 0.0, 1.45)
				var q := Vector3(x + c.caso.randf_range(-0.45, 0.45), 2.5 + c.caso.randf_range(-0.3, 0.5), 2.15 + c.caso.randf_range(0.0, 0.3))
				c.palo(p, q, 0.055, 0.045, K.FERRO, 5)
				_penna(c, q - (q - p).normalized() * 0.12, q - p, Vector3(0, 0.3, 1), 1.05, 0.32, (k + quale) % 2, 0.0, 0.0, false, true)
		1:
			for lato in 2:
				var t := c._t
				c._t = t * Transform3D(Basis(Vector3.UP, PI * lato), Vector3.ZERO)
				c.scatola(Vector3(1.05 - lato * 2.1, 3.02, 0.36), Vector3(0.94, 0.84, 0.12), K.FERRO, "d")
				c.quadretto(0.70 - lato * 2.1, 2.70, 1.40 - lato * 2.1, 3.34, 0.44, K.FORNACE, Rect2(0.14, 0.16, 0.72, 0.68))
				c._t = t
		3:
			c.stendardo(1.05, 4.0, 1.25, 2.5, 1.10, 1 + quale % 3)
			c.trave(Vector3(1.05, 4.06, 0.3), Vector3(1.05, 4.06, 1.14), 0.10, 0.10, K.CARBONE)


## Una torre di mattone; in cima la stanza di guardia aperta, e verso fuori un becco di bronzo che regge il cesto del fuoco.
func _torre(c: Cantiere, alta: float, quale: int) -> void:
	if quale < 6:
		c = _con(c, "porta%d" % (quale / 2))
	var y := alta - (4.3 if quale < 2 else 3.6)
	c.scarpa(1.62, 1.62, 0.0, y, 0.55, K.MATTONE)
	c.tinta = Color(0.68, 0.49, 0.38)
	c.scatola(Vector3(0, y + 0.10, 0), Vector3(3.7, 0.24, 3.7), K.PIETRA, "")
	c.tinta = Color.WHITE
	_attorno(c, Vector3.ZERO, 1.62, 1.62, func(k: int, z: float) -> void:
		for x: float in [-1.6, -0.55, 0.55, 1.6]:
			c.trave(Vector3(x, y + 0.34, z - 0.5), Vector3(x, y + 0.34, z + 0.55), 0.20, 0.24, K.LACCA)
		if y > 3.6:
			c.scatola(Vector3(0, y - 1.05, z + 0.02), Vector3(0.80, 1.0, 0.16), K.FERRO, "d")
			c.quadretto(-0.29, y - 1.46, 0.29, y - 0.64, z + 0.115, K.FORNACE, Rect2(0.2, 0.14, 0.6, 0.72)) if k % 2 == 0 else c.quadretto(-0.29, y - 1.46, 0.29, y - 0.64, z + 0.115, K.FINESTRA_BUIA, Rect2(0, 0, 0.5, 1)))
	c.scatola(Vector3(0, y + 0.50, 0), Vector3(4.2, 0.12, 4.2), K.CARBONE, "")
	c.corpo(1.98, 1.98, y + 0.55, y + 1.45, K.CARBONE, 0.95, 1.0)
	_attorno(c, Vector3.ZERO, 1.98, 1.98, func(_k: int, z: float) -> void:
		c.trave(Vector3(-2.05, y + 1.48, z), Vector3(2.05, y + 1.48, z), 0.18, 0.16, K.LACCA)
		c.trave(Vector3(-1.95, y + 2.66, z - 0.1), Vector3(1.95, y + 2.66, z - 0.1), 0.18, 0.24, K.LACCA)
		c.quadro(Vector3(1.96, y + 1.45, z - 0.06), Vector3(-1.96, y + 1.45, z - 0.06), Vector3(-1.96, y + 0.56, z - 0.06), Vector3(1.96, y + 0.56, z - 0.06), K.CARBONE))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			c.palo(Vector3(sx * 1.92, y + 0.5, sz * 1.92), Vector3(sx * 1.92, y + 2.8, sz * 1.92), 0.15, 0.14, K.LACCA, 6)
	c.tetto(2.95, 2.95, y + 2.75, 1.75 if quale < 2 else 2.0, 0.45, 0.42, K.ROSSE, 0.66)
	_soffitto(c, 2.12, 2.08, y + 2.90)
	# il becco: due ganasce di bronzo che escono dal parapetto (di ferro sparivano nel nero delle assi), e il cesto in punta
	c.grande = true
	c.tinta = Color(0.88, 0.39, 0.075)
	c.curva([Vector3(0, y + 0.95, 1.6), Vector3(0, y + 1.38, 2.5), Vector3(0, y + 1.24, 3.35), Vector3(0, y + 0.60, 3.78)], [0.33, 0.29, 0.19, 0.02], K.OSSO, 7, 3)
	c.curva([Vector3(0, y + 0.36, 1.6), Vector3(0, y + 0.40, 2.3), Vector3(0, y + 0.18, 2.85)], [0.24, 0.18, 0.02], K.OSSO, 6, 2)
	c.tinta = Color.WHITE
	c.catena(Vector3(0, y + 0.98, 3.42), Vector3(0, y + 0.30, 3.42), 0.18)
	c.cesto(Vector3(0, y - 0.36, 3.42), 0.72, 0.0)
	c.grande = false


## Una porta laterale: le due ali chiuse, una davanti all'altra, coi remiganti che si incrociano sopra la trave, e nel mezzo una gabbia piccola col suo fuoco.
func _ali_chiuse(c: Cantiere, _x: float) -> void:
	c.grande = true
	for s in [-1.0, 1.0]:
		var z: float = 0.36 * s
		var braccio := [Vector3(s * 6.1, 5.7, z), Vector3(s * 6.35, 7.6, z), Vector3(s * 5.35, 9.4, z), Vector3(s * 3.7, 10.2, z), Vector3(s * 2.1, 9.9, z)]
		c.curva(braccio, [0.36, 0.34, 0.30, 0.26, 0.10], K.FERRO, 7, 3)
		for ordine in 2:
			for i in 10:
				var u := (i + 0.5 * ordine) / 9.5
				var o := _su_curva(braccio, lerpf(0.97, 0.16, u))
				var g := lerpf(-14.0, -99.0, pow(u, 0.82))                   # in giù e verso l'altra parte
				var d := Vector3(-s * cos(deg_to_rad(g)), sin(deg_to_rad(g)), 0.0)
				c.tinta = Color.WHITE * c.caso.randf_range(0.84, 1.08)
				c.tinta.a = 1.0
				var l := lerpf(5.7, 2.4, pow(u, 0.75)) * (1.0 if ordine == 0 else 0.5)
				for lato in ([0.0] if ordine == 0 else [-1.0, 1.0]):
					_penna(c, o + d * 0.1 + Vector3(0, 0, 0.012 * (i % 2) + lato * 0.13), d, Vector3(0, 0, 1.0 if lato >= 0.0 else -1.0).rotated(d, s * 0.2), l, 0.86 if ordine == 0 else 0.70, ordine, 0.10, s * 0.25, ordine == 0, ordine > 0)
		c.tinta = Color.WHITE
		for u: float in [0.10, 0.42, 0.72]:
			var o := _su_curva(braccio, u)
			var via := (_su_curva(braccio, u + 0.03) - o).normalized() * 0.13
			c.palo(o - via, o + via, 0.42 - 0.08 * u, 0.42 - 0.08 * u, K.PIETRA, 8)
		for k in 4:                                                      # le unghie dell'ala, sul polso
			_penna(c, _su_curva(braccio, 0.50 + 0.10 * k), Vector3(s * (0.5 - 0.22 * k), 1.0, 0.0), Vector3.BACK, 1.15 - 0.12 * k, 0.34, 0, 0.0, 0.0, true, true)
	# la gabbia, sulla trave
	c.prisma(Vector3.ZERO, 0.42, 0.85, 5.78, 6.20, K.FERRO, 8)
	for k in 8:
		var a := TAU * (k + 0.5) / 8.0
		var via := Vector3(sin(a), 0, cos(a))
		c.curva([via * 0.84 + Vector3(0, 6.15, 0), via * 1.0 + Vector3(0, 6.85, 0), via * 0.72 + Vector3(0, 7.55, 0), via * 0.10 + Vector3(0, 7.95, 0)], [0.075, 0.085, 0.075, 0.05], K.FERRO, 4, 2)
	_brace(c, Vector3.ZERO, 0.80, 0.35, 6.20, 6.60, 8)
	c.fiamma(Vector3(0, 6.42, 0.0), 2.3, 0.0)
	c.fiamma(Vector3(-0.35, 6.32, 0.2), 1.6, 0.0)
	c.fiamma(Vector3(0.35, 6.32, -0.2), 1.7, 0.0)
	c.grande = false


## La porta grande regge la Fenice; le altre due hanno le ali chiuse.
func _porta(c: Cantiere, l: float, quale: int) -> void:
	_con(c, "porta%d" % quale)
	var x := l + 0.95
	for s in [-1.0, 1.0]:
		c.qui(Vector3(s * (x + 0.75), 0, 0))
		c.scarpa(0.72, 1.35, 0.0, 4.2, 0.40, K.MATTONE, true, 2)
		c.tinta = Color(0.68, 0.49, 0.38)
		c.scatola(Vector3(0, 4.32, 0), Vector3(1.75, 0.26, 3.0), K.PIETRA, "")
		c.tinta = Color.WHITE
		c.qui()
		for z in [-0.95, 0.95]:
			c.palo(Vector3(s * x, 0, z), Vector3(s * x, 0.95, z), 0.44, 0.42, K.CARBONE, 9)
			c.palo(Vector3(s * x, 0.95, z), Vector3(s * x, 4.8, z), 0.36, 0.33, K.LACCA, 9)
			c.prisma(Vector3(s * x, 0, z), 0.41, 0.41, 0.92, 1.06, K.FERRO, 9)
			c.prisma(Vector3(s * x, 0, z), 0.39, 0.39, 4.30, 4.44, K.FERRO, 9)
	c.grande = true
	for z in [-0.95, 0.95]:
		c.trave(Vector3(-x - 1.9, 5.15, z), Vector3(x + 1.9, 5.15, z), 0.70, 0.86, K.LACCA)
		for s in [-1.0, 1.0]:
			c.trave(Vector3(s * (x + 1.8), 5.15, z), Vector3(s * (x + 2.7), 5.55, z), 0.74, 0.90, K.CARBONE)
	for lato in 2:
		c.qui(Vector3.ZERO, PI * lato)
		_fregio(c, -x - 1.8, x + 1.8, 4.74, 5.56, 1.32)
	c.qui()
	for k in 9:
		var q := lerpf(-x - 0.6, x + 0.6, k / 8.0)
		c.trave(Vector3(q, 5.68, -1.55), Vector3(q, 5.68, 1.55), 0.24, 0.26, K.CARBONE)
	c.grande = false
	for s in [-1.0, 1.0]:                                                # i bracieri: un artiglio di ferro che esce dal pilone, sopra la testa di chi passa. A terra, davanti alla porta, non c'è un ostacolo: un pilastrino si attraversava
		var o := Vector3(s * (x + 0.75), 2.90, 2.25)
		c.scatola(Vector3(o.x, 2.66, 1.44), Vector3(0.66, 0.86, 0.18), K.FERRO, "d")
		c.curva([Vector3(o.x, 2.62, 1.42), Vector3(o.x, 2.52, 1.90), o - Vector3(0, 0.06, 0)], [0.15, 0.13, 0.11], K.FERRO, 6, 2)
		for k in 3:
			var via := Vector3(sin(TAU * k / 3.0), 0, cos(TAU * k / 3.0))
			c.curva([o - Vector3(0, 0.10, 0), o + via * 0.44 + Vector3(0, 0.10, 0), o + via * 0.60 + Vector3(0, 0.60, 0), o + via * 0.44 + Vector3(0, 1.02, 0)], [0.10, 0.085, 0.065, 0.006], K.FERRO, 5, 2)
		c.cesto(o, 0.95, 0.0)
		if quale == 0:
			c.lumi.append([c._t * Vector3(o.x, 2.9, 3.1), 3.0, 12.0, c.chiarore])
	if quale == 0:
		_fenice(c)
		return
	_ali_chiuse(c, x)
	c.lumi.append([c._t * Vector3(0, 3.5, 1.4), 3.4, 14.0, CALDA])


# ------------------------------------------------------------------ sopra la strada del mercato
## Cinque portali di lacca, i piedi dietro i banchi. Il terzo è bruciato davvero, e nessuno l'ha toccato; il quarto ha ceduto, e l'hanno puntellato.
func _mercato(c: Cantiere) -> void:
	_con(c, "strada")
	var dove := [31.8, 27.6, 22.8, 18.0, 13.2]
	for k in 5:
		var z: float = dove[k]
		var arso := k == 2
		var lacca := K.CARBONE if arso else K.LACCA
		for s in [-1.0, 1.0]:
			var piede := Vector3(s * 10.9, 0.0, z)
			var cima := Vector3(s * 10.35, 8.5, z + (0.35 if k == 3 and s > 0.0 else 0.0))
			c.palo(piede, piede.lerp(cima, 0.19), 0.42, 0.40, K.CARBONE, 9)
			c.palo(piede.lerp(cima, 0.19), cima, 0.36, 0.30, lacca, 9)
			c.palo(piede.lerp(cima, 0.18), piede.lerp(cima, 0.20), 0.45, 0.45, K.FERRO, 9)
			if k == 3 and s > 0.0:                                       # i puntelli, fuori dalla strada
				for d in [-1.0, 1.0]:
					c.palo(Vector3(12.0, 0.0, z + d * 1.1), piede.lerp(cima, 0.62) + Vector3(0.12, 0, 0), 0.12, 0.10, K.TRAVE, 6)
				for t in [0.44, 0.62]:
					c.palo(piede.lerp(cima, t - 0.018), piede.lerp(cima, t + 0.018), 0.45, 0.45, K.CORDA, 9)
		c.grande = true
		# la trave di sotto, e quella di sopra che si alza ai capi
		var fine := 11.7 if not arso else 11.5
		c.trave(Vector3(-fine, 7.55, z), Vector3(fine if not arso else 4.4, 7.55, z), 0.38, 0.52, lacca)
		var su := [Vector3(-12.6, 10.05, z), Vector3(-9.6, 9.30, z), Vector3(-4.5, 8.98, z), Vector3(0, 8.92, z), Vector3(4.5, 8.98, z), Vector3(9.6, 9.30, z), Vector3(12.6, 10.05, z)]
		for j in 6:
			if arso and j == 4:
				continue
			c.trave(su[j], su[j + 1], 0.58, 0.62, lacca)
			c.trave((su[j] as Vector3) + Vector3(0, 0.42, 0), (su[j + 1] as Vector3) + Vector3(0, 0.42, 0), 0.86, 0.24, K.CARBONE if arso else K.LINGUE, Vector2(-1, -1) if arso else Vector2(0.03, 0.22), 2.0)
		if arso:                                                         # dove la trave si è spezzata arde ancora
			for q: Vector3 in [Vector3(4.55, 8.98, z), Vector3(9.5, 9.28, z), Vector3(4.45, 7.55, z)]:
				var v := 1.0 if q.x < 6.0 else -1.0
				if v > 0.0:
					_ardente(c, q + Vector3(0.02, 0.26, 0.24), q + Vector3(0.02, 0.26, -0.24), q + Vector3(0.02, -0.26, -0.24), q + Vector3(0.02, -0.26, 0.24))
				else:
					_ardente(c, q + Vector3(-0.02, 0.26, -0.24), q + Vector3(-0.02, 0.26, 0.24), q + Vector3(-0.02, -0.26, 0.24), q + Vector3(-0.02, -0.26, -0.24))
				c.fiamma(q + Vector3(-v * 0.15, 0.22, 0), 1.3, 0.0)
			c.catena(Vector3(4.2, 8.7, z), Vector3(10.2, 7.9, z), 0.3, 0.5)
		# la formella nel mezzo
		for lato in 2:
			c.qui(Vector3(0, 0, z), PI * lato)
			c.scatola(Vector3(0, 8.24, 0.16), Vector3(1.46, 1.46, 0.22), K.FERRO, "d")
			c.quadretto(-0.68, 7.56, 0.68, 8.92, 0.285, K.FENICE)
		c.qui()
		c.grande = false
	# le lanterne, su due file, e le corde coi segni da una parte all'altra
	for k in 4:
		var z0: float = dove[k]
		var z1: float = dove[k + 1]
		for s in [-1.0, 1.0]:
			var fila := c.corda(Vector3(s * 7.0, 7.95, z0), Vector3(s * 7.0, 7.95, z1), 0.75, 0.035, K.CORDA, 6)
			for j in [1, 3, 5]:
				var p: Vector3 = fila[j]
				var giu: float = 0.5 + 0.35 * ((j + k) % 3)
				c.palo(p, p - Vector3(0, giu, 0), 0.014, 0.014, K.CORDA, 4)
				c.lanterna_carta(p - Vector3(0, giu, 0), LANTERNA if (j + k) % 3 else Color(1.0, 0.72, 0.34), 1.45)
		var t := c.corda(Vector3(-7.0, 7.27, (z0 + z1) * 0.5), Vector3(7.0, 7.27, (z0 + z1) * 0.5), 0.55, 0.04, K.CORDA, 9)
		for j in range(1, 9):
			c.carta((t[j] as Vector3) - Vector3(0, 0.03, 0), 0.24, 0.75 + 0.18 * (j % 2), j + k)
	for z in [29.0, 20.4, 13.6]:
		c.lumi.append([Vector3(0, 5.4, z), 3.0, 13.0, Color(1.0, 0.50, 0.26)])


# ------------------------------------------------------------------ contro le mura, e fra le case
func _vita(c: Cantiere) -> void:
	c = _con(c, "strada")
	var k := 0
	for a in [0.5, -0.5, 1.0, -1.0, 2.05, -2.05, 2.7, -2.7, 2.85, -2.85]:
		c.qui(Vector3(sin(a), 0, cos(a)) * 38.55, a + PI)
		match k % 5:
			0:                                                           # le balle di carbone
				for q: Array in [[-0.55, 0.27, 0.0], [0.45, 0.27, 0.05], [-0.55, 0.27, 0.55], [0.45, 0.27, 0.58], [-0.05, 0.76, 0.28]]:
					_balla(c, Vector3(q[0], q[1], float(q[2]) - 0.35))
			1:
				c.tinta = Color(0.46, 0.42, 0.42)
				c.legna(0.0, 2.2, 1.35, -0.55, 0.75)
				c.tinta = Color.WHITE
			2:                                                           # i mattoni nuovi
				c.scatola(Vector3(-0.35, 0.45, -0.1), Vector3(1.4, 0.9, 0.8), K.MATTONE)
				c.scatola(Vector3(0.75, 0.24, 0.0), Vector3(0.7, 0.48, 0.7), K.MATTONE)
				c.scatola(Vector3(-0.55, 1.02, -0.1), Vector3(0.8, 0.24, 0.6), K.MATTONE)
			3:
				_vaso(c, Vector3(-0.55, 0, 0), 1.35, K.MATTONE, Color(1.0, 0.8, 0.7))
				_vaso(c, Vector3(0.15, 0, 0.2), 1.0, K.CALCE, Color(0.62, 0.55, 0.5))
				_vaso(c, Vector3(0.72, 0, -0.1), 1.2, K.MATTONE, Color(0.72, 0.42, 0.34))
			_:
				c.cassa(Vector3(-0.6, 0, 0), Vector3(0.95, 0.75, 0.75), 0.15)
				c.botte(Vector3(0.55, 0, 0.05), 0.42, 1.0)
		k += 1
	c.qui()
	# gli stendardi alti ai lati di chi entra
	for s in [-1.0, 1.0]:
		c.palo(Vector3(s * 10.5, 0, 36.6), Vector3(s * 10.5, 7.4, 36.6), 0.11, 0.08, K.LACCA, 6)
		c.trave(Vector3(s * 10.6, 7.1, 36.6), Vector3(s * 8.9, 7.1, 36.6), 0.09, 0.09, K.LACCA)
		c.qui(Vector3(s * 9.75, 0, 36.6), PI)
		c.stendardo(0.0, 7.0, 1.5, 4.4, 0.0, 0 if s < 0.0 else 1, false)
		c.qui()
	# le corde fra le gronde: lanterne e segni di carta
	for z in [14.0, -11.0]:
		var fila := c.corda(Vector3(-21.2, 7.3, z), Vector3(21.2, 7.3, z), 1.2, 0.045, K.CORDA, 22)
		for j in range(3, 20):
			var p: Vector3 = fila[j]
			if j % 5 == 2 and absf(p.x) > 3.0:
				c.lanterna_carta(p, LANTERNA, 1.3)
			else:
				c.carta(p, 0.20, 0.5 + 0.16 * (j % 3), j)


## Per terra: la strada di lastre nere, e ai suoi lati i due canaletti dove si butta la brace dei forni; vanno dalla porta alla Torre e girano attorno alla piazza. Attorno all'uovo, la cenere.
func _strade(c: Cantiere) -> void:
	var y := 0.03
	var z := 41.0
	c.tinta = Color(0.66, 0.60, 0.58)
	while z > -0.2:
		_steso(c, [Vector3(-2.75, y, z - 2.0), Vector3(2.75, y, z - 2.0), Vector3(2.75, y, z), Vector3(-2.75, y, z)], K.LASTRE)
		z -= 2.0
	_steso(c, [Vector3(-2.75, y, -20.1), Vector3(2.75, y, -20.1), Vector3(2.75, y, -13.2), Vector3(-2.75, y, -13.2)], K.LASTRE)
	c.tinta = Color.WHITE
	var o := Vector3(0, 0, -7)
	c.tinta = Color(0.62, 0.54, 0.52)
	c.prisma(o, 6.6, 6.5, 0.0, 0.045, K.PIETRA, 24)
	c.tinta = Color.WHITE
	for k in 24:
		var a := TAU * (k - 0.5) / 24.0
		var b := TAU * (k + 0.5) / 24.0
		var da := Vector3(sin(a), 0, cos(a))
		var fa := Vector3(sin(b), 0, cos(b))
		for g: Array in [[6.5, 6.15, K.PIETRA, 0.6], [5.75, 3.4, K.LASTRE, 0.66], [3.4, 1.0, K.CENERE, 1.0]]:
			c.tinta = Color.WHITE * float(g[3])
			c.tinta.a = 1.0
			var q := o + Vector3(0, 0.045, 0)
			_steso(c, [q + da * float(g[1]), q + fa * float(g[1]), q + fa * float(g[0]), q + da * float(g[0])], g[2])
		c.tinta = Color.WHITE
		_canaletto(c, o + da * 5.95, o + fa * 5.95, 0.046)
	for s in [-1.0, 1.0]:
		for g: Array in [[41.0, -0.9], [-13.0, -20.0]]:
			var n := maxi(1, int((float(g[0]) - float(g[1])) / 3.0))
			for i in n:
				_canaletto(c, Vector3(s * 2.98, 0, lerpf(g[0], g[1], float(i) / n)), Vector3(s * 2.98, 0, lerpf(g[0], g[1], float(i + 1) / n)), 0.032)


## Un pezzo di canaletto da `a` a `b`: mezzo palmo di pietra per parte, e in mezzo la brace.
func _canaletto(c: Cantiere, a: Vector3, b: Vector3, y: float) -> void:
	var via := (b - a).normalized()
	var lato := Vector3(-via.z, 0, via.x)
	var su := Vector3(0, y, 0)
	var l := a.distance_to(b)
	var u := fposmod(a.x * 0.31 + a.z * 0.43, 1.0)
	c.tinta = Color(0.64, 0.51, 0.43)
	for s in [-1.0, 1.0]:
		var h := Vector3(0, 0.035, 0)
		var p: Vector3 = lato * (0.155 if s > 0.0 else -0.30) + su + h
		var q: Vector3 = lato * (0.30 if s > 0.0 else -0.155) + su + h
		c.quadro(b + p, b + q, a + q, a + p, K.PIETRA)
	c.tinta = Color.WHITE
	c.quadro(b - lato * 0.16 + su, b + lato * 0.16 + su, a + lato * 0.16 + su, a - lato * 0.16 + su, K.BRACE, PackedVector2Array([Vector2(u + l * 0.45, 0.1), Vector2(u + l * 0.45, 0.24), Vector2(u, 0.24), Vector2(u, 0.1)]))


## Un pezzo di selciato: il disegno è quello del villaggio visto da sopra, così le pietre passano da un pezzo all'altro. Due metri e settanta per disegno: lastre a misura di piede.
func _steso(c: Cantiere, p: Array, strato: int) -> void:
	c.quadro(p[0], p[1], p[2], p[3], strato, PackedVector2Array(p.map(func(q: Vector3) -> Vector2: return Vector2(q.x, q.z) / 2.7)))
