class_name RaduraCanne
extends Node3D
## La Radura delle Canne Cantanti (Selva dei Mille Steli), dove si desta la Madre. Chi vive nel bosco le ha piantato attorno le canne più grosse che ha trovato, tagliate di sbieco e bucate come
## flauti: finché il vento le fa suonare, lei dorme. In mezzo c'è il suo giaciglio, canne schiacciate tutte nello stesso verso da una bestia che gira prima di coricarsi.
## A nord, da dove si arriva, è ancora il posto della gente: la porta con la corda di paglia, i flauti lasciati in dono, le canne basse con la candela dentro lungo il sentiero.
## A sud è il posto suo: canne spezzate, unghiate, ossa.
## Cinque minuti prima che la Madre compaia le canne cominciano a suonare da sole, e la luce dentro si fa verde: chi passa lo sente prima di leggerlo. Quando lei canta, le canne rispondono.
## I posti stanno in shared/mappe.js (`radura`), che ne fa anche il terreno piano e gli ostacoli. Stile antico (cantiere.gd): le materie sono quelle dei villaggi.

const K := preload("res://script/cantiere.gd")
const TAGLIO := 2.2                    # quanto è ripido il taglio in cima (la tangente): si deve vedere la bocca anche da terra
const PREAVVISO := 300000.0            # millisecondi: il primo avviso del server (BOSS_MONDO.madre_canne.avvisi)
const AMBRA := Color(1.0, 0.66, 0.30)
const GIADA := Color(0.50, 1.0, 0.58)

static var finta := -1.0               # per il banco: quanto è desta (0…1), senza chiederlo al gioco

var dati: Dictionary
var caso := RandomNumberGenerator.new()
var _terra: TerraLontana
var _alte: Cantiere                    # canne, porta: fanno ombra, e svaniscono se coprono la visuale
var _basse: Cantiere                   # corde, doni, lumi, sassi
var _terreno: Cantiere                 # quello che giace per terra: non si apre davanti a chi gioca
var _lumi: Cantiere                    # la luce nei buchi (canne_cantanti.gdshader): i colori dei vertici sono dati
var _ganci: Array = []                 # per ogni mazzo, da dove pendono le corde
var _aloni: Array = []                 # [punto, larghezza]
var _luci: Array = []                  # [OmniLight3D, colore]
var _verde: OmniLight3D
var _voce: Node3D
var _mat_luce: ShaderMaterial
var _mat_foglie: ShaderMaterial
var _mat_aloni: ShaderMaterial
var _mesh_luce: MeshInstance3D
var _desta := 0.0
var _meta := 0.0
var _canta := 0.0
var _corsa := 0.0
var _giro := 0.0
var _cade := 0.0
var _guarda := 0.0
var _colore := -1.0


static func crea(t: TerraLontana) -> RaduraCanne:
	var r := RaduraCanne.new()
	r.name = "Radura"
	r.dati = t.def.radura
	r._terra = t
	r.position = t._suolo(float(r.dati.x), float(r.dati.z))
	t.add_child(r)
	var t0 := Time.get_ticks_msec()
	r._monta()
	print("Radura delle Canne: %d ms" % (Time.get_ticks_msec() - t0))
	return r


func _monta() -> void:
	caso.seed = 4040
	_alte = Cantiere.new()
	_alte.grande = true
	_basse = Cantiere.new()
	_terreno = Cantiere.new()
	_lumi = Cantiere.new()
	for c: Cantiere in [_alte, _basse, _terreno, _lumi]:
		c.caso.seed = 71
	for i in dati.mazzi.size():
		_mazzo(i, dati.mazzi[i])
	_porta()
	_corde()
	for i in dati.lumi.size():
		_lume(_q(float(dati.lumi[i][0]), float(dati.lumi[i][1])), 0.78 + 0.34 * ((i * 5) % 3), 0.19, caso.randf_range(-0.4, 0.4) + PI)
		_aloni.append([_q(float(dati.lumi[i][0]), float(dati.lumi[i][1]), 1.0), 1.5])
	_doni()
	_caduta()
	_giaciglio()
	var mat := Antico.villaggio()
	_alte.nodo(self, mat, 150.0, true).name = "canne"
	_basse.nodo(self, mat, 80.0, false).name = "corde"
	_terreno.nodo(self, Antico.villaggio(true), 70.0, false).name = "giaciglio"
	K.accendi(_basse.fuochi, self)
	_mat_luce = ShaderMaterial.new()
	_mat_luce.shader = preload("res://shader/canne_cantanti.gdshader")
	_mesh_luce = _lumi.nodo(self, _mat_luce, 130.0, false)
	_mesh_luce.name = "lumi"
	_accendi_aloni()
	_semina_foglie()
	_verde = OmniLight3D.new()
	_verde.position = Vector3(0, 7.2, -2.0)
	_verde.omni_range = 21.0
	_verde.light_color = GIADA
	_verde.light_energy = 0.0
	_verde.visible = false
	add_child(_verde)
	Luoghi._nebbia(self, Vector3(0, 0.5, 0), Vector3(42, 3.6, 42), 0.05, Color(0.40, 0.48, 0.44))
	_voce = Node3D.new()
	_voce.set_meta("voce", "canne")
	_voce.set_meta("raggio", 48.0)
	_voce.set_meta("forza", 0.14)
	_voce.add_to_group("voci_luogo")
	add_child(_voce)


## Il terreno a `x`, `z` metri dal mezzo della radura, nelle coordinate di questo nodo.
func _q(x: float, z: float, su := 0.0) -> Vector3:
	return _terra._suolo(float(dati.x) + x, float(dati.z) + z) - position + Vector3(0, su, 0)


# ------------------------------------------------------------------ una canna
## Un tratto di tubo lungo l'asse `u` da `a`, fra `s0` e `s1` metri. `sotto` e `sopra`: quanta luce ci arriva.
func _tratto(c: Cantiere, a: Vector3, u: Vector3, dir: Array, s0: float, r0: float, s1: float, r1: float, sotto: float, sopra: float, giro: float, da: Vector2, strato := K.OSSO) -> void:
	var p0 := a + u * s0
	var p1 := a + u * s1
	for k in dir.size() - 1:
		var d0: Vector3 = dir[k]
		var d1: Vector3 = dir[k + 1]
		var x0 := da.x + giro * k
		c.quadro(p1 + d0 * r1, p1 + d1 * r1, p0 + d1 * r0, p0 + d0 * r0, strato, PackedVector2Array([Vector2(x0, da.y - s1 * 0.25), Vector2(x0 + giro, da.y - s1 * 0.25),
				Vector2(x0 + giro, da.y - s0 * 0.25), Vector2(x0, da.y - s0 * 0.25)]))
		c.ombra(sopra, sopra, sotto, sotto)
		_liscia(c, d0, d1)


## Il tubo è tondo: la luce non deve vedere gli spigoli.
func _liscia(c: Cantiere, d0: Vector3, d1: Vector3) -> void:
	var n := c._n.size() - 4
	c._n[n] = d0
	c._n[n + 1] = d1
	c._n[n + 2] = d1
	c._n[n + 3] = d0


## I dati per canne_cantanti.gdshader sui quattro vertici dell'ultimo quadrilatero: quanta luce (uno per vertice), a che altezza della canna, quale canna.
func _segna(quanta: Array, alto: float, quale: float) -> void:
	var n := _lumi._c.size() - 4
	for j in 4:
		_lumi._c[n + j] = Color(float(quanta[j]), alto, quale)


## Un ovale rivolto a `n`, largo e alto `w`, `h` (mezze misure). Con `luce` sopra zero va nei lumi.
func _ovale(c: Cantiere, p: Vector3, x: Vector3, y: Vector3, w: float, h: float, strato := K.OSSO, luce := 0.0, alto := 0.0, quale := 0.0) -> void:
	var v := []
	var uv := []
	for k in 8:
		var t := TAU * (k + 0.5) / 8.0
		v.append(p + x * sin(t) * w + y * cos(t) * h)
		uv.append(Vector2(sin(t), cos(t)))
	for q: Array in [[0, 1, 2, 3], [0, 3, 4, 7], [4, 5, 6, 7]]:
		c.quadro(v[q[0]], v[q[1]], v[q[2]], v[q[3]], strato, PackedVector2Array([uv[q[0]], uv[q[1]], uv[q[2]], uv[q[3]]]) if luce > 0.0 else PackedVector2Array())
		if luce > 0.0:
			_segna([luce, luce, luce, luce], alto, quale)


## Una canna morta, dal piede `a` al mezzo del taglio `b`: nodi in rilievo, muffa al piede, la bocca di sbieco che guarda verso `verso` (angolo, 0 = +z) come i buchi. `quale` (0…1) è il suo tempo
## nella melodia, `luce` quanta ne esce. `rotta`: in cima è spezzata a denti. `facce`: su quali facce stanno i buchi, contate da quella davanti.
func _canna(c: Cantiere, a: Vector3, b: Vector3, r: float, verso: float, colore: Color, quale: float, buchi := 5, luce := 1.0, lati := 10, rotta := false, facce := [0], primo := 2.4) -> void:
	var lunga := a.distance_to(b)
	var u := (b - a) / lunga
	var davanti := Vector3(sin(verso), 0, cos(verso))
	var lato := u.cross(davanti).normalized()
	davanti = lato.cross(u)
	var dir := []                                             # comincia da dietro: la giunta della texture non si vede
	for k in lati + 1:
		var g := PI + TAU * (k - 0.5) / lati
		dir.append(davanti * cos(g) + lato * sin(g))
	var cima := r * 0.85
	var utile := lunga - cima * TAGLIO - 0.22 - r * 0.30
	var nodi := maxi(1, roundi(utile / (r * 2.7 + 0.42)))
	var passo := utile / nodi
	var giro := TAU * r * 0.25 / lati
	var da := Vector2(caso.randf(), caso.randf())
	c.tinta = colore
	var s := -0.35
	for i in nodi:
		var s1 := passo * (i + 1)
		var m0 := lerpf(0.34, 1.0, smoothstep(0.0, 2.2, s))
		var m1 := lerpf(0.34, 1.0, smoothstep(0.0, 2.2, s1))
		var r0 := lerpf(r, cima, clampf(s / lunga, 0.0, 1.0)) * (1.0 + 0.12 * exp(-maxf(s, 0.0) * 2.4))
		var r1 := lerpf(r, cima, s1 / lunga)
		_tratto(c, a, u, dir, s, r0, s1 - 0.07, r1 * 0.97, m0, m1 * 0.72, giro, da)
		_tratto(c, a, u, dir, s1 - 0.07, r1 * 0.97, s1, r1 * 1.13, m1 * 0.30, m1 * 0.48, giro, da)
		c.tinta = colore.lerp(Color(1.0, 0.97, 0.88), 0.55)
		_tratto(c, a, u, dir, s1, r1 * 1.13, s1 + 0.06, r1 * 1.01, m1, m1, giro, da)
		_tratto(c, a, u, dir, s1 + 0.06, r1 * 1.01, s1 + 0.06 + r * 0.30, r1, m1, m1 * 0.80, giro, da)
		c.tinta = colore
		s = s1 + 0.06 + r * 0.30
	# l'ultimo tratto, e la bocca
	var ri := cima * 0.79
	var fuori := []
	var dentro := []
	for k in lati + 1:
		var d: Vector3 = dir[k]
		if rotta:
			var e := (0.55 if k % 2 == 0 else -0.35) * (0.4 + 0.9 * fposmod(sin((k % lati) * 12.9 + quale * 78.2) * 43.7, 1.0)) * r * 2.0
			fuori.append(b + d * cima + u * e)
			dentro.append(b + d * ri + u * e * 0.9)
		else:
			fuori.append(b + d * cima - u * d.dot(davanti) * cima * TAGLIO)
			dentro.append(b + d * ri - u * d.dot(davanti) * ri * TAGLIO)
	var p0 := a + u * s
	var fondo := b - u * (cima * TAGLIO + 0.5)
	for k in lati:
		var d0: Vector3 = dir[k]
		var d1: Vector3 = dir[k + 1]
		var x0 := da.x + giro * k
		c.quadro(fuori[k], fuori[k + 1], p0 + d1 * cima, p0 + d0 * cima, K.OSSO, PackedVector2Array([Vector2(x0, da.y - u.dot(fuori[k] - a) * 0.25), Vector2(x0 + giro, da.y - u.dot(fuori[k + 1] - a) * 0.25),
				Vector2(x0 + giro, da.y - s * 0.25), Vector2(x0, da.y - s * 0.25)]))
		_liscia(c, d0, d1)
		c.tinta = Color(0.86, 0.80, 0.66) if not rotta else Color(0.66, 0.56, 0.40)          # il taglio è più chiaro della scorza
		c.quadro(fuori[k + 1], fuori[k], dentro[k], dentro[k + 1], K.OSSO)
		c.tinta = colore
		c.quadro(dentro[k + 1], dentro[k], fondo + d0 * ri, fondo + d1 * ri, K.OSSO)
		c.ombra(0.42, 0.42, 0.03, 0.03)
		if luce > 0.0:
			_lumi.quadro((dentro[k + 1] as Vector3) - d1 * 0.012, (dentro[k] as Vector3) - d0 * 0.012, fondo + d0 * (ri - 0.012), fondo + d1 * (ri - 0.012), 0, PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]))
			_segna([0.0, 0.0, 0.62 * luce, 0.62 * luce], 1.0, quale)
	_disco(c, fondo, dir, ri, 0.02)
	if luce > 0.0:
		_ovale(_lumi, fondo + u * 0.02, lato, davanti, ri * 1.05, ri * 1.05, 0, 0.62 * luce, 1.0, quale)
	# i buchi, come su un flauto: quelli delle dita vicini fra loro, dal basso; quello della bocca più grande e staccato, verso la cima
	var mezza := minf(0.052 + r * 0.12, r * 0.30)
	var tra := minf((utile - primo - 0.3) / maxf(1.0, buchi + 1.0), 0.17 if r < 0.25 else 0.62 + r * 0.5)
	for f: int in facce:
		var g := TAU * f / lati
		var n := davanti * cos(g) + lato * sin(g)
		var x := lato * cos(g) - davanti * sin(g)
		for j in buchi:
			var bocca: bool = facce.size() == 1 and j == buchi - 1
			var sj := primo + tra * j + (0.10 * r if (j + f) % 2 == 0 else 0.0)
			if bocca:
				sj = maxf(sj + tra, primo + (utile - primo) * 0.80)
			if sj > utile - 0.1:
				break
			var m := mezza * (1.35 if bocca else 1.0)
			var via := lerpf(r, cima, sj / lunga) * cos(PI / lati)
			var p := a + u * sj
			c.tinta = Color(0.30, 0.21, 0.13)                    # l'orlo bruciato: si fanno col ferro rovente
			_ovale(c, p + n * (via + 0.006), x, u, m * 1.24, m * 1.52)
			c.tinta = Color(0.02, 0.02, 0.02)
			_ovale(c, p + n * (via + 0.012), x, u, m, m * 1.28)
			if luce > 0.0:
				_ovale(_lumi, p + n * (via + 0.018), x, u, m, m * 1.28, 0, luce, float(j) / (buchi + 1.0), quale)
	c.tinta = Color.WHITE


## Il tondo nero in fondo a una canna (quattro quadrilateri: nessuno vuoto).
func _disco(c: Cantiere, p: Vector3, dir: Array, r: float, chiaro: float) -> void:
	var n := dir.size() - 1
	c.tinta = Color(chiaro, chiaro, chiaro)
	for k in range(1, n - 2, 2):
		c.quadro(p + (dir[k + 2] as Vector3) * r, p + (dir[k + 1] as Vector3) * r, p + (dir[k] as Vector3) * r, p + (dir[0] as Vector3) * r, K.OSSO)
	c.tinta = Color.WHITE


## Una canna messa per traverso (architravi): tutta d'un pezzo, coi nodi e le due bocche tagliate diritte.
func _stanga(c: Cantiere, a: Vector3, b: Vector3, r: float, colore: Color, lati := 8) -> void:
	var lunga := a.distance_to(b)
	var u := (b - a) / lunga
	var su := (Vector3.UP - u * u.y).normalized()
	var x := u.cross(su)
	var dir := []
	for k in lati + 1:
		var g := PI + TAU * (k - 0.5) / lati
		dir.append(su * cos(g) + x * sin(g))
	var nodi := maxi(2, roundi(lunga / (r * 3.0 + 0.5)))
	var giro := TAU * r * 0.25 / lati
	var da := Vector2(caso.randf(), caso.randf())
	c.tinta = colore
	var s := 0.0
	for i in nodi:
		var s1 := lunga * (i + 1) / nodi
		var ultimo: bool = i == nodi - 1
		_tratto(c, a, u, dir, s, r, s1 - (0.0 if ultimo else 0.04), r, 0.95, 0.80, giro, da)
		if not ultimo:
			_tratto(c, a, u, dir, s1 - 0.04, r, s1, r * 1.09, 0.45, 0.65, giro, da)
			_tratto(c, a, u, dir, s1, r * 1.09, s1 + 0.04, r, 1.0, 0.9, giro, da)
		s = s1 + 0.04
	for e in 2:
		var p := b if e == 1 else a
		var verso := dir if e == 1 else dir.duplicate()
		if e == 0:
			verso.reverse()
		for k in lati:
			c.tinta = Color(0.92, 0.90, 0.84)
			c.quadro(p + (verso[k + 1] as Vector3) * r, p + (verso[k] as Vector3) * r, p + (verso[k] as Vector3) * r * 0.74, p + (verso[k + 1] as Vector3) * r * 0.74, K.OSSO)
		_disco(c, p, verso, r * 0.75, 0.03)
	c.tinta = Color.WHITE


## Tre unghiate su una canna: ognuna su una faccia sua, perché la zampa la abbraccia.
func _unghiata(c: Cantiere, a: Vector3, b: Vector3, r: float, verso: float, alta: float, lunga := 0.95, lati := 10) -> void:
	var u := (b - a).normalized()
	var davanti := Vector3(sin(verso), 0, cos(verso))
	var lato := u.cross(davanti).normalized()
	davanti = lato.cross(u)
	for f: int in [-1, 0, 1]:
		var g := TAU * f / lati
		var n := davanti * cos(g) + lato * sin(g)
		var x := lato * cos(g) - davanti * sin(g)
		var via := r * cos(PI / lati)
		var p := a + u * (alta + 0.10 * f)
		var l := lunga * (1.0 if f == 0 else 0.82) * 0.5
		for q: Array in [[1.0, 0.055, 0.008, Color(1, 1, 1)], [0.90, 0.034, 0.014, Color(0.02, 0.015, 0.01)]]:
			c.tinta = q[3]
			var o := p + n * (via + float(q[2]))
			c.quadro(o + u * l * float(q[0]) + x * 0.06, o + x * float(q[1]) + u * 0.06, o - u * l * float(q[0]) - x * 0.06, o - x * float(q[1]) - u * 0.06, K.OSSO)
	c.tinta = Color.WHITE


# ------------------------------------------------------------------ corde e cose appese
## Tutto quello che si è aggiunto da `da` in poi pende da `alto`: il vento lo muove, di più in fondo.
func _pende(c: Cantiere, da: int, alto: float, quanto := 0.55) -> void:
	for i in range(da, c._v.size()):
		c._u2[i] = Vector2(c._u2[i].x, 2.0 + maxf(0.0, alto - c._v[i].y) * quanto)


## Una corda che stringe un mazzo a `y` metri: `giri` spire, tese sul contorno vero delle canne ([piede, cima, raggio]).
func _legata(c: Cantiere, canne: Array, y: float, giri: int, r := 0.045) -> void:
	var orlo := PackedVector2Array()
	for q: Array in canne:
		var a: Vector3 = q[0]
		var b: Vector3 = q[1]
		var p := a.lerp(b, clampf((y - a.y) / maxf(b.y - a.y, 0.1), 0.0, 1.0))
		for k in 14:
			orlo.append(Vector2(p.x + sin(TAU * k / 14.0) * float(q[2]) * 1.03, p.z + cos(TAU * k / 14.0) * float(q[2]) * 1.03))
	orlo = Geometry2D.convex_hull(orlo)                          # l'ultimo punto è di nuovo il primo
	var n := orlo.size() - 1
	var o := Vector2.ZERO
	for k in n:
		o += orlo[k] / n
	var fuori := []                                              # da che parte sporge la corda, spigolo per spigolo
	for k in n + 1:
		var l0 := (orlo[k % n] - orlo[(k + n - 1) % n]).normalized().orthogonal()
		var l1 := (orlo[(k + 1) % n] - orlo[k % n]).normalized().orthogonal()
		var d := (l0 + l1).normalized()
		if d.dot(orlo[k % n] - o) < 0.0:
			d = -d
		fuori.append(Vector3(d.x, 0, d.y))
	var verso := 1.0 if (orlo[1] - orlo[0]).cross(orlo[0] - o) > 0.0 else -1.0
	const LEMBI := [[-0.5, 0.95], [1.0, 0.42], [1.0, -0.42], [-0.5, -0.95]]                # da sopra a sotto: quanto sporge, quanto è alto
	const LUCE := [[0.45, 1.0], [1.0, 0.62], [0.62, 0.18]]
	for i in giri:
		var su := y + (i - (giri - 1) * 0.5) * r * 1.9
		var strada := caso.randf()
		var g := r * (1.0 if i % 2 == 0 else 0.8)                                      # non tutte tese uguali
		c.tinta = Color(0.95, 0.82, 0.60).darkened(0.18 * ((i * 3) % 4) / 3.0)
		for k in n:
			var k0 := k if verso > 0.0 else k + 1
			var k1 := k + 1 if verso > 0.0 else k
			var p0 := Vector3(orlo[k0].x, su, orlo[k0].y)
			var p1 := Vector3(orlo[k1].x, su, orlo[k1].y)
			var n0: Vector3 = fuori[k0]
			var n1: Vector3 = fuori[k1]
			var l := p0.distance_to(p1) * 0.25
			for j in 3:
				var s0 := g * float(LEMBI[j][0])
				var s1 := g * float(LEMBI[j + 1][0])
				var h0 := Vector3(0, r * float(LEMBI[j][1]), 0)
				var h1 := Vector3(0, r * float(LEMBI[j + 1][1]), 0)
				var v := 0.30 + 0.05 * j + 0.13 * (i % 3)
				c.quadro(p0 + n0 * s0 + h0, p1 + n1 * s0 + h0, p1 + n1 * s1 + h1, p0 + n0 * s1 + h1, K.PAGLIA,
						PackedVector2Array([Vector2(v, strada), Vector2(v, strada + l), Vector2(v + 0.05, strada + l), Vector2(v + 0.05, strada)]))
				c.ombra(LUCE[j][0], LUCE[j][0], LUCE[j][1], LUCE[j][1])
			strada += l
	c.tinta = Color.WHITE


## Un flauto appeso: chi passa ne lascia uno e non lo suona.
func _flauto(c: Cantiere, p: Vector3, lungo: float) -> void:
	var da := c._v.size()
	var filo := caso.randf_range(0.18, 0.45)
	var r := 0.026 + lungo * 0.020
	c.tinta = Color(0.75, 0.66, 0.48)
	c.palo(p, p - Vector3(0, filo, 0), 0.010, 0.010, K.PAGLIA, 3)
	c.tinta = Color.WHITE if caso.randf() < 0.6 else Color(0.70, 0.62, 0.50)
	c.palo(p - Vector3(0, filo + lungo, 0), p - Vector3(0, filo, 0), r, r, K.CANNE, 6, [2, 4, 1, 6, 0, 5][caso.randi() % 6], true)
	c.tinta = Color.WHITE
	_pende(c, da, p.y)


## Una corda fra due punti, coi flauti e le strisce di carta.
func _festone(a: Vector3, b: Vector3, freccia: float) -> void:
	var passi := maxi(5, int(a.distance_to(b) / 0.85))
	var fila := _basse.corda(a, b, freccia, 0.042, K.PAGLIA, passi)
	var giro := atan2(b.x - a.x, b.z - a.z) + PI * 0.5
	for k in range(1, passi):
		if k % 3 == 0:
			_basse.qui(fila[k], giro)
			_basse.carta(Vector3.ZERO, 0.19, caso.randf_range(0.5, 0.8), caso.randi() % 8)
			_basse.qui()
		else:
			_flauto(_basse, fila[k], caso.randf_range(0.34, 0.86))


func _corde() -> void:
	for q: Array in [[4, 5], [5, 6], [6, 7], [8, 9], [9, 10], [10, 11]]:
		_festone(_ganci[q[0]][1], _ganci[q[1]][0], caso.randf_range(0.9, 1.35))
	# dalla parte sua sono strappate: pendono dal nodo fino quasi a terra
	for q: Array in [[1, 0], [2, 1], [3, 0], [11, 1], [12, 0]]:
		var p: Vector3 = _ganci[q[0]][q[1]]
		var da := _basse._v.size()
		var giu := p - Vector3(caso.randf_range(-0.2, 0.2), p.y - caso.randf_range(0.6, 1.8), caso.randf_range(-0.2, 0.2))
		_basse.corda(p, giu, 0.0, 0.040, K.PAGLIA, 4)
		_pende(_basse, da, p.y, 0.16)
		_flauto(_basse, p.lerp(giu, 0.45), 0.5)


# ------------------------------------------------------------------ i mazzi
## [quanto è di lato, quanto è avanti, quanto è alta, quanto è grossa]: la più alta dietro, come le tre canne che a Capodanno si mettono alla porta
const POSTI := [[0.02, -0.44, 1.0, 0.45], [-0.47, 0.28, 0.76, 0.39], [0.45, 0.32, 0.57, 0.35], [0.86, -0.46, 0.68, 0.32]]
const SCORZE := [Color(0.80, 0.76, 0.66), Color(0.66, 0.67, 0.52), Color(0.74, 0.63, 0.47), Color(0.58, 0.56, 0.52), Color(0.70, 0.70, 0.60)]


func _mazzo(i: int, m: Array) -> void:
	var x := float(m[0])
	var z := float(m[1])
	var alta := float(m[2])
	var o := _q(x, z)
	var verso := atan2(-x, -z)
	var base := Basis(Vector3.UP, verso)
	var suo: bool = z > 9.0                                    # dalla parte della Madre
	var canne := []
	for k in int(m[3]):
		var q: Array = POSTI[k]
		var alt := alta * float(q[2]) * caso.randf_range(0.93, 1.06)
		var qui := o + base * Vector3(float(q[0]) + caso.randf_range(-0.05, 0.05), 0, float(q[1]) + caso.randf_range(-0.05, 0.05))
		qui.y = o.y - 0.05
		var su := qui + Vector3(0, alt, 0) + base * Vector3(float(q[0]) * alt * 0.10 + caso.randf_range(-0.02, 0.02) * alt, 0, -alt * caso.randf_range(0.035, 0.085))
		var rotta: bool = int(m[3]) == 2 and k == 0
		var v := verso + caso.randf_range(-0.28, 0.28)
		var colore: Color = SCORZE[caso.randi() % SCORZE.size()]
		var r := float(q[3]) * caso.randf_range(0.93, 1.06)
		_canna(_alte, qui, su, r, v, colore.darkened(0.14 if suo else 0.0), fposmod(i * 0.381 + k * 0.17, 1.0), 6 if alt > 7.0 else 4, 0.0 if rotta else 1.0, 10, rotta)
		canne.append([qui, su, r])
		if suo and k == 0:
			_unghiata(_alte, qui, su, r * 0.97, v + 0.9, 1.9 + caso.randf() * 0.6)
			_unghiata(_alte, qui, su, r * 0.95, v - 0.5, 2.9 + caso.randf() * 0.5, 0.8)
	_legata(_basse, canne, o.y + 1.62, 4)
	if int(m[3]) > 2:
		_legata(_basse, canne, o.y + alta * 0.40, 2)
	var gancio := o + Vector3(0, minf(5.4, alta * 0.50), 0)
	_ganci.append([gancio + base * Vector3(0.62, 0, 0.30), gancio + base * Vector3(-0.62, 0, 0.30)])
	# al piede: i lumi di chi ci è passato, i sassi che le tengono ritte
	for k in (1 if suo else 3):
		var l := base * Vector3([-0.62, 0.52, 0.02][k] + caso.randf_range(-0.08, 0.08), 0, [0.98, 1.05, 1.28][k])
		_lume(o + l, [0.92, 0.66, 0.42][k] * caso.randf_range(0.85, 1.25), [0.17, 0.15, 0.13][k], verso + caso.randf_range(-0.5, 0.5))
	if not suo:
		_aloni.append([o + base * Vector3(0, 0.70, 1.15), 2.7])
	for k in 5:
		var a := verso + PI * 0.5 + PI * (k + caso.randf()) / 5.0
		_sasso(o + Vector3(sin(a) * 1.05, 0, cos(a) * 1.05), caso.randf_range(0.20, 0.36))
	if i in [1, 4, 6, 9, 12]:
		_luce(o + base * Vector3(0, 1.35, 2.1), 2.6, 9.5)
	if not suo and i % 2 == 0:
		_basse.qui(o + base * Vector3(0.02, 1.52, 0.80), verso)
		for k in 3:
			_basse.carta(Vector3(-0.30 + 0.30 * k, 0, 0.0), 0.20, caso.randf_range(0.55, 0.85), caso.randi() % 8)
		_basse.qui()


func _sasso(p: Vector3, r: float) -> void:
	var s := caso.randf_range(0.6, 0.9)
	_basse.tinta = Color(s, s, s)
	_basse.prisma(p, r * 1.1, r * 0.62, -0.15, r * 1.05, K.PIETRA, 6, caso.randf(), K.PIETRA)
	_basse.tinta = Color.WHITE


func _luce(p: Vector3, energia: float, raggio: float) -> void:
	var l := Edifici.luce_notte(p, AMBRA, energia, raggio, self)
	l.distance_fade_begin = 60.0
	_luci.append([l, l.light_color])


## Una canna bassa con la candela dentro: bocca di sbieco, e buchi piccoli tutto attorno come nelle notti di festa.
func _lume(p: Vector3, alta: float, r: float, verso: float) -> void:
	_canna(_basse, p, p + Vector3(caso.randf_range(-0.03, 0.03), alta, caso.randf_range(-0.03, 0.03)), r, verso, SCORZE[caso.randi() % SCORZE.size()], caso.randf(), 4, 1.0, 8, false, [-2, -1, 0, 1, 2], 0.20)


# ------------------------------------------------------------------ la porta, sul sentiero
func _porta() -> void:
	var g := float(dati.porta[2])
	var o := _q(float(dati.porta[0]), float(dati.porta[1]))
	var base := Basis(Vector3.UP, g)
	var pali := []
	for s: float in [-1.0, 1.0]:
		var a := _q(float(dati.porta[0]) + cos(g) * 3.1 * s, float(dati.porta[1]) - sin(g) * 3.1 * s, -0.05)
		var b := o + base * Vector3(s * 2.72, 8.35, 0)
		_canna(_alte, a, b, 0.42, g + PI, Color(0.70, 0.66, 0.54), 0.2 + 0.3 * s, 0, 0.8)
		pali.append([a, b, 0.42])
		_unghiata(_alte, a, b, 0.41, g + (PI if s < 0.0 else 0.0) + 0.3 * s, 2.35, 1.2)
		_unghiata(_alte, a, b, 0.40, g + (0.0 if s < 0.0 else PI) - 0.4 * s, 3.3, 0.9)
		for k in 6:
			var t := TAU * (k + caso.randf()) / 6.0
			_sasso(a + Vector3(sin(t) * 0.52, 0, cos(t) * 0.52), caso.randf_range(0.18, 0.30))
	var scura := Color(0.60, 0.54, 0.42)
	# in cima due canne accoppiate che si alzano alle punte; sotto, quella che passa i pali da parte a parte
	for q: Array in [[-0.27, 0.30, 0.0], [0.27, 0.27, 0.10]]:
		var y := 7.05 + float(q[2])
		_stanga(_alte, o + base * Vector3(-2.6, y, float(q[0])), o + base * Vector3(2.6, y, float(q[0])), float(q[1]), scura)
		for s: float in [-1.0, 1.0]:
			_stanga(_alte, o + base * Vector3(s * 2.5, y - 0.01, float(q[0])), o + base * Vector3(s * 4.5, y + 0.36, float(q[0])), float(q[1]) * 0.97, scura)
	_stanga(_alte, o + base * Vector3(-3.75, 5.55, 0), o + base * Vector3(3.75, 5.55, 0), 0.21, scura.lightened(0.08))
	for p: Array in pali:
		_legata(_basse, [[p[0], p[1], 0.40]], o.y + 5.55, 6, 0.05)
		_legata(_basse, [[p[0], p[1], 0.39]], o.y + 6.52, 5, 0.05)
	# la lastra con l'unghiata: di pietra, legata fra le due traverse
	_alte.qui(o + base * Vector3(0, 6.24, 0), g + PI)
	_alte.scatola(Vector3.ZERO, Vector3(1.18, 1.10, 0.16), K.PIETRA, "")
	for lato: float in [0.0, PI]:
		_alte.qui(o + base * Vector3(0, 6.24, 0), g + lato)
		_alte.quadretto(-0.53, -0.50, 0.53, 0.50, 0.086, K.GRAFFI)
	_alte.qui()
	# la corda di paglia, grossa in mezzo, coi fiocchi e le carte
	var capi := [o + base * Vector3(-2.75, 5.25, 0.0), o + base * Vector3(2.75, 5.25, 0.0)]
	var fila := []
	for k in 15:
		var t := k / 14.0
		fila.append((capi[0] as Vector3).lerp(capi[1], t) - Vector3(0, 1.0 * 4.0 * t * (1.0 - t), 0))
	_basse.tinta = Color(0.95, 0.88, 0.70)
	for k in 14:
		var r0 := 0.10 + 0.13 * sin(PI * k / 14.0)
		var r1 := 0.10 + 0.13 * sin(PI * (k + 1) / 14.0)
		_basse.palo(fila[k], fila[k + 1], r0, r1, K.CORDA, 8)
	_basse.tinta = Color.WHITE
	for k: int in [3, 7, 11]:
		var p: Vector3 = (fila[k] as Vector3) - Vector3(0, 0.16, 0)
		var da := _basse._v.size()
		_basse.prisma(p, 0.085, 0.10, -0.16, 0.05, K.PAGLIA, 7)               # il nodo, e sotto i fili che si aprono appena
		_basse.tinta = Color(0.86, 0.74, 0.54)
		for j in 9:
			var a := TAU * j / 9.0
			_basse.palo(p + Vector3(sin(a) * 0.055, -0.12, cos(a) * 0.055), p + Vector3(sin(a) * 0.115, -caso.randf_range(0.62, 0.86), cos(a) * 0.115), 0.034, 0.022, K.PAGLIA, 4)
		_basse.tinta = Color.WHITE
		_pende(_basse, da, p.y, 0.45)
	for k: int in [1, 5, 9, 13]:
		_basse.qui((fila[k] as Vector3) - Vector3(0, 0.12, 0), g + PI)
		_basse.carta(Vector3.ZERO, 0.24, 0.95, k)
		_basse.qui()
	# i festoni arrivano fino ai pali
	_festone(o + base * Vector3(-3.0, 4.9, 0.1), _ganci[8][0], 0.7)
	_festone(_ganci[7][1], o + base * Vector3(3.0, 4.9, 0.1), 0.7)
	_luce(o + base * Vector3(0, 2.2, -1.6), 2.4, 9.0)
	_luce(_q(-1.4, -26.4, 1.3), 2.4, 9.0)


# ------------------------------------------------------------------ i doni
func _doni() -> void:
	# il tempietto: una scatola col tetto di paglia su un ceppo di canne, e dentro la maschera della tigre
	var t: Array = dati.doni[0]
	var o := _q(float(t[0]), float(t[1]))
	var c := _basse
	c.qui(o, float(t[2]))
	for k in 5:
		var a := TAU * k / 5.0
		c.palo(Vector3(sin(a) * 0.34, -0.2, cos(a) * 0.26), Vector3(sin(a) * 0.30, 0.86, cos(a) * 0.24), 0.10, 0.10, K.CANNE, 7, [2, 1, 4, 6, 5][k])
	c.scatola(Vector3(0, 0.91, 0.06), Vector3(1.30, 0.10, 1.05), K.ASSI, "")
	c.scatola(Vector3(0, 1.36, -0.12), Vector3(0.92, 0.80, 0.60), K.RITTE, "")
	c.quadretto(-0.36, 1.02, 0.36, 1.72, 0.185, K.TIGRE)
	_tettuccio(c, Vector3(0, 1.70, -0.06))
	for k in 4:
		c.candela(Vector3([-0.50, 0.46, -0.36, 0.55][k], 0.96, [0.42, 0.40, 0.26, 0.18][k]), [0.16, 0.22, 0.10, 0.13][k])
	for k in 3:
		c.prisma(Vector3(-0.18 + 0.20 * k, 0, 0.44), 0.05, 0.085, 0.96, 1.03, K.FERRO, 7, 0.0, -1, true)          # le ciotole
	for k in 2:
		c.carta(Vector3(-0.42 + 0.84 * k, 1.76, 0.42), 0.17, 0.52, 3 + k)
	c.qui()
	_luce(o + Basis(Vector3.UP, float(t[2])) * Vector3(0, 1.5, 1.0), 1.8, 6.0)
	_aloni.append([o + Basis(Vector3.UP, float(t[2])) * Vector3(0, 1.15, 0.42), 1.5])
	# la rastrelliera: i flauti dei vivi, in fila, ognuno col suo nome legato
	t = dati.doni[1]
	o = _q(float(t[0]), float(t[1]))
	c.qui(o, float(t[2]))
	for s: float in [-1.0, 1.0]:
		c.palo(Vector3(s * 1.05, -0.2, 0), Vector3(s * 1.0, 1.55, -0.06), 0.065, 0.055, K.CANNE, 6, 2, true)
		c.palo(Vector3(s * 1.05, -0.2, 0.55), Vector3(s * 1.02, 1.02, -0.02), 0.05, 0.045, K.CANNE, 6, 5)
	for y: float in [0.36, 1.32]:
		c.palo(Vector3(-1.25, y, 0.02), Vector3(1.25, y, 0.02), 0.045, 0.045, K.CANNE, 6, 4, true)
	for k in 11:
		var x := -0.92 + 0.184 * k + caso.randf_range(-0.02, 0.02)
		var alto := caso.randf_range(1.05, 1.75)
		c.tinta = [Color.WHITE, Color(0.72, 0.62, 0.48), Color(0.85, 0.85, 0.75)][k % 3]
		c.palo(Vector3(x, 0.02, 0.30), Vector3(x + caso.randf_range(-0.05, 0.05), alto, -0.02 + (1.32 - alto) * 0.20), 0.030, 0.027, K.CANNE, 6, [1, 2, 4, 5, 6, 0, 3][k % 7], true)
		c.tinta = Color.WHITE
		if k % 3 == 1:
			c.carta(Vector3(x, 1.20, 0.10), 0.09, 0.34, k)
	c.qui()


## Due falde di paglia grosse una spanna, col colmo di canne legate.
func _tettuccio(c: Cantiere, p: Vector3) -> void:
	var w := 0.80
	var d := 0.74
	var h := 0.60
	for s: float in [-1.0, 1.0]:
		var su := Vector3(0, h + 0.13, 0)
		var giu := Vector3(0, 0, s * d)
		var x := Vector3(w * s, 0, 0)
		c.tinta = Color(0.86, 0.80, 0.66)
		c.quadro(p + su - x, p + su + x, p + giu + Vector3(0, 0.13, 0) + x, p + giu + Vector3(0, 0.13, 0) - x, K.PAGLIA, PackedVector2Array([Vector2(0.05, 0.06), Vector2(0.60, 0.06), Vector2(0.60, 0.40), Vector2(0.05, 0.40)]))
		c.ombra(0.75, 0.75, 1.0, 1.0)
		c.tinta = Color(0.62, 0.52, 0.38)
		c.quadro(p + giu + Vector3(0, 0.13, 0) - x, p + giu + Vector3(0, 0.13, 0) + x, p + giu * 0.94 - Vector3(0, 0.05, 0) + x, p + giu * 0.94 - Vector3(0, 0.05, 0) - x, K.PAGLIA)
		c.quadro(p + giu * 0.94 - Vector3(0, 0.05, 0) - x, p + giu * 0.94 - Vector3(0, 0.05, 0) + x, p + Vector3(0, h - 0.05, 0) + x, p + Vector3(0, h - 0.05, 0) - x, K.PAGLIA)
		c.ombra(0.45, 0.45, 0.2, 0.2)
		for e: float in [-1.0, 1.0]:                             # lo spessore, ai timpani
			var a := p + Vector3(w * e, 0, 0)
			var q := [a + su, a + giu + Vector3(0, 0.13, 0), a + giu * 0.94 - Vector3(0, 0.05, 0), a + Vector3(0, h - 0.05, 0)]
			if e * s > 0.0:
				q.reverse()
			c.quadro(q[0], q[1], q[2], q[3], K.PAGLIA)
	c.tinta = Color.WHITE
	for e: float in [-1.0, 1.0]:                                 # i timpani chiusi, un poco dentro
		c.quadro(p + Vector3(0.42 * e, h - 0.08, 0), p + Vector3(0.42 * e, h - 0.08, 0), p + Vector3(0.42 * e, 0, -0.34 * e), p + Vector3(0.42 * e, 0, 0.34 * e), K.ASSI)
		for s: float in [-1.0, 1.0]:
			c.palo(p + Vector3(0.66 * e, h - 0.10, -0.26 * s), p + Vector3(0.70 * e, h + 0.46, 0.20 * s), 0.028, 0.024, K.CANNE, 5, 4, true)
	for k in 3:
		c.palo(p + Vector3(-0.90, h + [0.15, 0.15, 0.22][k], [-0.06, 0.06, 0.0][k]), p + Vector3(0.90, h + [0.15, 0.15, 0.22][k], [-0.06, 0.06, 0.0][k]), 0.042, 0.042, K.CANNE, 6, [4, 6, 2][k], true)


## Una delle canne del mazzo a sud-ovest è venuta giù verso il bosco.
func _caduta() -> void:
	var q: Array = dati.caduta
	var g := float(q[2])
	var l := float(q[3]) * 0.5
	var a := _q(float(q[0]) - sin(g) * l, float(q[1]) - cos(g) * l, 0.34)
	var b := _q(float(q[0]) + sin(g) * l, float(q[1]) + cos(g) * l, 0.30)
	_canna(_alte, a, b, 0.42, g + PI * 0.5, Color(0.60, 0.56, 0.44), 0.5, 0, 0.0)
	for k in 7:                                                # le schegge, dove si è spezzata
		var t := caso.randf() * TAU
		var p := a + Vector3(sin(t), 0, cos(t)) * caso.randf_range(0.3, 1.3)
		p.y = _q(p.x, p.z).y + 0.06
		_terreno.palo(p, p + Vector3(sin(t + 1.0), caso.randf_range(-0.02, 0.10), cos(t + 1.0)) * caso.randf_range(0.5, 1.1), 0.06, 0.01, K.OSSO, 4)


# ------------------------------------------------------------------ il giaciglio
func _giaciglio() -> void:
	var c := _terreno
	for k in 190:
		var t := (k + caso.randf()) / 190.0
		var r := lerpf(1.1, 6.7, sqrt(t))
		var a := k * 2.39996 + caso.randf_range(-0.2, 0.2)
		var p := Vector3(sin(a) * r, 0, cos(a) * r)
		var d := (Vector3(cos(a), 0, -sin(a)) - p.normalized() * caso.randf_range(-0.15, 0.55)).normalized()
		var l := caso.randf_range(1.5, 3.3) * lerpf(0.55, 1.0, t) * 0.5
		var orlo := smoothstep(5.0, 6.5, r)                      # sull'orlo sono ammucchiate
		var su := 0.03 + caso.randf() * (0.07 + 0.20 * orlo)
		var q := caso.randf_range(0.42, 0.95)
		c.tinta = Color(q, q * 0.97, q * 0.90)
		var rr := caso.randf_range(0.035, 0.075)
		c.palo(p - d * l + Vector3(0, su, 0), p + d * l + Vector3(0, su + caso.randf_range(-0.03, 0.07) * (1.0 + orlo), 0), rr, rr * 0.75, K.CANNE, 5, [0, 2, 4, 6, 1, 5, 2, 4, 3][caso.randi() % 9])
	c.tinta = Color.WHITE
	# quello che resta di chi è venuto a svegliarla
	var ossa := {}
	var tutte := (load("res://modelli/ossa.glb") as PackedScene).instantiate()
	for n in tutte.find_children("*", "MeshInstance3D", true, false):
		ossa[String(n.name)] = (n as MeshInstance3D).mesh
	tutte.free()
	for q: Array in [[5.9, 0.6, 0.4], [7.6, 1.2, 1.9], [6.6, 5.4, 2.6], [8.4, 5.7, 0.9]]:
		c.scolpito(ossa["osso"], Transform3D(Basis(Vector3.UP, float(q[2])) * Basis(Vector3.BACK, PI * 0.5) * Basis.from_scale(Vector3.ONE * 0.75), Vector3(sin(float(q[1])) * float(q[0]), 0.09, cos(float(q[1])) * float(q[0]))), K.OSSO, 1.0, 0.25)
	for q: Array in [[7.2, 0.9, 2.2, 0.5], [6.9, 5.95, 5.0, -0.7]]:
		c.scolpito(ossa["teschio_rado"], Transform3D(Basis(Vector3.UP, float(q[2])) * Basis(Vector3.RIGHT, float(q[3])) * Basis.from_scale(Vector3.ONE * 1.25), Vector3(sin(float(q[1])) * float(q[0]), 0.14, cos(float(q[1])) * float(q[0]))), K.OSSO, 1.1, 0.12)
	for q: Array in [[7.9, 0.2, 1.1, 2.3], [7.4, 6.05, 2.7, 1.5]]:           # due lance, una spezzata
		var p := Vector3(sin(float(q[1])) * float(q[0]), 0.07, cos(float(q[1])) * float(q[0]))
		var d := Vector3(sin(float(q[2])), 0, cos(float(q[2])))
		c.palo(p, p + d * float(q[3]), 0.032, 0.030, K.TRAVE, 5)
		c.palo(p + d * float(q[3]), p + d * (float(q[3]) + 0.13), 0.045, 0.040, K.FERRO, 6)
		c.palo(p + d * (float(q[3]) + 0.13), p + d * (float(q[3]) + 0.52), 0.050, 0.002, K.FERRO, 4)


# ------------------------------------------------------------------ luce e foglie
func _accendi_aloni() -> void:
	_mat_aloni = ShaderMaterial.new()
	_mat_aloni.shader = preload("res://shader/alone_lume.gdshader")
	_mat_aloni.set_shader_parameter("forza", 0.20)
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = q
	mm.instance_count = _aloni.size()
	for i in _aloni.size():
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * float(_aloni[i][1])), _aloni[i][0]))
	var mi := MultiMeshInstance3D.new()
	mi.name = "aloni"
	mi.multimesh = mm
	mi.material_override = _mat_aloni
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 90.0
	add_child(mi)


func _semina_foglie() -> void:
	_mat_foglie = ShaderMaterial.new()
	_mat_foglie.shader = preload("res://shader/foglie_morte.gdshader")
	var q := PlaneMesh.new()
	q.size = Vector2(0.36, 0.085)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = q
	mm.instance_count = 70
	for i in 70:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color(caso.randf(), sqrt(caso.randf()), caso.randf(), caso.randf()))
		mm.set_instance_color(i, [Color(0.21, 0.13, 0.055), Color(0.14, 0.085, 0.040), Color(0.11, 0.125, 0.045), Color(0.27, 0.20, 0.10)][i % 4])
	var mi := MultiMeshInstance3D.new()
	mi.name = "foglie"
	mi.multimesh = mm
	mi.material_override = _mat_foglie
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-19, -1, -19), Vector3(38, 10, 38))
	mi.visibility_range_end = 60.0
	add_child(mi)


# ------------------------------------------------------------------ che cosa sente
## Quanto è vicina a destarsi: 0 dorme, da un quarto in su negli ultimi cinque minuti, 1 è qui.
func _quanto_desta() -> float:
	if finta >= 0.0:
		return finta
	var g = Oggetti.gioco
	if g == null or not is_instance_valid(g) or g.altolivello == null:
		return 0.0
	for b: Dictionary in g.altolivello.segni_boss():
		if b.id == "madre_canne":
			return 1.0 if b.vivo else (0.0 if float(b.tra) > PREAVVISO else lerpf(0.75, 0.25, float(b.tra) / PREAVVISO))
	return 0.0


## Sta lanciando il suo canto?
func _sta_cantando() -> bool:
	var g = Oggetti.gioco
	if g == null or not is_instance_valid(g):
		return false
	for id in g.lanci_nemici:
		var e: Entita = g.ents.get(id)
		if e != null and String(e.info.get("ty", "")) == "madre_canne":
			return true
	return false


func _process(dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or cam.global_position.distance_squared_to(global_position) > 22500.0:
		return
	_guarda -= dt
	if _guarda <= 0.0:
		_guarda = 0.5
		_meta = _quanto_desta()
		_voce.set_meta("forza", lerpf(0.14, 0.46, _desta))
	_desta = _meta if finta >= 0.0 else move_toward(_desta, _meta, dt / 5.0)
	_canta = move_toward(_canta, 1.0 if _desta > 0.9 and _sta_cantando() else 0.0, dt / 0.35)
	_corsa = fposmod(_corsa + dt * lerpf(0.16, 0.50, _desta) * (1.0 + 2.0 * _canta), 1000.0)
	_giro = fposmod(_giro + dt * lerpf(0.14, 0.72, _desta), TAU * 100.0)
	_cade = fposmod(_cade + dt * lerpf(0.050, 0.11, _desta), 1000.0)
	_mat_foglie.set_shader_parameter("giro", _giro)
	_mat_foglie.set_shader_parameter("cade", _cade)
	_mat_foglie.set_shader_parameter("desta", _desta)
	var notte := Tenebra.buio
	_mesh_luce.visible = notte > 0.02 or _desta > 0.01
	if _mesh_luce.visible:
		_mat_luce.set_shader_parameter("corsa", _corsa)
		_mat_luce.set_shader_parameter("desta", _desta)
		_mat_luce.set_shader_parameter("canta", _canta)
	_verde.visible = _desta > 0.02
	if _verde.visible:
		_verde.light_energy = _desta * lerpf(0.7, 2.6, notte) * (0.86 + 0.14 * sin(_corsa * TAU * 2.0) + 0.9 * _canta)
	if absf(_colore - _desta) > 0.004:                         # le candele prendono il suo colore, e poi lo lasciano
		_colore = _desta
		var q := smoothstep(0.0, 0.5, _desta)
		for l: Array in _luci:
			(l[0] as OmniLight3D).light_color = (l[1] as Color).lerp(GIADA, q)
		_mat_aloni.set_shader_parameter("colore", Color(1.0, 0.55, 0.22).lerp(Color(0.30, 0.95, 0.42), q))
