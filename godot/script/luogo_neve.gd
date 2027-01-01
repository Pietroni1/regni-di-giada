extends RefCounted
## Il Borgo dell'Aurora (Luoghi, tipo `neve`), rifatto nello stile antico il 31 dicembre coi mattoni dei villaggi (`Cantiere`; materie: tools/antico/villaggio_aurora.py).
##
## Sei case sotto una lanterna di pietra grande come un campanile. La tengono accesa perché dove arriva la sua luce i Vegliardi delle Nevi non entrano: attorno alle case ci sono le loro orme, e si
## fermano tutte alla stessa distanza. Uno ci ha provato: è ancora lì, gelato, con la mano tesa verso il fuoco. Dalla lanterna parte un filo di lumini per ogni casa; quello della sesta è spezzato, e
## la sesta ha il tetto sfondato, le unghiate sulla facciata e le carte sulla porta. In piazza la prima fiamma, chiusa in una gabbia di ghiaccio e incatenata perché non se ne vada.
##
## Case, pini, viandanti e cancello stanno dove li mette il server (shared/luoghi.js): sotto i due metri e mezzo niente di nuovo fuori dagli ostacoli, tranne neve bassa in cui si affonda.
## Il cantiere mette tutto sotto `n`, mai sotto i solidi: `Edifici.fondi` perderebbe lo strato delle materie.

const K := preload("res://script/cantiere.gd")
const BIANCA := Color(0.92, 0.95, 1.0)
const VAMPA := Color(0.30, 0.78, 1.0, 1.0)              # il fuoco azzurro
const CELESTE := Color(0.13, 0.52, 1.0)                 # la carta accesa dei lumini
const FREDDA := Color(-0.15, 0.62, 1.35)                # la luce che fanno (luce_notte la schiarisce di mezzo passo)
const CALDA := Color(1.0, 0.68, 0.36)
const ROSSA := Color(1.0, 0.34, 0.18)
const ROTTA := 5                                        # la sesta casa
const GELATO := Vector3(9.6, 0.0, -27.8)                # al posto di questo pino c'è il Vegliardo: stesso ingombro

var n: Node3D
var l: Dictionary
var caso := RandomNumberGenerator.new()
var _aperti: Array = []                # [cantiere, fino a quando si vede, fa ombra, sta per terra]
var _capi: Array = []                  # dove si attacca il filo di ogni casa
var _corre := 0.0                      # i ghiaccioli non cominciano mai dallo stesso punto


static func costruisci(dove: Node3D, _solidi: Node3D, luogo: Dictionary) -> void:
	var b = new()
	b.n = dove
	b.l = luogo
	b._tutto()


func _tutto() -> void:
	caso.seed = 1907
	for i in l.case.size():
		_casa(i, l.case[i])
	_lanterna()
	_lume()
	_cancello()
	_banco()
	var viandanti := apri(0, 0, 0, 160.0)
	for i in l.lampioni.size():
		_viandante(viandanti, i, float(l.lampioni[i][0]), float(l.lampioni[i][1]))
	var boschi := [apri(), apri(), apri(), apri()]
	for p in l.pini:
		var x := float(p.x)
		var z := float(p.z)
		if Vector2(x - GELATO.x, z - GELATO.z).length() < 0.1:
			_gelato(apri(x, z, 0.0))
		else:
			_pino(boschi[(2 if z < 0.0 else 0) + (1 if x < 0.0 else 0)], x, z, float(p.s))
	_fili()
	_orme(apri(0, 0, 0, 200.0, false, true))
	_chiudi()


func _su(x: float, z: float) -> float:
	return Luoghi._quota(l, x, z)


func apri(x := 0.0, z := 0.0, giro := 0.0, vista := 330.0, ombra := true, terra := false) -> Cantiere:
	var c := Cantiere.new()
	c.casa = Transform3D(Basis(Vector3.UP, giro), Vector3(x, _su(x, z) if absf(x) + absf(z) > 0.01 else 0.0, z))
	c.caso.seed = 88 + _aperti.size() * 77
	c.vampa = VAMPA
	c.chiarore = FREDDA
	c.qui()
	_aperti.append([c, vista, ombra, terra])
	return c


func _chiudi() -> void:
	var fuochi: Array = []
	K.ombra_unica(_aperti, n, Antico.villaggio(true, true))
	for a: Array in _aperti:
		var c: Cantiere = a[0]
		fuochi.append_array(c.fuochi)
		for q: Array in c.lumi:
			var luce := Edifici.luce_notte(q[0], q[3], q[1], q[2], n)
			if q[2] > 18.0:                                     # la lanterna e il Lume si devono vedere dal cancello
				luce.distance_fade_begin = 130.0
				luce.distance_fade_length = 40.0
		c.nodo(n, Antico.villaggio(bool(a[3]), true), a[1], a[2])
	Cantiere.accendi(fuochi, n)
	_aperti.clear()


# ------------------------------------------------------------------ gli attrezzi della neve
## Le normali dei quattro vertici dell'ultimo quadrilatero: la neve e i sassi tondi non hanno spigoli.
func _liscia(c: Cantiere, nn: Array) -> void:
	var k := c._n.size() - 4
	for j in 4:
		c._n[k + j] = (c._t.basis * (nn[j] as Vector3)).normalized()


## Un solido tornito attorno alla verticale: `profilo` da sotto a sopra (raggio, altezza). `onda`: quanto è storto.
func _tornito(c: Cantiere, o: Vector3, profilo: Array, lati: int, strato: int, giri := 2.0, onda := 0.0, liscio := true) -> void:
	var m := profilo.size()
	var seme := caso.randf() * TAU
	var lungo := [0.0]
	for i in m - 1:
		lungo.append(lungo[i] + (profilo[i] as Vector2).distance_to(profilo[i + 1]))
	var storto := func(a: float) -> float: return 1.0 + onda * (sin(a * 2.0 + seme) * 0.6 + sin(a * 5.0 + seme * 2.3) * 0.4)
	var punto := func(i: int, a: float) -> Vector3:
		var p: Vector2 = profilo[i]
		return o + Vector3(sin(a) * p.x * storto.call(a), p.y, cos(a) * p.x * storto.call(a))
	var norma := func(i: int, a: float) -> Vector3:
		var d: Vector2 = (profilo[mini(i + 1, m - 1)] as Vector2) - (profilo[maxi(i - 1, 0)] as Vector2)
		return Vector3(sin(a) * d.y, -d.x, cos(a) * d.y)
	for i in m - 1:
		for k in lati:
			var a := TAU * (k - 0.5) / lati
			var b := TAU * (k + 0.5) / lati
			var u0 := giri * k / lati
			var u1 := giri * (k + 1) / lati
			var uv := PackedVector2Array([Vector2(u0, -lungo[i + 1] * 0.25), Vector2(u1, -lungo[i + 1] * 0.25), Vector2(u1, -lungo[i] * 0.25), Vector2(u0, -lungo[i] * 0.25)])
			var p := [punto.call(i + 1, a), punto.call(i + 1, b), punto.call(i, b), punto.call(i, a)]
			if strato == K.NEVE:                                # distesa dall'alto: girata attorno si vedono gli spicchi
				uv = PackedVector2Array(p.map(func(q: Vector3) -> Vector2: return Vector2(q.x, q.z) * 0.25))
			c.quadro(p[0], p[1], p[2], p[3], strato, uv)
			if liscio:
				_liscia(c, [norma.call(i + 1, a), norma.call(i + 1, b), norma.call(i, b), norma.call(i, a)])


## Un corpo tondo lungo una fila di punti: la materia gli gira attorno, e i corsi delle pietre restano di traverso.
func _tubo(c: Cantiere, punti: Array, raggi: Array, strato: int, lati := 8, giri := 1.0) -> void:
	var m := punti.size()
	var lungo := [0.0]
	for i in m - 1:
		lungo.append(lungo[i] + (punti[i] as Vector3).distance_to(punti[i + 1]))
	var anelli := []
	var raggiera := []
	for i in m:
		var z: Vector3 = ((punti[mini(i + 1, m - 1)] as Vector3) - (punti[maxi(i - 1, 0)] as Vector3)).normalized()
		var x := (Vector3.BACK if absf(z.y) > 0.7 else Vector3.UP).cross(z).normalized()
		var y := z.cross(x)
		var giro := []
		var fuori := []
		for k in lati + 1:
			var a := TAU * (k - 0.5) / lati
			fuori.append(x * cos(a) + y * sin(a))
			giro.append((punti[i] as Vector3) + (fuori[k] as Vector3) * float(raggi[i]))
		anelli.append(giro)
		raggiera.append(fuori)
	for i in m - 1:
		for k in lati:
			c.quadro(anelli[i + 1][k], anelli[i + 1][k + 1], anelli[i][k + 1], anelli[i][k], strato, PackedVector2Array([Vector2(giri * k / lati, -lungo[i + 1] * 0.25), Vector2(giri * (k + 1) / lati, -lungo[i + 1] * 0.25),
					Vector2(giri * (k + 1) / lati, -lungo[i] * 0.25), Vector2(giri * k / lati, -lungo[i] * 0.25)]))
			if lati > 6:
				_liscia(c, [raggiera[i + 1][k], raggiera[i + 1][k + 1], raggiera[i][k + 1], raggiera[i][k]])


## Un mucchio di neve portata dal vento: basso, storto, la cresta da una parte e la falda lunga dall'altra. Tondo e alto pareva un uovo.
func _mucchio(c: Cantiere, p: Vector3, r: float, h: float) -> void:
	c.tinta = BIANCA
	var seme := caso.randf() * TAU
	var cresta := Vector3(sin(seme), 0, cos(seme)) * r * 0.36
	var giri := [[1.22, -0.10], [1.0, 0.14], [0.74, 0.46], [0.42, 0.82], [0.0, 1.0]]
	var lati := 16
	var punto := func(i: int, k: int) -> Vector3:
		var a := TAU * k / lati
		var storto := 1.0 + 0.17 * sin(a * 2.0 + seme) + 0.11 * sin(a * 3.0 + seme * 2.7) + 0.05 * sin(a * 7.0 + seme)
		var su: float = giri[i][1]
		return p + cresta * smoothstep(0.0, 1.0, su) + Vector3(sin(a), 0, cos(a)) * r * float(giri[i][0]) * storto + Vector3.UP * h * su
	var norma := func(i: int, k: int) -> Vector3:
		if i == 4:
			return Vector3.UP
		var lungo: Vector3 = punto.call(i, k + 1) - punto.call(i, k - 1)
		var alto: Vector3 = punto.call(mini(i + 1, 4), k) - punto.call(maxi(i - 1, 0), k)
		return lungo.cross(alto).normalized() * Vector3(-1, -1, -1) if lungo.cross(alto).y < 0.0 else lungo.cross(alto).normalized()
	for i in 4:
		for k in lati:
			var q: Array = [punto.call(i + 1, k), punto.call(i + 1, k + 1), punto.call(i, k + 1), punto.call(i, k)]
			c.quadro(q[0], q[1], q[2], q[3], K.NEVE, PackedVector2Array(q.map(func(v: Vector3) -> Vector2: return Vector2(v.x, v.z) * 0.25)))
			_liscia(c, [norma.call(i + 1, k), norma.call(i + 1, k + 1), norma.call(i, k + 1), norma.call(i, k)])
	c.tinta = Color.WHITE


## La neve che si è posata su una cosa piana: `o` il mezzo di sotto, `m` larga, alta, profonda.
func _cuscino(c: Cantiere, o: Vector3, m: Vector3) -> void:
	c.tinta = BIANCA
	var liv := [[0.5, 0.5, 0.0], [0.5, 0.5, 0.45], [0.46, 0.40, 0.84], [0.36, 0.22, 1.0]]
	for i in 3:
		var a: Array = liv[i]
		var b: Array = liv[i + 1]
		for k in 4:
			var pari := k % 2 == 0
			var ax: float = m.x * a[0] if pari else m.z * a[1]
			var az: float = m.z * a[1] if pari else m.x * a[0]
			var bx: float = m.x * b[0] if pari else m.z * b[1]
			var bz: float = m.z * b[1] if pari else m.x * b[0]
			var t := Basis(Vector3.UP, k * PI * 0.5)
			var ya: float = m.y * a[2]
			var yb: float = m.y * b[2]
			c.quadro(o + t * Vector3(-bx, yb, bz), o + t * Vector3(bx, yb, bz), o + t * Vector3(ax, ya, az), o + t * Vector3(-ax, ya, az), K.NEVE)
	var s: Array = liv[3]
	c.quadro(o + Vector3(-m.x * s[0], m.y, -m.z * s[1]), o + Vector3(m.x * s[0], m.y, -m.z * s[1]), o + Vector3(m.x * s[0], m.y, m.z * s[1]), o + Vector3(-m.x * s[0], m.y, m.z * s[1]), K.NEVE)
	c.tinta = Color.WHITE


## Il labbro di neve coi ghiaccioli, da `a` a `b` (sinistra e destra di chi guarda), che pende per `alto` metri. Si vede anche da dietro.
func _orlo(c: Cantiere, a: Vector3, b: Vector3, alto := 1.2) -> void:
	var u0 := _corre
	var u1 := u0 + a.distance_to(b) / (2.0 * alto)
	_corre = fposmod(u1 + 0.37, 1.0)
	var g := Vector3(0, -alto, 0)
	c.quadro(a, b, b + g, a + g, K.ORLO, PackedVector2Array([Vector2(u0, 0.006), Vector2(u1, 0.006), Vector2(u1, 0.49), Vector2(u0, 0.49)]))
	c.quadro(b, a, a + g, b + g, K.ORLO, PackedVector2Array([Vector2(u1, 0.006), Vector2(u0, 0.006), Vector2(u0, 0.49), Vector2(u1, 0.49)]))


## La neve ammucchiata contro un muro (che sta a `z`), da x0 a x1: alta attorno ad `alto`, larga quanto lascia l'ostacolo.
func _addosso(c: Cantiere, x0: float, x1: float, z: float, alto: float, largo := 0.5) -> void:
	c.tinta = BIANCA
	var passi := maxi(2, int(absf(x1 - x0) / 0.9))
	var era := alto * caso.randf_range(0.25, 0.9)
	for i in passi:
		var a := lerpf(x0, x1, float(i) / passi)
		var b := lerpf(x0, x1, float(i + 1) / passi)
		var poi := alto * caso.randf_range(0.35, 1.0) if i < passi - 1 else 0.10
		c.quadro(Vector3(a, era, z), Vector3(b, poi, z), Vector3(b, poi * 0.45, z + largo * 0.62), Vector3(a, era * 0.45, z + largo * 0.62), K.NEVE)
		c.quadro(Vector3(a, era * 0.45, z + largo * 0.62), Vector3(b, poi * 0.45, z + largo * 0.62), Vector3(b, -0.05, z + largo), Vector3(a, -0.05, z + largo), K.NEVE)
		era = poi
	c.tinta = Color.WHITE


## Un lumino di carta azzurra.
func _lumino(c: Cantiere, p: Vector3, m := 1.0, acceso := true) -> void:
	c.lanterna_carta(p, CELESTE if acceso else Color(0.40, 0.42, 0.46), m)
	if not acceso:                                          # spento: la carta c'è, la luce no
		for k in range(c._c.size() - 4 * 8 * 6 - 16, c._c.size()):
			if k >= 0:
				c._c[k].a = 0.0


# ------------------------------------------------------------------ le case
## Il tetto di paglia alto come tutta la casa, col colmo lungo z: la coltre di neve in cima, scivolata a metà da una parte più che dall'altra. `buco`: il pezzo che manca alla falda di destra (dato un
## punto lungo il colmo, da quale a quale altezza della salita).
func _tetto(c: Cantiere, x: float, zf: float, zb: float, y0: float, yr: float, neve := [0.42, 0.30], buco := Callable()) -> void:
	var grosso := 0.72 * clampf(x / 4.4, 0.4, 1.0)
	var orlo_su := 0.50 * grosso / 0.72
	var alta := yr - y0 - orlo_su
	var fuori := func(t: float) -> Vector2: return Vector2(x * (1.0 - t), y0 + orlo_su + alta * (t + 0.05 * sin(t * PI)))
	var dentro := func(t: float) -> Vector2: return Vector2((x - grosso) * (1.0 - t), y0 + (yr - grosso * 1.72 - y0) * t)
	var salita := Vector2(x, alta).length()
	var via := Vector2(alta, x).normalized()
	var strisce := maxi(3, int((zf + zb) / 0.95)) * (3 if buco.is_valid() else 1)          # dov'è sfondato, a ciuffi stretti: a riquadri larghi l'orlo del buco era una scala
	c.grande = true
	for s: float in [-1.0, 1.0]:
		var falda := func(a: Vector2, b: Vector2, z0: float, z1: float, strato: int, va: float, vb: float, largo: float, rovescio := false) -> void:
			var p := z1 if (s > 0.0) != rovescio else z0
			var q := z0 if (s > 0.0) != rovescio else z1
			c.quadro(Vector3(s * a.x, a.y, p), Vector3(s * a.x, a.y, q), Vector3(s * b.x, b.y, q), Vector3(s * b.x, b.y, p), strato, PackedVector2Array([Vector2(p / largo, va), Vector2(q / largo, va), Vector2(q / largo, vb), Vector2(p / largo, vb)]))
		var manca := func(z: float) -> Vector2: return buco.call(z) if s > 0.0 and buco.is_valid() else Vector2(1.0, 1.0)
		for i in strisce:
			var z0 := lerpf(-zb, zf, float(i) / strisce)
			var z1 := lerpf(-zb, zf, float(i + 1) / strisce)
			var m: Vector2 = manca.call((z0 + z1) * 0.5)
			c.tinta = Color.WHITE * c.caso.randf_range(0.90, 1.08)
			c.tinta.a = 1.0
			for tratto: Vector2 in [Vector2(0.0, m.x), Vector2(m.y, 1.0)]:
				if tratto.y - tratto.x < 0.02:
					continue
				var passi := maxi(1, ceili((tratto.y - tratto.x) * 5.0))
				for j in passi:
					var ta := lerpf(tratto.x, tratto.y, float(j) / passi)
					var tb := lerpf(tratto.x, tratto.y, float(j + 1) / passi)
					falda.call(fuori.call(tb), fuori.call(ta), z0, z1, K.PAGLIONE, (1.0 - tb) * salita * 0.25, (1.0 - ta) * salita * 0.25, 4.0)
					if ta < 0.02:
						c.ombra(1.0, 1.0, 0.72, 0.72)
				# il rovescio, coi fili della paglia: di sotto è nero di fumo
				falda.call(dentro.call(tratto.y), dentro.call(tratto.x), z0, z1, K.PAGLIONE, 0.0, (tratto.y - tratto.x) * salita * 0.25, 4.0, true)
				c.ombra(0.30, 0.30, 0.46, 0.46)
				if tratto.x < 0.01:                      # la gronda, tagliata netta
					falda.call(fuori.call(0.0), dentro.call(0.0), z0, z1, K.PAGLIONE, 0.0, 0.10, 4.0)
					c.ombra(0.75, 0.75, 0.42, 0.42)
			if m.y - m.x > 0.02:                             # gli orli del buco
				falda.call(dentro.call(m.x), fuori.call(m.x), z0, z1, K.PAGLIONE, 0.0, 0.10, 4.0)
				c.ombra(0.4, 0.4, 0.7, 0.7)
				falda.call(fuori.call(m.y), dentro.call(m.y), z0, z1, K.PAGLIONE, 0.0, 0.10, 4.0)
				c.ombra(0.7, 0.7, 0.4, 0.4)
			if i > 0 and buco.is_valid() and s > 0.0:
				var era: Vector2 = manca.call(z0 - (z1 - z0) * 0.5)
				for q: Vector2 in [Vector2(minf(era.x, m.x), maxf(era.x, m.x)), Vector2(minf(era.y, m.y), maxf(era.y, m.y))]:
					if q.y - q.x > 0.01:
						var g := [fuori.call(q.y), fuori.call(q.x), dentro.call(q.x), dentro.call(q.y)]
						var uv := PackedVector2Array([Vector2(q.y, 0), Vector2(q.x, 0), Vector2(q.x, 0.17), Vector2(q.y, 0.17)])
						c.quadro(Vector3(g[0].x, g[0].y, z0), Vector3(g[1].x, g[1].y, z0), Vector3(g[2].x, g[2].y, z0), Vector3(g[3].x, g[3].y, z0), K.PAGLIONE, uv)
						c.ombra(0.7, 0.7, 0.4, 0.4)
						c.quadro(Vector3(g[1].x, g[1].y, z0), Vector3(g[0].x, g[0].y, z0), Vector3(g[3].x, g[3].y, z0), Vector3(g[2].x, g[2].y, z0), K.PAGLIONE, PackedVector2Array([uv[1], uv[0], uv[3], uv[2]]))
						c.ombra(0.7, 0.7, 0.4, 0.4)
		c.tinta = Color.WHITE
		# la coltre: grossa in cima, si assottiglia dove è scivolata; l'ultimo metro è mangiato a morsi
		var tb: float = neve[0 if s < 0.0 else 1]
		var spessa := 0.62 * grosso / 0.72
		var su := []
		for t: float in [tb, tb + 0.05, tb + 0.13, lerpf(tb + 0.13, 1.0, 0.5), 1.0]:
			su.append([t, (fuori.call(t) as Vector2) + via * lerpf(0.10, spessa, smoothstep(tb, tb + 0.12, t))])
		su.append([1.0, Vector2(0.0, yr + spessa * 1.05)])
		c.tinta = BIANCA
		var pezzi := strisce
		for i in pezzi:
			var z0 := lerpf(-zb - 0.10, zf + 0.10, float(i) / pezzi)
			var z1 := lerpf(-zb - 0.10, zf + 0.10, float(i + 1) / pezzi)
			var m: Vector2 = manca.call((z0 + z1) * 0.5)
			for j in su.size() - 1:
				if m.y - m.x > 0.02 and su[j][0] < m.y and su[j + 1][0] > m.x:
					continue
				falda.call(su[j + 1][1], su[j][1], z0, z1, K.NEVE, -(su[j + 1][0] as float) * salita * 0.25, -(su[j][0] as float) * salita * 0.25, 4.0)
			var sotto := maxf(0.02, tb - 1.7 / salita)
			if m.y - m.x < 0.02 or m.x > tb:
				falda.call((fuori.call(tb + 0.01) as Vector2) + via * 0.13, (fuori.call(sotto) as Vector2) + via * 0.07, z0, z1, K.ORLO, 0.52, 0.99, 3.4)
		for zz: Array in [[zf + 0.10, 1.0], [-zb - 0.10, -1.0]]:          # il taglio della coltre sulle due facciate
			for j in su.size() - 1:
				var a: Vector2 = su[j + 1][1]
				var b: Vector2 = su[j][1]
				var e: Vector2 = fuori.call(su[j][0])
				var d: Vector2 = fuori.call(su[j + 1][0])
				var f := [Vector3(s * a.x, a.y, zz[0]), Vector3(s * b.x, b.y, zz[0]), Vector3(s * e.x, e.y, zz[0]), Vector3(s * d.x, d.y, zz[0])]
				if (s > 0.0) == (float(zz[1]) > 0.0):
					c.quadro(f[0], f[1], f[2], f[3], K.NEVE)
				else:
					c.quadro(f[1], f[0], f[3], f[2], K.NEVE)
				c.ombra(1.0, 1.0, 0.86, 0.86)
		c.tinta = Color.WHITE
		# i ghiaccioli alla gronda
		var g: Vector2 = fuori.call(0.0)
		var alto := 1.15 * grosso / 0.72
		if s > 0.0:
			_orlo(c, Vector3(g.x + 0.04, g.y + 0.14, zf), Vector3(g.x + 0.04, g.y + 0.14, -zb), alto)
		else:
			_orlo(c, Vector3(-g.x - 0.04, g.y + 0.14, -zb), Vector3(-g.x - 0.04, g.y + 0.14, zf), alto)
	# il taglio della paglia sulle due facciate
	for k in 2:
		var z := zf if k == 0 else zb
		var t := Basis(Vector3.UP, k * PI)
		for s: float in [-1.0, 1.0]:
			for j in 6:
				var ta := j / 6.0
				var tb := (j + 1) / 6.0
				if s > 0.0 and buco.is_valid() and k == 0:
					var m: Vector2 = buco.call(zf - 0.1)
					if tb > m.x and ta < m.y:
						continue
				var f: Array = [fuori.call(tb), fuori.call(ta), dentro.call(ta), dentro.call(tb)]
				var v := [0.27, 0.27, 0.42, 0.42]
				var u := [tb * salita * 0.25, ta * salita * 0.25, ta * salita * 0.25, tb * salita * 0.25]
				var ordine := [0, 1, 2, 3] if s > 0.0 else [1, 0, 3, 2]
				var p := []
				var uv := PackedVector2Array()
				for q: int in ordine:
					p.append(t * Vector3(s * f[q].x, f[q].y, z))
					uv.append(Vector2(u[q], v[q]))
				c.quadro(p[0], p[1], p[2], p[3], K.PAGLIONE, uv)
				c.ombra(0.95, 0.95, 0.60, 0.60)
	# i due legni che si incrociano in cima alle facciate, e quelli che tengono ferma la paglia
	var m := x / 4.4
	for z: float in [zf - 0.28, -zb + 0.28]:
		for s: float in [-1.0, 1.0]:
			c.trave(Vector3(-s * 1.15 * m, yr - 1.15 * m * alta / x + 0.2, z + s * 0.10), Vector3(s * 1.05 * m, yr + 1.05 * m * alta / x + 0.2, z + s * 0.10), 0.20 * m, 0.30 * m, K.TRAVE)
			_cuscino(c, Vector3(s * 1.05 * m, yr + 1.05 * m * alta / x + 0.26, z + s * 0.10), Vector3(0.42, 0.26, 0.40) * m)
	var legni := maxi(2, int((zf + zb) / 1.9))
	for i in legni:
		var z := lerpf(-zb + 1.1 * m, zf - 1.1 * m, float(i) / (legni - 1))
		for s: float in [-1.0, 1.0]:
			c.palo(Vector3(-s * 0.7 * m, yr - 0.1, z + s * 0.09), Vector3(s * 0.62 * m, yr + 1.15 * m, z + s * 0.09), 0.085 * m, 0.075 * m, K.CORTECCIA, 6, -1, true)
	c.grande = false


## Una facciata sotto il tetto: le assi, e le finestrelle di carta in piramide. `accesa` falso: le carte sono buie.
func _frontone(c: Cantiere, z: float, xi: float, y0: float, yi: float, accesa := true, rotto := false) -> void:
	var largo := func(y: float) -> float: return xi * (1.0 - (y - y0) / (yi - y0))
	var su := func(x: float) -> float: return y0 + (yi - y0) * (1.0 - absf(x) / xi)
	var base := y0 + 0.10
	var assi := 24 if rotto else 8
	for i in assi:
		var a := lerpf(-xi, xi, float(i) / assi)
		var b := lerpf(-xi, xi, float(i + 1) / assi)
		var ya: float = su.call(a) + 0.1
		var yb: float = su.call(b) + 0.1
		if rotto and a > 0.35:                               # le assi strappate, una più corta dell'altra
			ya = minf(ya, 4.1 + 1.7 * absf(sin(i * 2.3)) - 0.35 * a)
			yb = minf(yb, ya + 0.35 * sin(i * 5.1))
			c.quadro(Vector3(b, maxf(yb, base), z - 0.06), Vector3(a, maxf(ya, base), z - 0.06), Vector3(a, base, z - 0.06), Vector3(b, base, z - 0.06), K.ASSI)
			c.ombra(0.5, 0.5, 0.5, 0.5)
		c.quadro(Vector3(a, maxf(ya, base), z), Vector3(b, maxf(yb, base), z), Vector3(b, base, z), Vector3(a, base, z), K.ASSI)
		c.ombra(0.35, 0.35, 0.9, 0.9)
	var era := c.tinta
	if not accesa:
		c.tinta = Color(0.24, 0.28, 0.36, 0.0)
	for r in 3:
		var y: float = 3.42 + 2.0 * r
		var q := int(2.0 * float(largo.call(y + 1.66)))
		c.trave(Vector3(-largo.call(y) - 0.2, y, z + 0.05), Vector3((0.9 if r > 0 else 2.0) if rotto else largo.call(y) + 0.2, y + (0.14 if rotto else 0.0), z + 0.05), 0.20, 0.22)
		if q < 1:
			break
		if rotto:                                            # di finestre ne restano due
			if r == 0:
				c.quadretto(-1.75, y, 0.25, y + 2.0, z + 0.05, K.GRATICCI, Rect2(0.25, 0.5, 0.5, 0.5))
			continue
		c.quadretto(-q * 0.5, y, q * 0.5, y + 2.0, z + 0.05, K.GRATICCI, Rect2(0.25 * (c.caso.randi() % 4), 0.5 * (r % 2), 0.25 * q, 0.5))
	c.tinta = era


## Una casa di montagna. La facciata guarda la piazza (+z); al pianterreno il portico rientra, e lì si vede chi ci abita.
func _casa(i: int, q: Dictionary) -> void:
	var w := float(q.w) * 0.5
	var d := float(q.d) * 0.5
	var c := apri(float(q.x), float(q.z), float(q.rot))
	var rotta := i == ROTTA
	var x := w + 1.15
	var y0 := 2.78
	var yr := y0 + x * 1.62
	var xi := x - 0.72
	var zp := d - 1.32                                      # il muro in fondo al portico
	c.scatola(Vector3(0, 0.15, 0), Vector3(w * 2.0 + 0.30, 0.34, d * 2.0 + 0.30), K.GRANITO, "s", Vector2.ZERO, K.ASSI)
	for s: float in [-1.0, 1.0]:
		c.qui(Vector3(s * (w - 0.25), 0, 0), s * PI * 0.5)
		c.scatola(Vector3(0, 0.62, 0.02), Vector3(d * 2.0 - 0.1, 0.66, 0.24), K.GRANITO, "sd")
		c.muro(-d + 0.13, 0.9, d - 0.13, 3.75, 0.0, K.ASSI, 0.8, 0.4)
		for k in 3:
			c.trave(Vector3((k - 1) * (d - 0.2), 0.3, 0.05), Vector3((k - 1) * (d - 0.2), 3.6, 0.05), 0.24, 0.24)
		if not rotta:
			c.finestra(-(d - 0.2) * 0.5 * s, 1.35, 1.1, 1.0, 0.03, (i + int(s)) % 3 != 0)
	c.qui(Vector3(0, 0, -d + 0.15), PI)
	c.scatola(Vector3(0, 0.62, 0.02), Vector3(w * 2.0 - 0.3, 0.66, 0.24), K.GRANITO, "sd")
	c.muro(-w + 0.25, 0.9, w - 0.25, 3.0, 0.0, K.ASSI, 0.8, 0.5)
	if not rotta:
		c.finestra(0.0, 1.35, 1.4, 1.0, 0.03, i % 2 == 0)
	_addosso(c, -w + 0.3, w - 0.3, 0.14, 1.15, 0.42)
	for k in 2:
		c.qui(Vector3.ZERO, k * PI)
		_frontone(c, d - 0.12, xi, y0, yr - 1.24, not rotta, rotta and k == 0)
	c.qui()
	# il portico: soffitto, trave, pali, il muro in fondo
	c.quadro(Vector3(-w + 0.25, 2.84, d - 0.12), Vector3(w - 0.25, 2.84, d - 0.12), Vector3(w - 0.25, 2.84, zp), Vector3(-w + 0.25, 2.84, zp), K.ASSI)
	c.ombra(0.7, 0.7, 0.45, 0.45)
	c.muro(-w + 0.25, 0.32, w - 0.25, 2.84, zp, K.TELAIO if i % 2 == 0 else K.ASSI, 0.7, 0.5)
	c.trave(Vector3(-w - 0.10, 2.92, d - 0.12), Vector3(w + 0.10, 2.92, d - 0.12), 0.30, 0.34)
	for s: float in [-1.0, 1.0]:
		c.trave(Vector3(s * (w - 0.25), 0.3, d - 0.14), Vector3(s * (w - 0.25), 2.9, d - 0.14), 0.28, 0.28)
		c.qui(Vector3(s * (w - 0.26), 0, zp + 0.6), -s * PI * 0.5)       # dentro il portico, i fianchi
		c.muro(-0.62, 0.32, 0.62, 2.84, 0.0, K.ASSI, 0.7, 0.5)
		c.qui()
	# la pensilina sopra il portico, carica di neve
	c.quadro(Vector3(w + 0.15, 3.16, d - 0.05), Vector3(-w - 0.15, 3.16, d - 0.05), Vector3(-w - 0.25, 2.98, d + 0.72), Vector3(w + 0.25, 2.98, d + 0.72), K.ASSI)
	c.ombra(0.4, 0.4, 0.7, 0.7)
	c.tinta = BIANCA
	c.quadro(Vector3(-w - 0.15, 3.66, d - 0.10), Vector3(w + 0.15, 3.66, d - 0.10), Vector3(w + 0.25, 3.30, d + 0.62), Vector3(-w - 0.25, 3.30, d + 0.62), K.NEVE)
	c.quadro(Vector3(-w - 0.25, 3.30, d + 0.62), Vector3(w + 0.25, 3.30, d + 0.62), Vector3(w + 0.25, 3.02, d + 0.74), Vector3(-w - 0.25, 3.02, d + 0.74), K.NEVE)
	c.tinta = Color.WHITE
	for s: float in [-1.0, 1.0]:
		c.trave(Vector3(s * w * 0.72, 2.45, d - 0.05), Vector3(s * w * 0.72, 3.0, d + 0.62), 0.13, 0.15)
		var f := [Vector3(s * (w + 0.18), 3.66, d - 0.10), Vector3(s * (w + 0.25), 3.30, d + 0.62), Vector3(s * (w + 0.25), 2.98, d + 0.74), Vector3(s * (w + 0.18), 3.10, d - 0.10)]
		if s < 0.0:
			c.quadro(f[0], f[1], f[2], f[3], K.NEVE)
		else:
			c.quadro(f[1], f[0], f[3], f[2], K.NEVE)
	_orlo(c, Vector3(-w - 0.25, 3.10, d + 0.76), Vector3(w + 0.25, 3.10, d + 0.76), 0.92)
	for s: float in [-1.0, 1.0]:
		c.qui(Vector3(s * (w - 0.12), 0, 0), s * PI * 0.5)
		_addosso(c, -d + 0.3, d - 0.4, 0.0, 1.0, 0.46)
	c.qui()
	if rotta:
		_sfondata(c, w, d, x, y0, yr, zp)
	else:
		_tetto(c, x, d + 0.95, d + 0.70, y0, yr, [[0.46, 0.30], [0.28, 0.50], [0.38, 0.22], [0.20, 0.44], [0.50, 0.34]][i])
	match i:
		0:
			_pescatore(c, w, d, zp)
		1:
			_bagno(c, w, d, zp)
		2:
			_locanda(c, w, d, zp)
		3:
			_granaio(c, w, d, zp)
		4:
			_lanternaio(c, w, d, zp)
	_capi.append(c.casa * Vector3(0, yr + 0.75, d + 0.6))
	Luoghi._posatoio(n, c.casa * Vector3(0, yr + 0.95, 0))


## La luce del portico: calda dove c'è gente.
func _luce(c: Cantiere, p: Vector3, energia := 2.6, raggio := 8.5, colore := CALDA) -> void:
	c.lumi.append([c._t * p, energia, raggio, colore])


## Una tenda da porta, tagliata a teli.
func _tenda(c: Cantiere, x0: float, x1: float, y: float, h: float, z: float, teli: int, colore: Color) -> void:
	c.palo(Vector3(x0 - 0.1, y, z), Vector3(x1 + 0.1, y, z), 0.035, 0.035, K.TRAVE, 5)
	c.tinta = colore
	for i in teli:
		var a := lerpf(x0, x1, float(i) / teli) + 0.02
		var b := lerpf(x0, x1, float(i + 1) / teli) - 0.02
		for j in 3:
			var t0 := j / 3.0
			var t1 := (j + 1) / 3.0
			for r in 2:
				var p := a if r == 0 else b
				var q := b if r == 0 else a
				c.quadro(Vector3(p, y - h * t0, z - 0.008 * r), Vector3(q, y - h * t0, z - 0.008 * r), Vector3(q, y - h * t1, z - 0.008 * r), Vector3(p, y - h * t1, z - 0.008 * r), K.TENDONE)
				c.appeso(h * t0 * 0.7, h * t0 * 0.7, h * t1 * 0.7, h * t1 * 0.7)
	c.tinta = Color.WHITE


## La prima, a sinistra di chi entra: chi pesca sotto il ghiaccio. I pesci a seccare, le racchette da neve, gli arpioni, la slitta ritta contro il muro.
func _pescatore(c: Cantiere, w: float, d: float, zp: float) -> void:
	c.uscio(-1.35, 0.34, 1.35, 2.05, zp, 2, 0.24)
	c.finestra(1.35, 1.15, 1.7, 1.15, zp)
	c.lanterna_carta(Vector3(-0.05, 2.78, d - 0.55), Color(1.0, 0.72, 0.42), 1.15)
	_luce(c, Vector3(-0.05, 2.0, d - 0.2))
	c.palo(Vector3(-w + 0.4, 2.62, d - 0.02), Vector3(w - 0.4, 2.62, d - 0.02), 0.03, 0.03, K.CORDA, 5)
	for k in 8:                                              # i pesci a seccare, a testa in giù
		var x := lerpf(0.62, w - 0.62, k / 7.0)
		var m := 0.72 + 0.16 * ((k * 5) % 3)
		var y := 2.58
		c.tinta = Color(0.70, 0.80, 0.92)
		for s: float in [-1.0, 1.0]:
			c.trave(Vector3(x + s * 0.075 * m, y, d - 0.02), Vector3(x, y - 0.13 * m, d - 0.02), 0.055 * m, 0.015, K.OSSO)
		c.palo(Vector3(x, y - 0.12 * m, d - 0.02), Vector3(x, y - 0.38 * m, d - 0.02), 0.018, 0.072 * m, K.OSSO, 6)
		c.palo(Vector3(x, y - 0.38 * m, d - 0.02), Vector3(x, y - 0.62 * m, d - 0.02), 0.072 * m, 0.060 * m, K.OSSO, 6)
		c.palo(Vector3(x, y - 0.62 * m, d - 0.02), Vector3(x, y - 0.78 * m, d - 0.02), 0.060 * m, 0.008, K.OSSO, 6)
		c.tinta = Color.WHITE
	for s: float in [-1.0, 1.0]:                           # le racchette da neve, appese in croce sulla facciata
		var o := Vector3(s * 0.32 - w + 1.0, 1.75, d + 0.02)
		c.qui(o, 0.0, Vector3(0, 0, s * 0.45))
		for k in 10:
			var a := TAU * k / 10.0
			var b := TAU * (k + 1) / 10.0
			c.palo(Vector3(sin(a) * 0.19, cos(a) * 0.42, 0), Vector3(sin(b) * 0.19, cos(b) * 0.42, 0), 0.022, 0.022, K.TRAVE, 5)
		for k in 3:
			c.trave(Vector3(-0.17, -0.18 + k * 0.18, 0), Vector3(0.17, -0.18 + k * 0.18, 0), 0.02, 0.02, K.CORDA)
		c.trave(Vector3(0, -0.40, 0), Vector3(0, 0.40, 0), 0.02, 0.02, K.CORDA)
		c.qui()
	for k in 3:
		c.palo(Vector3(w - 0.55 - k * 0.16, 0.34, d - 0.42), Vector3(w - 0.75 - k * 0.10, 2.5, zp + 0.10), 0.024, 0.024, K.TRAVE, 5)
		c.trave(Vector3(w - 0.75 - k * 0.10, 2.48, zp + 0.10), Vector3(w - 0.755 - k * 0.10, 2.80, zp + 0.09), 0.09, 0.02, K.FERRO)
	c.botte(Vector3(0.18, 0.34, zp + 0.42), 0.30, 0.72)
	c.qui(Vector3(-w + 0.02, 0, 0.4), -PI * 0.5)              # la slitta
	for s: float in [-1.0, 1.0]:
		c.curva([Vector3(s * 0.34, 0.1, 0.16), Vector3(s * 0.34, 1.6, 0.10), Vector3(s * 0.34, 2.15, 0.16), Vector3(s * 0.34, 2.32, 0.34)], [0.05, 0.05, 0.045, 0.03], K.TRAVE, 5)
	for k in 6:
		c.trave(Vector3(-0.44, 0.35 + k * 0.28, 0.20), Vector3(0.44, 0.35 + k * 0.28, 0.20), 0.05, 0.18, K.TRAVE)
	c.qui()


## La seconda: il bagno caldo del paese. La tinozza fuma nel portico, e chi passa si scalda le mani.
func _bagno(c: Cantiere, w: float, d: float, zp: float) -> void:
	c.uscio(1.55, 0.34, 1.25, 2.05, zp, 2, 0.22)
	c.finestra(-1.2, 1.55, 1.7, 0.95, zp)
	var o := Vector3(-1.15, 0.32, d - 0.72)
	_tornito(c, o, [Vector2(0.52, 0.0), Vector2(0.60, 0.86), Vector2(0.60, 0.92)], 12, K.RITTE, 3.0, 0.0, false)
	for y: float in [0.16, 0.66]:
		c.prisma(o, 0.555 + y * 0.09, 0.560 + y * 0.09, y, y + 0.07, K.BRONZO, 12)
	c.prisma(o, 0.60, 0.53, 0.92, 0.925, K.RITTE, 12, 0.0, K.ACQUA)
	c.scatola(o + Vector3(0.95, 0.18, 0.10), Vector3(0.55, 0.36, 0.42), K.RITTE, "s")
	c.botte(o + Vector3(-0.92, 0.0, 0.15), 0.22, 0.42)
	_tenda(c, 0.25, w - 0.45, 2.72, 0.95, d - 0.02, 4, Color(0.42, 0.55, 1.0))
	c.lanterna_carta(Vector3(-w + 0.75, 2.78, d - 0.35), ROSSA, 1.35)
	c.lanterna_carta(Vector3(0.02, 2.78, d - 0.35), ROSSA, 1.35)
	_luce(c, Vector3(-1.0, 2.0, d - 0.2), 2.6, 8.5, Color(1.0, 0.60, 0.34))
	c.qui(Vector3(w - 0.12, 0, 0.1), PI * 0.5)
	c.legna(-0.5, 2.4, 1.5, -0.10, 0.54)
	_cuscino(c, Vector3(-0.5, 1.5, 0.17), Vector3(2.7, 0.24, 0.62))
	c.qui()
	_vapore(c, o + Vector3(0, 0.95, 0))


## La terza, la più grande: ci si beve e ci si conta la sera. Il paiolo sul fuoco, le botti, la lanterna rossa grossa come un uomo.
func _locanda(c: Cantiere, w: float, d: float, zp: float) -> void:
	c.uscio(-2.3, 0.34, 1.5, 2.1, zp, 3, 0.26)
	c.finestra(0.3, 1.2, 2.0, 1.15, zp)
	c.prisma(Vector3(0.55, 0.30, d - 0.66), 0.52, 0.46, 0.0, 0.26, K.GRANITO, 9, 0.0, K.BRACE)
	c.vampa = Color(1.0, 0.70, 0.40, 0.0)
	c.fiamma(Vector3(0.55, 0.50, d - 0.66), 0.85, 0.0)
	c.catena(Vector3(0.55, 2.8, d - 0.66), Vector3(0.55, 1.62, d - 0.66), 0.14)
	_tornito(c, Vector3(0.55, 1.12, d - 0.66), [Vector2(0.10, 0.0), Vector2(0.26, 0.05), Vector2(0.33, 0.20), Vector2(0.29, 0.38), Vector2(0.33, 0.42)], 10, K.FERRO, 1.0)
	c.curva([Vector3(0.27, 1.5, d - 0.66), Vector3(0.40, 1.68, d - 0.66), Vector3(0.70, 1.68, d - 0.66), Vector3(0.83, 1.5, d - 0.66)], [0.018, 0.018, 0.018, 0.018], K.FERRO, 5, 2)
	_luce(c, Vector3(0.55, 1.4, d + 0.1), 3.0, 9.5, Color(1.0, 0.60, 0.32))
	for k in 3:
		c.botte([Vector3(2.45, 0.34, zp + 0.52), Vector3(3.22, 0.34, zp + 0.50), Vector3(2.85, 1.30, zp + 0.48)][k], 0.40, 0.92, false, k * 0.7)
	for s: float in [-1.0, 1.0]:                           # le due panche
		c.scatola(Vector3(0.55 + s * 1.05, 0.62, d - 0.62), Vector3(0.36, 0.08, 1.0), K.TRAVE, "")
	_tenda(c, -w + 0.55, -1.35, 2.72, 0.80, d - 0.02, 3, Color(0.95, 0.30, 0.22))
	c.lanterna_carta(Vector3(1.85, 2.96, d + 0.34), ROSSA, 1.85)
	c.qui(Vector3(w - 0.12, 0, 0), PI * 0.5)
	c.legna(0.3, 3.0, 1.7, -0.10, 0.54)
	_cuscino(c, Vector3(0.3, 1.7, 0.17), Vector3(3.3, 0.28, 0.62))
	c.qui()


## La quarta: il granaio di tutti. Le balle di riso, la porta con la catena, i cachi a seccare in lunghe file.
func _granaio(c: Cantiere, w: float, d: float, zp: float) -> void:
	c.uscio(-0.2, 0.34, 2.1, 2.2, zp, 4, 0.28)
	c.catena(Vector3(-1.2, 1.55, zp + 0.18), Vector3(0.8, 1.55, zp + 0.18), 0.18, 0.18)
	c.scatola(Vector3(-0.2, 1.30, zp + 0.22), Vector3(0.30, 0.34, 0.12), K.FERRO, "")
	for k in 6:
		var riga: int = [0, 0, 0, 1, 1, 2][k]
		var x: float = 2.38 + [-0.52, 0.0, 0.52, -0.26, 0.26, 0.0][k]
		var y: float = 0.60 + riga * 0.46
		c.tinta = Color(1.0, 0.94, 0.78)
		c.palo(Vector3(x, y, zp + 0.10), Vector3(x, y, d - 0.36), 0.25, 0.25, K.PAGLIONE, 10)
		c.palo(Vector3(x, y, d - 0.36), Vector3(x, y, d - 0.28), 0.25, 0.19, K.CORDA, 10)
		c.palo(Vector3(x, y, d - 0.28), Vector3(x, y, d - 0.27), 0.19, 0.02, K.PAGLIA, 10)
		for t: float in [0.18, 0.5, 0.82]:
			c.palo(Vector3(x, y, lerpf(zp + 0.10, d - 0.36, t) - 0.025), Vector3(x, y, lerpf(zp + 0.10, d - 0.36, t) + 0.025), 0.272, 0.272, K.CORDA, 10)
		c.tinta = Color.WHITE
	for k in 12:                                             # i cachi
		var x := lerpf(-w + 0.55, w - 0.55, k / 11.0)
		var quanti := 5 + (k * 7) % 4
		c.palo(Vector3(x, 2.80, d - 0.02), Vector3(x, 2.74 - quanti * 0.17, d - 0.02), 0.008, 0.008, K.CORDA, 4)
		c.tinta = Color(1.0, 0.46, 0.13)
		for j in quanti:
			c.prisma(Vector3(x, 2.62 - j * 0.17, d - 0.02), 0.045, 0.072, 0.0, 0.06, K.OSSO, 6, 0.0, -1, true)
			c.prisma(Vector3(x, 2.62 - j * 0.17, d - 0.02), 0.072, 0.030, 0.06, 0.11, K.OSSO, 6, 0.0, K.OSSO)
		c.tinta = Color.WHITE
	c.lanterna_carta(Vector3(-w + 0.8, 2.78, d - 0.55), Color(1.0, 0.72, 0.42), 1.15)
	_luce(c, Vector3(0.9, 1.9, d + 0.1), 2.8)
	for k in 2:
		c.trave(Vector3(-w + 0.42 + k * 0.40, 0.34, d - 0.30), Vector3(-w + 0.42 + k * 0.40, 2.7, zp + 0.10), 0.07, 0.09)
	for k in 7:
		var t := (k + 0.7) / 7.6
		c.trave(Vector3(-w + 0.40, lerpf(0.34, 2.7, t), lerpf(d - 0.30, zp + 0.10, t)), Vector3(-w + 0.84, lerpf(0.34, 2.7, t), lerpf(d - 0.30, zp + 0.10, t)), 0.06, 0.06)


## La quinta: chi fa i lumini. Gli scaffali pieni, quelli finiti già accesi: è l'unico portico azzurro.
func _lanternaio(c: Cantiere, w: float, d: float, zp: float) -> void:
	c.uscio(1.35, 0.34, 1.25, 2.05, zp, 2, 0.22)
	for r in 3:
		c.scatola(Vector3(-1.05, 0.72 + r * 0.72, zp + 0.24), Vector3(2.5, 0.06, 0.46), K.TRAVE, "")
		for k in 4:
			var p := Vector3(-2.05 + k * 0.66 + 0.10 * (r % 2), 0.72 + r * 0.72 + 0.72, zp + 0.24)
			_lumino(c, p, 0.74, (k + r * 2) % 5 != 3)
	for x: float in [-2.36, 0.26]:
		c.trave(Vector3(x, 0.34, zp + 0.24), Vector3(x, 2.8, zp + 0.24), 0.10, 0.42)
	for k in 4:
		_lumino(c, Vector3(-w + 0.7 + k * (w * 2.0 - 1.4) / 3.0, 2.80, d - 0.10), 1.0)
	_luce(c, Vector3(-0.5, 1.9, d - 0.1), 3.0, 9.0, FREDDA)
	c.botte(Vector3(w - 0.65, 0.34, d - 0.55), 0.26, 0.62)
	for k in 5:                                              # le stecche di bambù per i telai
		c.palo(Vector3(0.45 + k * 0.05, 0.34, d - 0.4), Vector3(0.38 + k * 0.03, 2.4 + 0.1 * (k % 3), zp + 0.10), 0.02, 0.02, K.CANNE, 5, 1 + k)


## La sesta. Il tetto l'ha aperto una mano sola; dentro è buio, la neve entra, e la porta l'hanno inchiodata da fuori.
func _sfondata(c: Cantiere, w: float, d: float, x: float, y0: float, yr: float, zp: float) -> void:
	var buco := func(z: float) -> Vector2:
		var a := (z - 1.75) / 2.85
		if absf(a) >= 1.0:
			return Vector2(1.0, 1.0)
		var m := sqrt(1.0 - a * a)
		var morso := 0.05 * sin(z * 9.0) + 0.035 * sin(z * 23.0 + 1.0)
		return Vector2(0.50 - 0.30 * m + morso + 0.03 * sin(z * 61.0), minf(0.52 + 0.36 * m + morso + 0.04 * sin(z * 47.0), 0.96))
	_tetto(c, x, d + 0.95, d + 0.70, y0, yr, [0.34, 0.62], buco)
	# i correnti spezzati, dentro il buco
	var salita := yr - 1.24 - y0
	for k in 7:
		var z := -0.75 + k * 0.72
		var m: Vector2 = buco.call(z)
		if m.y - m.x < 0.05:
			continue
		var fino: float = m.x + (m.y - m.x) * [0.35, 0.62, 0.20, 0.48, 0.80, 0.30, 0.5][k]
		var a := Vector3((x - 0.80) * (1.0 - m.x + 0.06), y0 + salita * (m.x - 0.06), z)
		var b := Vector3((x - 0.80) * (1.0 - fino) + 0.15 * (k % 3), y0 + salita * fino + 0.2 * (k % 2), z + 0.12 * sin(k * 2.0))
		c.palo(a, b, 0.085, 0.07, K.CORTECCIA, 6)
		c.palo(b, b + (b - a).normalized() * 0.34 + Vector3(0.05, 0.02, 0.04), 0.06, 0.004, K.TRAVE, 5)
		var e := Vector3((x - 0.80) * (1.0 - m.y - 0.02), y0 + salita * (m.y + 0.02), z)
		c.palo(e, e + Vector3(0.42, -0.62, 0.05 * (k % 3)), 0.075, 0.01, K.CORTECCIA, 5)
	# le unghiate: sulla facciata e sulla porta
	c.quadretto(-2.5, 3.2, 1.0, 7.2, d - 0.02, K.ORME, Rect2(0.51, 0.51, 0.48, 0.48))
	c.uscio(-0.4, 0.34, 1.6, 2.1, zp, 0, 0.26)
	c.quadretto(0.85, 0.7, 2.6, 2.7, zp + 0.03, K.ORME, Rect2(0.51, 0.52, 0.48, 0.47))
	for k in 4:
		c.trave(Vector3(-1.45 + 0.1 * k, 0.75 + k * 0.45 + 0.12 * (k % 2), zp + 0.24), Vector3(0.75 - 0.1 * (k % 2), 0.80 + k * 0.45 + 0.16 * ((k + 1) % 2), zp + 0.24), 0.05, 0.20, K.TRAVE)
	for k in 7:
		c.carta(Vector3(-1.30 + k * 0.30, 2.30 - 0.12 * (k % 3), zp + 0.29), 0.20, 0.62 + 0.1 * (k % 2), k)
	# un palo del portico spezzato, la neve che è entrata, il lumino caduto dal suo filo
	c.trave(Vector3(w - 0.9, 0.3, d - 0.5), Vector3(w * 0.25, 1.15, d - 0.2), 0.22, 0.22)
	_mucchio(c, Vector3(w - 1.05, 0.30, zp + 0.72), 0.70, 0.66)
	_mucchio(c, Vector3(w - 1.75, 0.30, zp + 0.52), 0.48, 0.34)
	_mucchio(c, Vector3(-w + 0.9, 0.30, zp + 0.55), 0.55, 0.40)
	_luce(c, Vector3(1.6, 5.6, d - 1.6), 1.8, 7.0, FREDDA)          # quello che entra dal buco è freddo
	_lumino(c, Vector3(-w + 1.55, 0.98, d - 0.35), 0.9, false)
	c.scatola(Vector3(w - 0.1, 4.6, 0.8), Vector3(0.1, 0.1, 0.1), K.TRAVE)


## Il fumo bianco dell'acqua calda (particelle: poche, larghe, lente).
func _vapore(c: Cantiere, p: Vector3) -> void:
	var f := GPUParticles3D.new()
	f.amount = 10
	f.lifetime = 4.2
	f.preprocess = 4.0
	f.visibility_aabb = AABB(Vector3(-2, -1, -2), Vector3(4, 6, 4))
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = 0.35
	m.direction = Vector3(0.1, 1, 0.1)
	m.spread = 12.0
	m.initial_velocity_min = 0.35
	m.initial_velocity_max = 0.65
	m.gravity = Vector3(0.05, 0.05, 0.0)
	m.scale_min = 0.7
	m.scale_max = 1.3
	var cresce := Curve.new()
	cresce.add_point(Vector2(0.0, 0.35))
	cresce.add_point(Vector2(1.0, 1.0))
	var ct := CurveTexture.new()
	ct.curve = cresce
	m.scale_curve = ct
	var g := Gradient.new()
	g.set_color(0, Color(0.80, 0.86, 0.95, 0.0))
	g.add_point(0.18, Color(0.80, 0.86, 0.95, 0.30))
	g.set_color(g.get_point_count() - 1, Color(0.80, 0.86, 0.95, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = g
	m.color_ramp = gt
	f.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2(1.15, 1.15)
	q.material = Equip.mat_fumo()
	f.draw_pass_1 = q
	f.position = c._t * p
	f.visibility_range_end = 70.0
	n.add_child(f)


# ------------------------------------------------------------------ la lanterna di pietra
## Una cappa a sei falde con gli angoli che si alzano: `livelli` [raggio agli angoli, altezza, quanto si alza l'angolo], da sotto a sopra.
func _cappa(c: Cantiere, livelli: Array, strato: int, rovescio := false, gonfia := 0.0) -> void:
	var punto := func(i: int, k: int) -> Vector3:
		var a := TAU * k / 24.0
		var rel := absf(fposmod(a + PI / 6.0, PI / 3.0) - PI / 6.0) / (PI / 6.0)       # 0 a metà lato, 1 sull'angolo
		var v: Array = livelli[i]
		var r: float = float(v[0]) * lerpf(cos(PI / 6.0) / cos(rel * PI / 6.0), 1.0, gonfia * 0.6)
		return Vector3(sin(a) * r, float(v[1]) + float(v[2]) * rel * rel * rel + gonfia * 0.34 * sin(a * 1.0 + 0.8) * (1.0 if i > 0 else 0.5), cos(a) * r)
	var lungo := 0.0
	for i in livelli.size() - 1:
		var piu := absf(float(livelli[i + 1][0]) - float(livelli[i][0])) + absf(float(livelli[i + 1][1]) - float(livelli[i][1])) * 0.5
		for k in 24:
			var a: Vector3 = punto.call(i + 1, k)
			var b: Vector3 = punto.call(i + 1, k + 1)
			var e: Vector3 = punto.call(i, k + 1)
			var f: Vector3 = punto.call(i, k)
			var uv := [Vector2(k * 0.42, -(lungo + piu) * 0.25), Vector2((k + 1) * 0.42, -(lungo + piu) * 0.25), Vector2((k + 1) * 0.42, -lungo * 0.25), Vector2(k * 0.42, -lungo * 0.25)]
			if rovescio:
				c.quadro(b, a, f, e, strato, PackedVector2Array([uv[1], uv[0], uv[3], uv[2]]))
			else:
				c.quadro(a, b, e, f, strato, PackedVector2Array(uv))
		lungo += piu


## La lanterna da neve, quella dei giardini, grande come un campanile: tre gambe curve, la stanza del fuoco, il cappello largo col suo carico. Sotto pende la campana dell'allarme.
func _lanterna() -> void:
	var c := apri(float(l.torre.x), float(l.torre.z))
	c.prisma(Vector3.ZERO, 3.05, 3.0, -2.2, 0.22, K.GRANITO, 12, 0.0, K.NEVE)
	c.prisma(Vector3.ZERO, 2.0, 1.9, 0.2, 0.50, K.GRANITO, 12, 0.0, K.LASTRE)
	for k in 3:
		var a := TAU * (k + 0.5) / 3.0
		var e := Vector3(sin(a), 0, cos(a))
		_tubo(c, [e * 2.45 + Vector3(0, 0.05, 0), e * 2.58 + Vector3(0, 0.75, 0), e * 2.60 + Vector3(0, 1.7, 0), e * 2.42 + Vector3(0, 2.8, 0), e * 2.02 + Vector3(0, 3.9, 0), e * 1.5 + Vector3(0, 5.0, 0)],
				[0.58, 0.46, 0.44, 0.50, 0.66, 0.95], K.GRANITO, 8, 1.0)
		_mucchio(c, e * 2.40 + Vector3(0, 0.12, 0), 0.72, 0.42)
	# la campana dell'allarme, sotto la stanza
	c.catena(Vector3(0, 4.9, 0), Vector3(0, 4.0, 0), 0.2)
	_tornito(c, Vector3(0, 2.35, 0), [Vector2(0.62, 0.0), Vector2(0.60, 0.12), Vector2(0.52, 0.30), Vector2(0.48, 0.95), Vector2(0.36, 1.45), Vector2(0.10, 1.65)], 12, K.BRONZO, 2.0)
	c.prisma(Vector3(0, 2.35, 0), 0.56, 0.50, 0.0, 0.02, K.CARBONE, 12, 0.0, -1, true)
	c.palo(Vector3(0, 2.5, 0), Vector3(0, 1.45, 0.1), 0.03, 0.03, K.CORDA, 5)
	c.palo(Vector3(0, 1.45, 0.1), Vector3(0, 1.05, 0.12), 0.09, 0.03, K.PAGLIA, 6)
	# la scala di chi ci sale
	for s: float in [-1.0, 1.0]:
		c.trave(Vector3(-1.55 + s * 0.26, 0.2, 1.75), Vector3(-1.55 + s * 0.26, 6.3, 2.95), 0.09, 0.11)
	for k in 14:
		var t := (k + 0.7) / 14.5
		c.trave(Vector3(-1.86, lerpf(0.2, 6.3, t), lerpf(1.75, 2.95, t)), Vector3(-1.24, lerpf(0.2, 6.3, t), lerpf(1.75, 2.95, t)), 0.07, 0.07)
	c.grande = true
	# il piatto
	c.prisma(Vector3.ZERO, 2.05, 4.30, 4.55, 5.45, K.GRANITO, 6, 0.0, -1, true)
	c.prisma(Vector3.ZERO, 4.42, 4.42, 5.45, 5.95, K.FREGIO, 6, 6.0, K.NEVE)
	c.prisma(Vector3.ZERO, 4.56, 4.56, 5.86, 6.02, K.GRANITO, 6, 0.0, K.NEVE, true)
	for k in 6:
		c.qui(Vector3.ZERO, k * PI / 3.0)
		var z := 4.56 * cos(PI / 6.0)
		_orlo(c, Vector3(-2.28, 6.10, z + 0.03), Vector3(2.28, 6.10, z + 0.03), 1.25)
		# la ringhiera di lacca
		for y: float in [6.45, 6.95]:
			c.trave(Vector3(-2.18, y, z - 0.24), Vector3(2.18, y, z - 0.24), 0.10, 0.12, K.LACCA)
		for x: float in [-2.18, -0.72, 0.72]:
			c.trave(Vector3(x, 6.0, z - 0.24), Vector3(x, 7.10, z - 0.24), 0.12, 0.12, K.LACCA)
		# la stanza del fuoco: tre lati aperti verso il paese, tre chiusi dalla carta
		var q := 3.30 * cos(PI / 6.0)
		c.scatola(Vector3(0, 6.22, q - 0.15), Vector3(3.3, 0.5, 0.34), K.GRANITO, "")
		c.trave(Vector3(-1.65, 6.0, q - 0.15), Vector3(-1.65, 9.9, q - 0.15), 0.46, 0.46, K.GRANITO)
		if k in [0, 1, 5]:
			c.arco(1.32, 8.10, 1.05, 9.85, q, q - 0.32, K.GRANITO, K.GRANITO, 8)
			for s: float in [-1.0, 1.0]:
				c.scatola(Vector3(s * 1.45, 7.28, q - 0.16), Vector3(0.28, 1.66, 0.32), K.GRANITO, "")
		else:
			c.tinta = Color(CELESTE.r, CELESTE.g, CELESTE.b, 1.0)
			c.quadretto(-1.5, 6.45, 1.5, 9.65, q - 0.10, K.FINESTRA)
			c.quadro(Vector3(1.5, 9.65, q - 0.22), Vector3(-1.5, 9.65, q - 0.22), Vector3(-1.5, 6.45, q - 0.22), Vector3(1.5, 6.45, q - 0.22), K.FINESTRA, PackedVector2Array([Vector2(1, 0), Vector2(0, 0), Vector2(0, 1), Vector2(1, 1)]))
			c.tinta = Color.WHITE
			c.scatola(Vector3(0, 9.74, q - 0.16), Vector3(3.3, 0.3, 0.32), K.GRANITO, "")
	c.qui()
	# il fuoco
	_tornito(c, Vector3(0, 6.02, 0), [Vector2(0.55, 0.0), Vector2(0.95, 0.35), Vector2(1.20, 0.80), Vector2(1.10, 0.82)], 10, K.FERRO, 2.0)
	c.prisma(Vector3(0, 6.02, 0), 1.1, 1.1, 0.70, 0.74, K.GHIACCIO, 10, 0.0, K.GHIACCIO)
	c.fiamma(Vector3(0.0, 6.55, 0.0), 4.2, 0.0)
	c.fiamma(Vector3(-0.85, 6.55, 0.45), 2.7, 0.0)
	c.fiamma(Vector3(0.85, 6.55, 0.35), 3.0, 0.0)
	c.lumi.append([c._t * Vector3(0, 8.2, 4.4), 7.5, 36.0, FREDDA])
	c.lumi.append([c._t * Vector3(0, 3.6, 3.2), 2.4, 11.0, FREDDA])
	# il cappello, e quello che ci ha nevicato sopra
	_cappa(c, [[6.30, 9.42, 0.80], [2.40, 9.80, 0.0]], K.GRANITO, true)
	_cappa(c, [[6.30, 9.42, 0.80], [6.45, 10.02, 0.90]], K.GRANITO)
	_cappa(c, [[6.45, 10.02, 0.90], [5.1, 10.30, 0.40], [3.6, 11.05, 0.1], [2.2, 12.1, 0.0], [1.25, 13.2, 0.0]], K.GRANITO)
	c.tinta = BIANCA
	_cappa(c, [[6.30, 9.98, 0.86], [6.22, 10.52, 0.70], [5.5, 11.02, 0.42], [4.1, 11.72, 0.12], [2.6, 12.65, 0.0], [1.35, 13.55, 0.0], [0.9, 13.70, 0.0]], K.NEVE, false, 0.35)
	c.tinta = Color.WHITE
	for k in 6:
		c.qui(Vector3.ZERO, k * PI / 3.0)
		var z := 6.42 * cos(PI / 6.0)
		for s: float in [-1.0, 1.0]:                          # due tratti a lato: gli angoli si alzano
			var a := Vector3(0, 10.20, z)
			var b := Vector3(s * 3.1, 10.86, z - 0.02)
			if s > 0.0:
				_orlo(c, a, b, 1.75)
			else:
				_orlo(c, b, a, 1.75)
		c.qui(Vector3.ZERO, (k + 0.5) * PI / 3.0)
		# il ricciolo di pietra in punta a ogni angolo, e il lumino che ci pende
		_tubo(c, [Vector3(0, 10.35, 5.7), Vector3(0, 10.75, 6.5), Vector3(0, 11.35, 7.0), Vector3(0, 11.95, 6.95), Vector3(0, 12.15, 6.50), Vector3(0, 11.85, 6.22)], [0.40, 0.36, 0.30, 0.23, 0.17, 0.05], K.GRANITO, 6, 0.6)
		_cuscino(c, Vector3(0, 12.06, 6.72), Vector3(0.44, 0.26, 0.66))
		c.catena(Vector3(0, 10.2, 6.25), Vector3(0, 9.0, 6.25), 0.2)
		_lumino(c, Vector3(0, 9.0, 6.25), 1.9)
		Luoghi._posatoio(n, c._t * Vector3(0, 12.35, 6.7))
	c.qui()
	# in cima: il collo e il gioiello
	_tornito(c, Vector3.ZERO, [Vector2(1.15, 13.2), Vector2(1.35, 13.75), Vector2(0.72, 13.95), Vector2(0.78, 14.15), Vector2(1.34, 14.75), Vector2(1.42, 15.25), Vector2(1.10, 15.95), Vector2(0.52, 16.6), Vector2(0.04, 17.5)], 10, K.GRANITO, 2.0)
	c.tinta = BIANCA
	_tornito(c, Vector3.ZERO, [Vector2(1.46, 15.25), Vector2(1.34, 15.72), Vector2(0.92, 16.35), Vector2(0.40, 17.05), Vector2(0.02, 17.75)], 10, K.NEVE, 1.0, 0.05)
	c.tinta = Color.WHITE
	c.grande = false


# ------------------------------------------------------------------ in piazza
## Una scheggia di ghiaccio, da terra alla punta.
func _scheggia(c: Cantiere, da: Vector3, a: Vector3, r: float) -> void:
	c.tinta = Color.WHITE * caso.randf_range(0.78, 1.06)
	c.tinta.a = 1.0
	_tubo(c, [da, da.lerp(a, 0.16), da.lerp(a, 0.66), a], [r * 0.86, r, r * 0.72, 0.01], K.GHIACCIO, 5, 0.8)
	c.tinta = Color.WHITE


## Il Lume dell'Aurora: una fiamma azzurra dentro una mano di ghiaccio. L'hanno trovata così e l'hanno incatenata, perché resti.
func _lume() -> void:
	var c := apri(0.001, 0.011)
	c.prisma(Vector3.ZERO, 1.28, 1.20, -0.2, 0.34, K.GRANITO, 10, 0.0, K.NEVE)
	for k in 8:
		var a := TAU * k / 8.0 + 0.2
		var e := Vector3(sin(a), 0, cos(a))
		var alta: float = [5.4, 3.5, 4.3, 6.9, 3.2, 5.0, 3.8, 6.1][k]
		var chiude: float = [0.18, 0.30, 0.22, 0.42, 0.34, 0.16, 0.28, 0.36][k]
		if k in [0, 4]:                                       # davanti e dietro si vede la fiamma
			_scheggia(c, e * 0.98 + Vector3(0, 0.1, 0), e * 0.80 + Vector3(0.1, 1.15, 0), 0.26)
			continue
		_scheggia(c, e * 0.88 + Vector3(0, 0.1, 0), e * chiude + Vector3(0, alta, 0), 0.36)
	for k in 5:                                              # quelle piccole, ai piedi
		var a := TAU * k / 5.0 + 0.7
		var e := Vector3(sin(a), 0, cos(a))
		_scheggia(c, e * 1.05 + Vector3(0, 0.15, 0), e * 1.42 + Vector3(0, 0.95 + 0.4 * (k % 2), 0), 0.15)
	c.fiamma(Vector3(0, 0.45, 0), 2.9, 0.0)
	c.fiamma(Vector3(0.05, 1.3, 0.05), 2.4, 0.0)
	c.lumi.append([c._t * Vector3(0, 2.4, 0), 4.6, 19.0, FREDDA])
	# i cerchi di ferro, le catene, le carte
	for g: Array in [[1.55, 1.02], [3.05, 0.76]]:
		for k in 12:
			var a := TAU * k / 12.0
			var b := TAU * (k + 1) / 12.0
			c.trave(Vector3(sin(a) * g[1], g[0], cos(a) * g[1]), Vector3(sin(b) * g[1], g[0], cos(b) * g[1]), 0.08, 0.20, K.FERRO)
			if k % 3 == 0:
				c.prisma(Vector3(sin(a) * g[1], g[0] - 0.09, cos(a) * g[1]), 0.10, 0.10, 0.0, 0.18, K.FERRO, 6, 0.0, K.FERRO, true)
	for k in 6:
		var a := TAU * k / 6.0 + 0.5
		var b := a + 0.7
		c.catena(Vector3(sin(a) * 1.10, 0.36, cos(a) * 1.10), Vector3(sin(b) * 0.82, 3.0, cos(b) * 0.82), 0.20)
		c.carta(Vector3(sin(a) * 1.10, 1.48, cos(a) * 1.10), 0.18, 0.55 + 0.1 * (k % 2), k)
	_cuscino(c, Vector3(0.1, 6.62, -0.55), Vector3(0.36, 0.2, 0.36))


## Il viandante di pietra: mantella, bavaglino rosso, cappello di paglia con la neve sopra. Sulla spalla ha un bastone, e in punta al bastone il lume: sono loro i lampioni.
func _viandante(c: Cantiere, i: int, x: float, z: float) -> void:
	var verso := atan2(-x, 3.0) if absf(x) > 2.0 else 0.0           # guarda il sentiero, un poco verso chi arriva
	c.qui(Vector3(x, _su(x, z), z), verso)
	c.prisma(Vector3.ZERO, 0.42, 0.36, -0.25, 0.20, K.GRANITO, 8, 0.0, K.NEVE)
	_tornito(c, Vector3.ZERO, [Vector2(0.30, 0.18), Vector2(0.33, 0.42), Vector2(0.29, 0.80), Vector2(0.21, 1.10), Vector2(0.10, 1.20)], 9, K.GRANITO, 1.0)
	_tornito(c, Vector3.ZERO, [Vector2(0.09, 1.14), Vector2(0.18, 1.22), Vector2(0.205, 1.36), Vector2(0.17, 1.50), Vector2(0.04, 1.58)], 9, K.PIETRA, 0.5)
	c.tinta = Color(0.10, 0.10, 0.12)                       # gli occhi chiusi, la bocca
	for s: float in [-1.0, 1.0]:
		c.trave(Vector3(s * 0.045, 1.365, 0.195), Vector3(s * 0.115, 1.350, 0.170), 0.012, 0.014, K.TRAVE)
	c.trave(Vector3(-0.025, 1.27, 0.192), Vector3(0.025, 1.27, 0.192), 0.010, 0.010, K.TRAVE)
	c.tinta = Color.WHITE
	for j in 2:                                             # il bavaglino
		var a := Vector3(-0.17 - 0.04 * j, 1.14 - 0.19 * j, 0.215 + 0.075 * j)
		var b := Vector3(-0.21 - 0.01 * j, 1.14 - 0.19 * (j + 1), 0.215 + 0.075 * (j + 1))
		c.quadro(a, Vector3(-a.x, a.y, a.z), Vector3(-b.x, b.y, b.z), b, K.LACCA)
	c.prisma(Vector3(0, 0, 0.27), 0.05, 0.05, 0.72, 0.80, K.OSSO, 6, 0.0, K.OSSO, true)
	# il cappello
	c.prisma(Vector3.ZERO, 0.50, 0.05, 1.42, 1.74, K.PAGLIA, 10, 0.0, -1, false)
	c.prisma(Vector3.ZERO, 0.10, 0.50, 1.40, 1.42, K.PAGLIA, 10)
	c.tinta = BIANCA
	_tornito(c, Vector3.ZERO, [Vector2(0.41, 1.485), Vector2(0.36, 1.60), Vector2(0.22, 1.74), Vector2(0.02, 1.83)], 10, K.NEVE, 1.0, 0.10)
	c.tinta = Color.WHITE
	# il bastone, e il lume
	var s := 1.0 if i % 2 == 0 else -1.0
	c.curva([Vector3(s * 0.30, 0.15, 0.14), Vector3(s * 0.33, 1.3, 0.12), Vector3(s * 0.36, 2.55, 0.16), Vector3(s * 0.30, 3.12, 0.42), Vector3(s * 0.24, 3.10, 0.72)], [0.036, 0.034, 0.030, 0.026, 0.020], K.CORTECCIA, 5, 3)
	_cuscino(c, Vector3(s * 0.31, 3.10, 0.40), Vector3(0.14, 0.10, 0.42))
	c.lanterna_carta(Vector3(s * 0.24, 3.10, 0.70), Color(1.0, 0.70, 0.38), 1.25)
	c.lumi.append([c._t * Vector3(s * 0.24, 2.45, 0.95), 2.7, 10.0, CALDA])
	_mucchio(c, Vector3(-s * 0.35, 0, -0.25), 0.55, 0.26)


## Il cancello: due tronchi, la trave curva, la corda di paglia grossa come una gamba.
func _cancello() -> void:
	var z0 := float(l.cancello.z)
	var m := float(l.cancello.mezzo)
	var c := apri(0.0, z0)
	for s: float in [-1.0, 1.0]:
		var y := _su(s * m, z0) - c.casa.origin.y
		c.prisma(Vector3(s * m, y, 0), 0.62, 0.50, -0.6, 0.36, K.GRANITO, 8, 0.0, K.NEVE)
		_tubo(c, [Vector3(s * m, y, 0), Vector3(s * (m - 0.02), 2.4, 0.03), Vector3(s * (m - 0.12), 4.9, -0.03), Vector3(s * (m - 0.16), 7.5, 0)], [0.43, 0.38, 0.36, 0.31], K.CORTECCIA, 9, 0.7)
		for k in 7:                                          # la corda che stringe il tronco
			c.palo(Vector3(s * m, 1.75 + k * 0.10, 0), Vector3(s * m, 1.84 + k * 0.10, 0), 0.435, 0.435, K.PAGLIA, 9)
		for k in 3:
			c.carta(Vector3(s * m - 0.2 + k * 0.2, 1.72, 0.45), 0.17, 0.62 + 0.1 * (k % 2), k + 3)
		# il lume azzurro in fondo alla trave
		c.catena(Vector3(s * 4.75, 6.0, 0), Vector3(s * 4.75, 5.45, 0), 0.18)
		_lumino(c, Vector3(s * 4.75, 5.45, 0), 2.0)
	c.grande = true
	_tubo(c, [Vector3(-5.5, 6.32, 0), Vector3(-2.0, 6.18, 0), Vector3(2.0, 6.16, 0), Vector3(5.5, 6.30, 0)], [0.27, 0.30, 0.30, 0.26], K.CORTECCIA, 8, 0.6)
	_tubo(c, [Vector3(-6.7, 8.35, 0), Vector3(-5.0, 7.86, 0), Vector3(-2.2, 7.58, 0), Vector3(2.2, 7.58, 0), Vector3(5.0, 7.86, 0), Vector3(6.7, 8.35, 0)], [0.30, 0.38, 0.42, 0.42, 0.38, 0.30], K.CORTECCIA, 9, 0.8)
	for s: float in [-1.0, 1.0]:                           # i tagli in testa ai tronchi
		c.qui(Vector3(s * 6.7, 8.35, 0), s * PI * 0.5)
		c.quadretto(-0.27, -0.27, 0.27, 0.27, 0.02, K.CEPPI, Rect2(0.02, 0.02, 0.13, 0.13))
		c.qui(Vector3(s * 5.5, 6.31, 0), s * PI * 0.5)
		c.quadretto(-0.23, -0.23, 0.23, 0.23, 0.02, K.CEPPI, Rect2(0.02, 0.02, 0.13, 0.13))
	c.qui()
	c.tinta = BIANCA
	_tubo(c, [Vector3(-6.6, 8.60, 0), Vector3(-5.0, 8.24, 0), Vector3(-2.2, 8.00, 0), Vector3(0.4, 8.06, 0), Vector3(2.2, 7.98, 0), Vector3(5.0, 8.22, 0), Vector3(6.6, 8.60, 0)], [0.10, 0.42, 0.44, 0.52, 0.42, 0.44, 0.10], K.NEVE, 8, 1.0)
	_tubo(c, [Vector3(-5.4, 6.52, 0), Vector3(-4.0, 6.46, 0), Vector3(-3.4, 6.42, 0)], [0.08, 0.28, 0.10], K.NEVE, 8, 0.6)
	_tubo(c, [Vector3(3.4, 6.40, 0), Vector3(4.2, 6.44, 0), Vector3(5.4, 6.50, 0)], [0.10, 0.30, 0.08], K.NEVE, 8, 0.6)
	c.tinta = Color.WHITE
	_orlo(c, Vector3(-6.2, 8.12, 0.30), Vector3(-2.2, 7.62, 0.34), 1.1)
	_orlo(c, Vector3(-2.2, 7.62, 0.34), Vector3(2.2, 7.62, 0.34), 1.1)
	_orlo(c, Vector3(2.2, 7.62, 0.34), Vector3(6.2, 8.12, 0.30), 1.1)
	# l'insegna: la stella di brina sull'asse nera
	c.scatola(Vector3(0, 6.95, 0.02), Vector3(1.75, 1.35, 0.16), K.ASSI, "")
	for s: float in [-1.0, 1.0]:
		c.trave(Vector3(s * 0.88, 6.25, 0.06), Vector3(s * 0.88, 7.66, 0.06), 0.14, 0.22)
		c.trave(Vector3(-0.98, 6.95 + s * 0.67, 0.06), Vector3(0.98, 6.95 + s * 0.67, 0.06), 0.22, 0.14)
	c.quadretto(-0.72, 6.30, 0.72, 7.62, 0.125, K.ORME, Rect2(0.508, 0.004, 0.488, 0.488))
	# la corda sacra: due trefoli attorcigliati
	var catenaria := func(t: float) -> Vector3: return Vector3(lerpf(-3.05, 3.05, t), 5.95 - 1.05 * 4.0 * t * (1.0 - t), 0.0)
	for f in 2:
		var punti := []
		var raggi := []
		for k in 25:
			var t := k / 24.0
			var a := t * 26.0 + f * PI
			var grosso := lerpf(0.085, 0.20, sin(t * PI))
			punti.append((catenaria.call(t) as Vector3) + Vector3(0, sin(a), cos(a)) * grosso * 0.62)
			raggi.append(grosso)
		_tubo(c, punti, raggi, K.PAGLIA, 7, 0.4)
	for k in 5:
		var t := (k + 1) / 6.0
		var p: Vector3 = catenaria.call(t) - Vector3(0, 0.24, 0)
		if k % 2 == 0:                                        # le nappe di paglia
			c.palo(p, p - Vector3(0, 0.16, 0), 0.05, 0.10, K.PAGLIA, 7)
			c.palo(p - Vector3(0, 0.16, 0), p - Vector3(0, 0.85, 0), 0.10, 0.17, K.PAGLIA, 7)
		else:                                                # le carte piegate a fulmine
			for j in 3:
				var o := p + Vector3((j % 2) * 0.17 - 0.08, -0.34 * j, 0.02 * j)
				c.carta(o, 0.30, 0.42, k + j)
	c.grande = false
	c.lumi.append([c._t * Vector3(-4.4, 4.7, 0.6), 2.2, 11.0, FREDDA])
	c.lumi.append([c._t * Vector3(4.4, 4.7, 0.6), 2.2, 11.0, FREDDA])
	Luoghi._posatoio(n, c._t * Vector3(-4.2, 8.45, 0))


## Il banco di Dama Xue: un tettino di paglia, le bottiglie che fanno luce, il paiolo.
func _banco() -> void:
	var b: Dictionary = l.banco
	var c := apri(float(b.x), float(b.z), float(b.rot))
	for x: float in [-1.95, 1.95]:
		for z: float in [-0.68, 0.68]:
			c.palo(Vector3(x, 0, z), Vector3(x, 3.0, z), 0.10, 0.085, K.CORTECCIA, 7)
		c.trave(Vector3(x, 2.95, -1.0), Vector3(x, 2.95, 1.0), 0.14, 0.16)
	for z: float in [-0.68, 0.68]:
		c.trave(Vector3(-2.4, 3.06, z), Vector3(2.4, 3.06, z), 0.15, 0.17)
	c.qui(Vector3.ZERO, PI * 0.5)
	_tetto(c, 1.75, 2.65, 2.65, 2.86, 4.95, [0.30, 0.34])
	c.qui()
	# il banco e gli scaffali
	c.scatola(Vector3(0, 0.48, 0.42), Vector3(3.7, 0.96, 0.52), K.ASSI, "s", Vector2.ZERO, K.TRAVE)
	c.scatola(Vector3(0, 1.0, 0.44), Vector3(4.0, 0.09, 0.70), K.TRAVE, "")
	c.quadretto(-1.8, 1.15, 1.8, 2.75, -0.62, K.SCAFFALE, Rect2(0, 0, 1.0, 0.45))
	c.quadro(Vector3(1.85, 2.85, -0.70), Vector3(-1.85, 2.85, -0.70), Vector3(-1.85, 0.0, -0.70), Vector3(1.85, 0.0, -0.70), K.ASSI)
	for x: float in [-1.85, 0.0, 1.85]:
		c.trave(Vector3(x, 0.0, -0.62), Vector3(x, 2.85, -0.62), 0.12, 0.14)
	for k in 9:                                              # le bottiglie
		var x := -1.62 + k * 0.29
		var h := 0.24 + 0.05 * ((k * 5) % 4)
		var colore: Color = [Color(0.30, 0.85, 1.0), Color(0.42, 0.62, 1.0), Color(0.30, 1.0, 0.86)][k % 3]
		c.tinta = Color(colore.r, colore.g, colore.b, 0.85)
		_tornito(c, Vector3(x, 1.045, 0.50 + 0.10 * (k % 2)), [Vector2(0.075, 0.0), Vector2(0.095, h * 0.45), Vector2(0.040, h * 0.8), Vector2(0.036, h)], 7, K.FINESTRA, 0.3)
		c.tinta = Color.WHITE
		c.prisma(Vector3(x, 1.045 + h, 0.50 + 0.10 * (k % 2)), 0.040, 0.034, 0.0, 0.05, K.CORTECCIA, 6, 0.0, K.CORTECCIA)
	_tornito(c, Vector3(1.28, 1.045, 0.48), [Vector2(0.14, 0.0), Vector2(0.24, 0.10), Vector2(0.27, 0.24), Vector2(0.24, 0.25)], 10, K.PIETRA, 1.0)          # il mortaio
	c.palo(Vector3(1.25, 1.15, 0.48), Vector3(1.42, 1.62, 0.40), 0.05, 0.035, K.OSSO, 6, -1, true)
	for k in 8:                                              # le erbe a seccare
		var x := -1.55 + k * 0.44
		c.palo(Vector3(x, 2.98, 0.66), Vector3(x, 2.80, 0.66), 0.012, 0.030, K.CORDA, 4)
		c.tinta = [Color(0.70, 0.80, 0.55), Color(0.85, 0.72, 0.60), Color(0.55, 0.72, 0.80)][k % 3]
		c.palo(Vector3(x, 2.80, 0.66), Vector3(x, 2.34 + 0.06 * (k % 3), 0.66), 0.035, 0.11, K.PAGLIA, 6)
		c.tinta = Color.WHITE
	_lumino(c, Vector3(-2.25, 2.95, 0.95), 1.2)
	_lumino(c, Vector3(2.25, 2.95, 0.95), 1.2)
	c.lumi.append([c._t * Vector3(0.2, 2.3, 1.3), 2.6, 7.5, Color(0.85, 0.92, 1.0)])


# ------------------------------------------------------------------ attorno
## Un pino alto e nero, coi rami piegati dalla neve: ventagli ritagliati, uno sopra l'altro. Fin dove arriva una testa c'è solo il tronco.
func _pino(c: Cantiere, x: float, z: float, s: float) -> void:
	var o := Vector3(x, _su(x, z), z)
	c.qui()
	var alto := 10.4 * s
	var piega := Vector3(caso.randf_range(-0.35, 0.35), 0, caso.randf_range(-0.35, 0.35)) * s
	_tubo(c, [o - Vector3(0, 0.6, 0), o + Vector3(0, 0.7, 0), o + piega * 0.4 + Vector3(0, alto * 0.45, 0), o + piega + Vector3(0, alto, 0)], [0.46 * s, 0.33 * s, 0.22 * s, 0.02], K.CORTECCIA, 7, 0.6)
	_mucchio(c, o, 0.95 * s, 0.32)
	c.grande = true
	var piani := 8
	for i in piani:
		var t := float(i) / (piani - 1)
		var y := lerpf(3.55 * s + 0.5, alto - 0.55 * s, pow(t, 0.92))
		var largo := lerpf(3.25, 0.62, pow(t, 0.82)) * s * caso.randf_range(0.92, 1.08)
		var ventagli := 6 if i < 3 else (5 if i < 6 else 4)
		var da := caso.randf() * TAU
		var centro := o + piega * (y / alto) + Vector3(0, y, 0)
		for k in ventagli:
			var a := da + TAU * k / ventagli + caso.randf_range(-0.12, 0.12)
			var e := Vector3(sin(a), 0, cos(a))
			var d := Vector3(cos(a), 0, -sin(a))
			var m := largo * caso.randf_range(0.86, 1.10)
			var cade := m * caso.randf_range(0.34, 0.50)
			# tre righe di punti: al tronco, a mezza strada, in punta
			var su := []
			for j in 3:
				var q: float = [0.02, 0.52, 1.0][j]
				var giu: float = [0.0, 0.26, 1.0][j]
				var mezzo: float = [0.52, 0.60, 0.54][j]
				var p := centro + e * m * q - Vector3(0, cade * giu, 0)
				su.append([p - d * m * mezzo * 1.0 - Vector3(0, m * 0.10, 0), p, p + d * m * mezzo - Vector3(0, m * 0.10, 0)])
			c.tinta = Color.WHITE * lerpf(0.82, 1.05, t)
			c.tinta.a = 1.0
			for j in 2:
				var v0: float = [0.02, 0.52][j]
				var v1: float = [0.52, 0.985][j]
				for h in 2:
					var u0 := 0.01 + 0.49 * h
					var u1 := 0.50 + 0.49 * h
					c.quadro(su[j][h], su[j][h + 1], su[j + 1][h + 1], su[j + 1][h], K.PINO, PackedVector2Array([Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v1)]))
					c.quadro(su[j][h + 1], su[j][h], su[j + 1][h], su[j + 1][h + 1], K.PINO, PackedVector2Array([Vector2(u1, v0), Vector2(u0, v0), Vector2(u0, v1), Vector2(u1, v1)]))
					c.ombra(0.22, 0.22, 0.40, 0.40)
	c.tinta = Color.WHITE
	c.grande = false


## Il Vegliardo che ci ha provato: dalla neve esce un braccio di ghiaccio, la mano aperta verso il fuoco.
func _gelato(c: Cantiere) -> void:
	var o := c.casa.origin
	var fuoco := Vector3(float(l.torre.x), _su(float(l.torre.x), float(l.torre.z)) + 8.0, float(l.torre.z)) - o
	var verso := Vector3(fuoco.x, 0, fuoco.z).normalized()
	var fianco := Vector3.UP.cross(verso)
	var polso := verso * 1.9 + Vector3(0, 4.7, 0)
	_tubo(c, [Vector3(0, -0.8, 0), Vector3(0, 0.7, 0) + verso * 0.05, Vector3(0, 2.7, 0) + verso * 0.75, polso - verso * 0.3 - Vector3(0, 0.7, 0), polso + Vector3(0, 0.3, 0)], [1.0, 0.92, 1.42, 1.16, 0.96], K.GHIACCIO, 9, 1.6)
	var m := (VillaggioAntico.forme("res://modelli/tegata.glb").get("mano_affiora")) as Mesh
	if m != null:
		# nella mesh il polso è in basso (z), il palmo guarda -y: si mette ritta, poi piegata in avanti verso il fuoco
		var ritta := Basis.from_euler(Vector3(-PI * 0.5, 0, 0))
		var g := Basis(Vector3.UP, atan2(verso.x, verso.z)) * Basis(Vector3.RIGHT, 0.40) * ritta * Basis.from_scale(Vector3(3.9, 4.3, 3.2))
		c.scolpito(m, Transform3D(g, polso + g * Vector3(0, 0, 1.45)), K.GHIACCIO, 4.2, 0.55, K.NEVE)
	# il pelo, gelato a ciocche che pendono: tre giri sul braccio, più lunghe sotto
	for r in 4:
		var su: Array = [[2.3, 1.18, 0.60], [3.1, 1.36, 1.10], [4.0, 1.22, 1.55], [4.8, 0.98, 1.92]][r]
		for k in 9:
			var a := TAU * (k + 0.5 * (r % 2)) / 9.0
			var e := (fianco * sin(a) + verso * cos(a)).normalized()
			var da: Vector3 = verso * su[2] + Vector3(0, su[0], 0) + e * su[1] * 0.90
			_scheggia(c, da + Vector3(0, 0.2, 0), da + e * 0.55 - Vector3(0, 1.1 + 0.35 * ((k * 5 + r) % 3), 0), 0.20)
	_mucchio(c, Vector3(0, 0, 0), 1.7, 0.34)
	c.lumi.append([c._t * (polso + verso * 2.6 + Vector3(0, 2.0, 0)), 1.6, 9.0, FREDDA])


## I fili di lumini dalla lanterna alle case. Quello della sesta pende spezzato da tutte e due le parti.
func _fili() -> void:
	var c := apri(0, 0, 0, 260.0)
	var t := Vector3(float(l.torre.x), _su(float(l.torre.x), float(l.torre.z)), float(l.torre.z))
	for i in _capi.size():
		var b: Vector3 = _capi[i]
		var via := Vector3(b.x - t.x, 0, b.z - t.z).normalized()
		var a := t + via * 6.0 + Vector3(0, 9.9, 0)
		if i == ROTTA:
			var giu := a
			for k in 6:
				var poi := giu + Vector3(0.10 * sin(k * 1.7), -0.95, 0.08 * cos(k * 1.3)) + via * 0.10
				c.palo(giu, poi, 0.03, 0.03, K.CORDA, 5)
				if k in [1, 4]:
					_lumino(c, poi, 0.8, false)
				giu = poi
			c.palo(b, b - via * 0.5 - Vector3(0, 1.1, 0), 0.03, 0.03, K.CORDA, 5)
			c.palo(b - via * 0.5 - Vector3(0, 1.1, 0), b - via * 0.62 - Vector3(0, 2.6, 0), 0.03, 0.02, K.CORDA, 5)
			continue
		var lungo := a.distance_to(b)
		var passi := maxi(8, int(lungo / 1.7))
		var fila := c.corda(a, b, lungo * 0.075, 0.03, K.CORDA, passi)
		for k in range(1, passi):
			if k % 2 == 0:
				_lumino(c, fila[k], 0.9)
			else:
				c.carta(fila[k], 0.17, 0.5, k + i)


## Quello che sta per terra: le orme dei Vegliardi, i passi di chi ci abita, la brina attorno al Lume.
func _orme(c: Cantiere) -> void:
	var posa := func(x: float, z: float, giro: float, w: float, h: float, r: Rect2, su := 0.05) -> void:
		var d := Vector2(cos(giro), -sin(giro)) * w * 0.5
		var e := Vector2(sin(giro), cos(giro)) * h * 0.5
		var p := []
		for q: Vector2 in [-d - e, d - e, d + e, -d + e]:
			p.append(Vector3(x + q.x, _su(x + q.x, z + q.y) + su, z + q.y))
		c.quadro(p[0], p[1], p[2], p[3], K.ORME, PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]))
	# il gelo che cammina sul selciato: tante stelle, grandi come si vedono (una sola di nove metri era una macchia di vernice)
	for k in 9:
		var g := TAU * k / 9.0 + caso.randf_range(-0.25, 0.25)
		var m := caso.randf_range(2.3, 3.5)
		var l := 1.9 + m * 0.30 + caso.randf_range(0.0, 0.9)
		posa.call(sin(g) * l, cos(g) * l, caso.randf() * TAU, m, m, Rect2(0.508, 0.004, 0.488, 0.488), 0.05 + 0.006 * k)
	var passo := func(linea: Array, m: float) -> void:
		var resto := 0.0
		var pari := true
		for i in linea.size() - 1:
			var a: Vector2 = linea[i]
			var b: Vector2 = linea[i + 1]
			var via := (b - a).normalized()
			var qui := resto
			while qui < a.distance_to(b):
				var p := a + via * qui + Vector2(-via.y, via.x) * m * (0.34 if pari else -0.34)
				posa.call(p.x, p.y, atan2(-via.x, -via.y) + caso.randf_range(-0.12, 0.12), m, m, Rect2(0.004, 0.004, 0.488, 0.488) if pari else Rect2(0.492, 0.004, -0.488, 0.488))
				pari = not pari
				qui += m * 1.55
			resto = qui - a.distance_to(b)
	# fino alla sesta casa; uno gira attorno al paese e si ferma dove comincia la luce; uno finisce nel ghiaccio
	passo.call([Vector2(37, -27), Vector2(28, -25.5), Vector2(21, -22.5), Vector2(16.2, -19.5)], 2.3)
	passo.call([Vector2(-23.5, 12), Vector2(-23, 2), Vector2(-22.6, -9), Vector2(-19, -17), Vector2(-13.6, -22.5)], 2.1)
	passo.call([Vector2(22.5, 7), Vector2(22.2, 14), Vector2(18, 22), Vector2(10.5, 25)], 2.1)
	passo.call([Vector2(17, -41), Vector2(13, -35), Vector2(10.6, -30.5)], 2.5)
	# i passi piccoli: dalle porte alla piazza, e davanti al banco
	for linea: Array in [[Vector2(-13.8, 7.0), Vector2(-14.2, 1.6)], [Vector2(9.4, 8.0), Vector2(12.4, 2.8)], [Vector2(3.0, 9.4), Vector2(8.2, 11.4)], [Vector2(-9.4, -5.0), Vector2(-9.6, -11.8)], [Vector2(-4.4, 27.0), Vector2(-8.6, 18.6)],
			[Vector2(2.4, 20.0), Vector2(7.6, 17.4)], [Vector2(8.6, -5.4), Vector2(9.2, -9.4)], [Vector2(-4.6, -13.6), Vector2(-2.6, -19.0)]]:
		var da: Vector2 = linea[0]
		var fino: Vector2 = linea[1]
		var via := (fino - da).normalized()
		for k in int(da.distance_to(fino) / 1.9):
			var p := da + via * (k * 1.9 + 0.95)
			posa.call(p.x, p.y, atan2(-via.x, -via.y), 1.9, 1.9, Rect2(0.004, 0.508, 0.488, 0.488))
