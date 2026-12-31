extends VillaggioAntico
## L'Approdo delle Nebbie (regno del Drago di Giada), rifatto nello stile antico: la nebbia porta a riva le navi e non le lascia più ripartire. Una flotta intera ci è finita contro e chi si è salvato
## ha tirato su il paese con le navi: il fasciame è diventato muro, gli scafi capovolti tetti, gli alberi torri, le vele tende. L'ammiraglia è ancora sopra la porta, incastrata fra le due torri,
## col drago di prua che tiene fra i denti la lanterna. Il colore acceso è uno, il verde del fuoco di sale; qualche lume d'ambra perché il verde conti.

const K := preload("res://script/cantiere.gd")
const SALE := Color(0.35, 1.0, 0.62, 0.85)               # la fiamma verde: l'alfa dice quanto prende il colore
const CHIARO_SALE := Color(0.66, 1.0, 0.84)              # la luce che fa: verde appena, sennò di notte resta solo quello
const FUOCO := Color(1.0, 0.70, 0.40, 0.0)
const CALDO := Color(1.0, 0.70, 0.40)
const PATINA := Color(0.24, 0.80, 0.94)                  # l'osso dipinto di verderame: la polena. Molto azzurro, perché l'avorio e il sole di qui, caldo, ne mangiano: con meno diventava oliva
const VERDE := Color(0.36, 0.95, 0.60)                    # il vetro verde: col suo colore solo, acceso, diventa quasi bianco
# i quattro vetri accesi e la fascia di rame nella mezza tavola in basso di ONDE (tools/antico/villaggio_drago.py)
const VETRO := [Rect2(0.004, 0.504, 0.242, 0.242), Rect2(0.254, 0.504, 0.242, 0.242), Rect2(0.5, 0.5, 0.25, 0.25), Rect2(0.75, 0.5, 0.25, 0.25)]
const ORLO := Rect2(0.0, 0.757, 0.5, 0.108)

var _case := 0
var _polena := {}
var _camini: Array = []              # le bocche che fumano, nel villaggio
var _sagoma: Cantiere                # tutto il paese ridotto all'osso: l'ombra la fa questa, che pesa un trentesimo del resto (i pezzi veri non ne fanno)


## Uno scafo, senza niente di disegnato: dov'è un punto della fiancata. `s` va dalla poppa (0) alla ruota di prua (1), `q` dalla chiglia (0) all'orlo (1), a tavole larghe uguali. La prua guarda +z, la chiglia sta a y = 0.
class Scafo:
	var l := 10.0                # dalla poppa al piede della ruota di prua
	var b := 5.0                 # mezza larghezza all'orlo, dove è più largo
	var h := 5.0                 # dalla chiglia all'orlo
	var prua := 0.35             # da qui in avanti si stringe
	var poppa := 0.0             # fin qui è ancora stretto (0: lo specchio, o il taglio, sta dov'è largo)
	var coda := 1.0              # quanto resta largo in fondo (0: due prue)
	var slancio := 3.0           # di quanto la ruota di prua corre in avanti salendo, e quella di poppa indietro
	var slancio_p := 0.0
	var sella := 1.0             # l'orlo che sale a prua e a poppa
	var sella_p := 0.0
	var alza := 0.5              # la chiglia che sale
	var alza_p := 0.0
	var tondo := Vector2(0.66, 1.7)          # la sezione dove è largo (x e y, in potenze di q): questa è panciuta, (1, 1) è una V dritta
	var aguzzo := Vector2(1.15, 1.02)        # … e a prua: appena concava, che si apre in alto
	var fine := 1.7              # quanto presto si stringe la chiglia
	var piena := 3.2             # … e l'orlo

	func punto(s: float, q: float, lato := 1.0) -> Vector3:
		var fa := clampf((s - prua) / (1.0 - prua), 0.0, 1.0)
		var fp := clampf((poppa - s) / poppa, 0.0, 1.0) if poppa > 0.0 else 0.0
		var e := lerpf(fine, piena, q)
		var largo := b * (1.0 - pow(fa, e)) * (1.0 - (1.0 - coda) * pow(fp, e))
		var m := maxf(smoothstep(0.0, 1.0, fa), smoothstep(0.0, 1.0, fp) * (1.0 - coda))
		var g := tondo.lerp(aguzzo, m)
		var t := pow(q, g.y)
		var basso := alza * pow(fa, 3.0) + alza_p * pow(fp, 3.0)
		return Vector3(lato * largo * pow(q, g.x), lerpf(basso, h + sella * pow(fa, 1.8) + sella_p * pow(fp, 1.8), t), s * l + slancio * pow(t, 1.2) * pow(fa, 1.6) - slancio_p * pow(t, 1.2) * pow(fp, 1.6))

	## La direzione che esce dalla fiancata.
	func verso(s: float, q: float, lato := 1.0) -> Vector3:
		var e := 0.02
		var a := punto(minf(s + e, 1.0), q, lato) - punto(maxf(s - e, 0.0), q, lato)
		var c := punto(s, minf(q + e, 1.0), lato) - punto(s, maxf(q - e, 0.0), lato)
		var n := c.cross(a) * lato
		return n.normalized() if n.length_squared() > 1e-10 else Vector3(lato, 0, 0)

	func fuori(s: float, q: float, lato: float, quanto: float) -> Vector3:
		return punto(s, q, lato) + verso(s, q, lato) * quanto

	## Le altezze `q` che dividono la fiancata in `n` tavole larghe uguali: a passi uguali di `q` quelle contro la chiglia verrebbero larghe il triplo, e la texture ci si stira.
	func tavole(n: int) -> PackedFloat32Array:
		var s := (poppa + prua) * 0.5
		var lungo := PackedFloat32Array([0.0])
		for k in 64:
			lungo.append(lungo[k] + punto(s, pow(k / 64.0, 2.0)).distance_to(punto(s, pow((k + 1) / 64.0, 2.0))))
		var o := PackedFloat32Array([0.0])
		var k := 0
		for j in range(1, n):
			var l := lungo[64] * j / n
			while lungo[k + 1] < l:
				k += 1
			o.append(pow((k + (l - lungo[k]) / (lungo[k + 1] - lungo[k])) / 64.0, 2.0))
		o.append(1.0)
		return o

	## A che altezza dalla chiglia sta la fiancata sopra un punto a `x` dall'asse e a `z` dalla poppa (fuori dallo scafo: l'orlo). Serve ai tetti: è fin dove devono salire i muri.
	func quota(x: float, z: float) -> float:
		var basso := 0.0
		var alto := 1.0
		var s := 0.0
		for i in 14:
			var q := (basso + alto) * 0.5
			s = clampf(z / l, 0.0, 1.0)
			for j in 3:
				s = clampf(s - (punto(s, q).z - z) / l, 0.0, 1.0)
			if punto(s, q).x < x:
				basso = q
			else:
				alto = q
		return punto(s, alto).y


func prepara() -> void:
	_sagoma = Cantiere.new()
	if ResourceLoader.exists("res://modelli/polena.glb"):
		_polena = forme("res://modelli/polena.glb")


func _vesti(c: Cantiere) -> void:
	c.stoffe = [K.BANDIERE, K.BANDIERE]
	c.muso = K.DRAGO
	c.colmi = K.RAME
	c.vampa = SALE
	c.chiarore = CHIARO_SALE


## Fuoco vero (fucina, cucine, candele) o verde di sale: quello che si accende da qui in poi.
func _caldo(c: Cantiere, si := true) -> void:
	c.vampa = FUOCO if si else SALE
	c.chiarore = CALDO if si else CHIARO_SALE


# ------------------------------------------------------------------ pezzi leggeri
## Una trave senza le teste (6 facce → 4): per ghiere, corrimano, costole. Con `fuori` se ne va anche la faccia che guarda dalla parte opposta, quella contro il muro.
func _listello(c: Cantiere, a: Vector3, b: Vector3, lx: float, ly: float, fuori := Vector3.ZERO, strato := K.TRAVE) -> void:
	var lung := a.distance_to(b)
	if lung < 0.01:
		return
	var z := (b - a) / lung
	var x := (Vector3.UP if absf(z.y) < 0.95 else Vector3.BACK).cross(z).normalized()
	var y := z.cross(x)
	var n := [y, x, -y, -x]
	var via := -1
	if fuori != Vector3.ZERO:
		via = 0
		for k in range(1, 4):
			if (n[k] as Vector3).dot(fuori) < (n[via] as Vector3).dot(fuori):
				via = k
	var hx := x * lx * 0.5
	var hy := y * ly * 0.5
	var u := lung * 0.25
	var v := fposmod(a.x * 0.37 + a.y * 0.61 + a.z * 0.29, 0.75)
	for k in 4:
		if k == via:
			continue
		var g: Vector3 = [hy, hx, -hy, -hx][k]
		var r: Vector3 = [-hx, hy, hx, -hy][k]
		var larga: float = (lx if k % 2 == 0 else ly) * 0.25
		c.quadro(b + g - r, b + g + r, a + g + r, a + g - r, strato, PackedVector2Array([Vector2(u, v), Vector2(u, v + larga), Vector2(0, v + larga), Vector2(0, v)]))
		if k == 2:
			c.ombra(0.6, 0.6, 0.6, 0.6)


## Una cima tesa, sottile: quattro facce per pezzo. Rende i punti, per appenderci qualcosa.
func _cima(c: Cantiere, a: Vector3, b: Vector3, freccia := 0.0, r := 0.035, passi := 1, lati := 4) -> Array:
	var fila := []
	for k in passi + 1:
		var t := float(k) / passi
		fila.append(a.lerp(b, t) - Vector3(0, freccia * 4.0 * t * (1.0 - t), 0))
	for k in passi:
		c.palo(fila[k], fila[k + 1], r, r, K.CORDA, lati)
	return fila


## Il coperchio di un prisma a sei facce (`giu`: si guarda da sotto): due facce sole.
func _tappo(c: Cantiere, p: Vector3, r: float, strato: int, giu := true) -> void:
	var q := []
	for k in 6:
		var a := (k - 0.5) * TAU / 6.0
		q.append(p + Vector3(sin(a), 0, cos(a)) * r)
	if giu:
		c.quadro(q[0], q[1], q[2], q[3], strato)
		c.quadro(q[3], q[4], q[5], q[0], strato)
	else:
		c.quadro(q[3], q[2], q[1], q[0], strato)
		c.quadro(q[0], q[5], q[4], q[3], strato)


# ------------------------------------------------------------------ l'ombra
## L'ombra di uno scafo: la stessa nave in una sessantina di facce, appena più stretta, così la pelle vera resta al sole.
func _ombra_scafo(c: Cantiere, v: Scafo, ns := 7, nq := 4) -> void:
	_sagoma._t = c._t
	for lato: float in [-1.0, 1.0]:
		for i in ns:
			for j in nq:
				var s0 := float(i) / ns
				var s1 := float(i + 1) / ns
				var q0 := pow(float(j) / nq, 1.5)
				var q1 := pow(float(j + 1) / nq, 1.5)
				_sagoma.quadro(v.fuori(s1, q1, lato, -0.14), v.fuori(s0, q1, lato, -0.14), v.fuori(s0, q0, lato, -0.14), v.fuori(s1, q0, lato, -0.14), 0)


## L'ombra di un muro, di un pezzo squadrato: `w`, `d` mezze misure, da `y0` a `y1`.
func _ombra_muri(c: Cantiere, w: float, d: float, y0: float, y1: float, m := Vector3.ZERO) -> void:
	_sagoma._t = c._t
	_sagoma.scatola(m + Vector3(0, (y0 + y1) * 0.5, 0), Vector3(w * 2.0 - 0.20, y1 - y0, d * 2.0 - 0.20), 0, "")


## L'ombra di un palo, di una trave, di un'antenna.
func _ombra_palo(c: Cantiere, a: Vector3, b: Vector3, r: float, lati := 4) -> void:
	_sagoma._t = c._t
	_sagoma.palo(a, b, r, r, 0, lati)


## L'ombra di un tetto di `Cantiere.tetto`, coi suoi numeri.
func _ombra_tetto(c: Cantiere, w: float, d: float, y: float, h: float, r: float, alza: float) -> void:
	for k in 4:
		_sagoma._t = c._t * Transform3D(Basis(Vector3.UP, k * PI * 0.5), Vector3.ZERO)
		var g := [w, d, r, 0.0] if k % 2 == 0 else [d, w, 0.0, r]
		var su := func(u: float, t: float) -> Vector3:
			return Cantiere._su_falda(g[0], g[1], g[2], g[3], y - 0.14, h, alza, u, t)
		for u: Array in [[-1.0, -0.7], [-0.7, 0.7], [0.7, 1.0]]:
			for t: Array in [[0.0, 0.4], [0.4, 1.0]]:
				_sagoma.quadro(su.call(u[0], t[1]), su.call(u[1], t[1]), su.call(u[1], t[0]), su.call(u[0], t[0]), 0)


# ------------------------------------------------------------------ gli scafi
## La pelle di uno scafo: `corsi` tavole dalla chiglia all'orlo, ognuna un corso di FASCIAME. Le scelte: `da`, `a` (che pezzo di `s`), `lati`, `marea` (quante tavole coi denti di cane), `passo` (metri fra
## due punti lungo la tavola), `dentro` (anche il rovescio, scuro), `buchi` ([lato, dalla tavola, alla tavola, da s, a s]: le tavole lì mancano, e finiscono spezzate), `salto` (quanto una tavola scavalca quella
## di sotto; `capovolto`: al contrario), `primo` e `ultimo` (quali corsi), `rotto` (di quanto, a caso, le tavole finiscono prima, in fondo e davanti), `luce` (quanto è chiara), `strato`.
func _pelle(c: Cantiere, v: Scafo, corsi: int, o := {}) -> void:
	var da: float = o.get("da", 0.0)
	var a: float = o.get("a", 1.0)
	var passo: float = o.get("passo", 1.3)
	var marea: int = o.get("marea", 2)
	var salto: float = o.get("salto", 0.05)
	var luce: float = o.get("luce", 1.0)
	var strato: int = o.get("strato", K.FASCIAME)
	var rotto: Vector2 = o.get("rotto", Vector2.ZERO)
	var giu := salto if o.get("capovolto", false) else 0.0
	var piedi := 0.0 if o.get("capovolto", false) else salto
	var era := c.tinta
	var righe := v.tavole(corsi)
	var meta := (v.poppa + v.prua) * 0.5
	var larga := v.punto(meta, righe[1]).distance_to(v.punto(meta, 0.0)) * 0.25
	for lato: float in o.get("lati", [-1.0, 1.0]):
		for j in range(int(o.get("primo", 0)), mini(corsi, int(o.get("ultimo", corsi)))):
			var q0 := righe[j]
			var q1 := righe[j + 1]
			var tratti := [Vector2(da + rotto.x * c.caso.randf(), a - rotto.y * c.caso.randf())]
			for b: Array in o.get("buchi", []):
				if b[0] != lato or j < int(b[1]) or j > int(b[2]):
					continue
				var via := Vector2(float(b[3]) + c.caso.randf_range(-0.05, 0.05), float(b[4]) + c.caso.randf_range(-0.05, 0.05))
				var nuovi := []
				for t: Vector2 in tratti:
					nuovi.append(Vector2(t.x, minf(t.y, via.x)))
					nuovi.append(Vector2(maxf(t.x, via.y), t.y))
				tratti = nuovi
			var riga := 7 if j < marea else (6 if j < marea * 2 else (j * 5 + (2 if lato > 0.0 else 0)) % 6)
			var u0 := c.caso.randf()
			for t: Vector2 in tratti:
				if t.y - t.x < 0.012:
					continue
				var n := maxi(1, ceili((t.y - t.x) * (v.l + v.slancio) / passo))
				c.tinta = era * (luce * c.caso.randf_range(0.86, 1.10))
				c.tinta.a = era.a
				for i in n:
					var s0 := lerpf(t.x, t.y, float(i) / n)
					var s1 := lerpf(t.x, t.y, float(i + 1) / n)
					var p := v.fuori(s1, q1, lato, giu)
					var r := v.fuori(s0, q1, lato, giu)
					var g := v.fuori(s0, q0, lato, piedi)
					var m := v.fuori(s1, q0, lato, piedi)
					var ua := u0 + s0 * v.l * 0.25
					var ub := u0 + s1 * v.l * 0.25
					var va := riga * 0.125 + 0.002
					var vb := va + 0.121
					if strato != K.FASCIAME:                     # le altre materie non sono a corsi: distese per quanto sono larghe
						va = -(j + 1) * larga
						vb = -j * larga
					if lato > 0.0:
						c.quadro(p, r, g, m, strato, PackedVector2Array([Vector2(ub, va), Vector2(ua, va), Vector2(ua, vb), Vector2(ub, vb)]))
					else:
						c.quadro(r, p, m, g, strato, PackedVector2Array([Vector2(ua, va), Vector2(ub, va), Vector2(ub, vb), Vector2(ua, vb)]))
					if o.get("dentro", false):
						var via := -0.10
						var pp := v.fuori(s1, q1, lato, via)
						var rr := v.fuori(s0, q1, lato, via)
						var gg := v.fuori(s0, q0, lato, via)
						var mm := v.fuori(s1, q0, lato, via)
						if strato == K.FASCIAME:                     # da dentro le tavole basse sono asciutte: i denti di cane stanno solo fuori
							va = ((j * 5 + 3) % 6) * 0.125 + 0.002
							vb = va + 0.121
						if lato > 0.0:
							c.quadro(rr, pp, mm, gg, strato, PackedVector2Array([Vector2(ua, va), Vector2(ub, va), Vector2(ub, vb), Vector2(ua, vb)]))
						else:
							c.quadro(pp, rr, gg, mm, strato, PackedVector2Array([Vector2(ub, va), Vector2(ua, va), Vector2(ua, vb), Vector2(ub, vb)]))
						c.ombra(0.55, 0.55, 0.45, 0.45)
	c.tinta = era


## Un'ordinata: la costola di legno dentro (o fuori) la fiancata.
func _ordinata(c: Cantiere, v: Scafo, s: float, q0: float, q1: float, lato: float, g := 0.28, dentro := 0.22, strato := K.TRAVE, passi := 6) -> void:
	for k in passi:
		var a := v.fuori(s, lerpf(q0, q1, float(k) / passi), lato, -dentro)
		var b := v.fuori(s, lerpf(q0, q1, float(k + 1) / passi), lato, -dentro)
		_listello(c, a - (b - a) * 0.04, b + (b - a) * 0.04, g, g, v.verso(s, lerpf(q0, q1, (k + 0.5) / passi), lato) * (-1.0 if dentro > 0.0 else 1.0), strato)


## Una cinta: una trave che segue la fiancata a una certa altezza `q`, da `s0` a `s1`.
func _cinta(c: Cantiere, v: Scafo, q: float, s0: float, s1: float, lato: float, lx := 0.30, ly := 0.30, strato := K.TRAVE, fuori := 0.10, passo := 1.4, su := 0.0) -> void:
	var n := maxi(1, ceili((s1 - s0) * (v.l + v.slancio) / passo))
	var alto := Vector3(0, su, 0)
	for k in n:
		var a := v.fuori(lerpf(s0, s1, float(k) / n), q, lato, fuori) + alto
		var b := v.fuori(lerpf(s0, s1, float(k + 1) / n), q, lato, fuori) + alto
		_listello(c, a, b + (b - a) * 0.03, lx, ly, v.verso(lerpf(s0, s1, (k + 0.5) / n), q, lato) if q < 0.97 else Vector3.ZERO, strato)


## Una fascia dipinta sopra il fasciame, fra due altezze: il fregio di onde, le lastre di rame.
func _nastro(c: Cantiere, v: Scafo, q0: float, q1: float, s0: float, s1: float, lato: float, strato := K.ONDE, alta := 0.5, fuori := 0.07, passo := 1.4) -> void:
	var n := maxi(1, ceili((s1 - s0) * (v.l + v.slancio) / passo))
	for k in n:
		var sa := lerpf(s0, s1, float(k) / n)
		var sb := lerpf(s0, s1, float(k + 1) / n)
		var p := [v.fuori(sb, q1, lato, fuori), v.fuori(sa, q1, lato, fuori), v.fuori(sa, q0, lato, fuori), v.fuori(sb, q0, lato, fuori)]
		var u := [sb * v.l * 0.25, sa * v.l * 0.25]
		if lato > 0.0:
			c.quadro(p[0], p[1], p[2], p[3], strato, PackedVector2Array([Vector2(-u[0], 0.0), Vector2(-u[1], 0.0), Vector2(-u[1], alta), Vector2(-u[0], alta)]))
		else:
			c.quadro(p[1], p[0], p[3], p[2], strato, PackedVector2Array([Vector2(u[1], 0.0), Vector2(u[0], 0.0), Vector2(u[0], alta), Vector2(u[1], alta)]))


## La chiglia da `s0` a `s1`.
func _chiglia(c: Cantiere, v: Scafo, s0: float, s1: float, g := 0.5, strato := K.TRAVE) -> void:
	var n := maxi(2, ceili((s1 - s0) * v.l / 1.3))
	for k in n:
		_listello(c, v.punto(lerpf(s0, s1, float(k) / n), 0.0) - Vector3(0, g * 0.30, 0), v.punto(lerpf(s0, s1, float(k + 1) / n), 0.0) - Vector3(0, g * 0.30, 0), g, g, Vector3.DOWN, strato)


## La ruota di prua (`s` 1) o di poppa (`s` 0), dalla chiglia fin sopra l'orlo.
func _ruota(c: Cantiere, v: Scafo, s: float, g := 0.5, strato := K.TRAVE, sopra := 0.5) -> void:
	var fila := []
	for k in 8:
		fila.append(v.punto(s, k / 7.0) + Vector3(0, 0, g * (0.18 if s > 0.5 else -0.18)))
	fila[0] -= Vector3(0, g * 0.3, 0)
	fila.append(fila[7] + (fila[7] - fila[6]).normalized() * sopra)
	for k in 7:
		_listello(c, fila[k], fila[k + 1] + (fila[k + 1] - fila[k]) * 0.04, g, g * 1.15, Vector3(0, 0, 1.0 if s > 0.5 else -1.0), strato)
	c.trave(fila[7], fila[8], g, g * 1.15, strato)


## Una paratia: la sezione dello scafo chiusa a una certa `s`. Guarda la poppa (`avanti`: la prua).
func _paratia(c: Cantiere, v: Scafo, s: float, strato: int, avanti := false, q0 := 0.0, q1 := 1.0, passi := 8) -> void:
	for k in passi:
		var a := lerpf(q0, q1, float(k) / passi)
		var b := lerpf(q0, q1, float(k + 1) / passi)
		var l := 1.0 if not avanti else -1.0
		c.quadro(v.punto(s, b, l), v.punto(s, b, -l), v.punto(s, a, -l), v.punto(s, a, l), strato)


# ------------------------------------------------------------------ i tetti: scafi a pancia in su
## Uno scafo capovolto a fare da tetto: `o` è il mezzo della gronda, `giro` dove guarda la prua. Le scelte in più sono quelle di `_pelle`; `verringola`: la cinta a mezza falda; `corde`: dove passa una corda con
## le pietre appese, che di qui il vento porta via anche le barche.
func _tetto(c: Cantiere, v: Scafo, o: Vector3, giro: float, corsi := 9, scelte := {}, corde := []) -> void:
	var t := c._t
	c._t = t * Transform3D(Basis(Vector3.UP, giro) * Basis(Vector3.BACK, PI), o + Vector3(0, v.h, 0)) * Transform3D(Basis(), Vector3(0, 0, -v.l * 0.5))
	c.grande = true
	var s := {"marea": 1, "passo": 1.5, "salto": 0.06, "capovolto": true, "dentro": true}
	s.merge(scelte, true)
	_pelle(c, v, corsi, s)
	_ombra_scafo(c, v)
	for lato: float in [-1.0, 1.0]:
		_cinta(c, v, 1.0, 0.0, 1.0, lato, 0.30, 0.26, K.TRAVE, 0.03, 1.6)
		if scelte.get("verringola", true):
			_cinta(c, v, 0.52, 0.0, 0.985, lato, 0.20, 0.18, K.TRAVE, 0.08, 1.6)
	_chiglia(c, v, 0.0, 1.0, 0.38)
	_ruota(c, v, 1.0, 0.38, K.TRAVE, 0.12)
	if v.coda < 0.5:
		_ruota(c, v, 0.0, 0.38, K.TRAVE, 0.12)
	for x: float in corde:
		var fila := []
		for k in 13:
			var u := absf(k - 6.0) / 6.0
			fila.append(v.fuori(x, minf(u, 1.0), -1.0 if k < 6 else 1.0, 0.13) if k != 6 else v.punto(x, 0.0) - Vector3(0, 0.36, 0))
		for k in 12:
			c.palo(fila[k], fila[k + 1], 0.05, 0.05, K.CORDA, 5)
		for lato: float in [-1.0, 1.0]:
			var p: Vector3 = fila[0 if lato < 0.0 else 12]
			c.palo(p, p + Vector3(0, 0.34, 0), 0.04, 0.04, K.CORDA, 4)
			c.prisma(p + Vector3(0, 0.30, 0), 0.14, 0.20, 0.0, 0.16, K.PIETRA, 6, 0.0, -1, true)
			c.prisma(p + Vector3(0, 0.46, 0), 0.20, 0.12, 0.0, 0.16, K.PIETRA, 6, 0.0, K.PIETRA)
	c.grande = false
	c._t = t


## Quanto è alto il rovescio dei tetti sopra un punto della casa. `tetti`: [scafo, mezzo della gronda, giro].
func _sotto(tetti: Array, p: Vector3) -> float:
	var y := -INF
	for t: Array in tetti:
		var v: Scafo = t[0]
		var o: Vector3 = t[1]
		var r := (p - o).rotated(Vector3.UP, -float(t[2]))
		y = maxf(y, o.y + v.h - v.quota(absf(r.x), r.z + v.l * 0.5))
	return y


## Le quattro pareti da `y0` fin dentro il tetto: fra il muro e lo scafo non resta aria. `m` è il mezzo della casa.
func _pareti(c: Cantiere, tetti: Array, w: float, d: float, y0: float, strato: int, m := Vector3.ZERO, sopra := 0.45) -> void:
	var t := c._t
	for k in 4:
		var g := Transform3D(Basis(Vector3.UP, k * PI * 0.5), m)
		c._t = t * g
		var l := w if k % 2 == 0 else d
		var z := d if k % 2 == 0 else w
		for i in 10:
			var x0 := lerpf(-l, l, i / 10.0)
			var x1 := lerpf(-l, l, (i + 1) / 10.0)
			var a := maxf(_sotto(tetti, g * Vector3(x0, 0, z)) - 0.10, y0 + 0.02)
			var b := maxf(_sotto(tetti, g * Vector3(x1, 0, z)) - 0.10, y0 + 0.02)
			var uv := PackedVector2Array()
			if strato == K.FASCIAME:
				uv = PackedVector2Array([Vector2(x0 * 0.25 + k * 0.37, _corso(a - y0)), Vector2(x1 * 0.25 + k * 0.37, _corso(b - y0)), Vector2(x1 * 0.25 + k * 0.37, 0.747), Vector2(x0 * 0.25 + k * 0.37, 0.747)])
			c.quadro(Vector3(x0, a, z), Vector3(x1, b, z), Vector3(x1, y0, z), Vector3(x0, y0, z), strato, uv)
			c.ombra(sopra, sopra, 1.0, 1.0)
	c._t = t


## Il fasciame su un muro: i due corsi di sotto della texture hanno le alghe e i denti di cane, e stanno bene soltanto in acqua.
static func _corso(alto: float) -> float:
	return 0.747 - alto * 0.24


## Quattro pareti dritte di fasciame, con l'ombra in fondo e sotto la gronda.
func _assito(c: Cantiere, w: float, d: float, y0: float, y1: float, m := Vector3.ZERO, sotto := 0.72, sopra := 0.8) -> void:
	_attorno(c, w, d, func(k: int, z: float) -> void:
		var l := w if k % 2 == 0 else d
		c.quadro(Vector3(-l, y1, z), Vector3(l, y1, z), Vector3(l, y0, z), Vector3(-l, y0, z), K.FASCIAME,
				PackedVector2Array([Vector2(-l * 0.25 + k * 0.4, _corso(y1 - y0)), Vector2(l * 0.25 + k * 0.4, _corso(y1 - y0)), Vector2(l * 0.25 + k * 0.4, 0.747), Vector2(-l * 0.25 + k * 0.4, 0.747)]))
		c.ombra(sopra, sopra, sotto, sotto), m)


## Una vela a stecche tesa fra quattro angoli (in alto a sinistra e a destra, in basso a destra e a sinistra), con la pancia. `rotta`: per ogni telo fra due stecche, quanto ne resta in ogni punto (0-1);
## dove manca, quello che c'è pende dalla stecca di sopra e si muove.
func _vela(c: Cantiere, angoli: Array, teli: int, pancia: float, rotta := {}, nx := 8, stecca := 0.075) -> void:
	var su := func(u: float, w: float) -> Vector3:
		var p: Vector3 = (angoli[0] as Vector3).lerp(angoli[1], u).lerp((angoli[3] as Vector3).lerp(angoli[2], u), w)
		var n: Vector3 = ((angoli[1] as Vector3) - angoli[0]).cross((angoli[0] as Vector3) - angoli[3]).normalized()
		return p + n * pancia * sin(PI * u) * (0.45 + 0.55 * sin(PI * minf(w * 1.15, 1.0)))
	var larga: float = (angoli[0] as Vector3).distance_to(angoli[1]) * 0.25
	for j in teli:
		var resta: Array = rotta.get(j, [])
		for i in nx:
			var u0 := float(i) / nx
			var u1 := float(i + 1) / nx
			var f0 := 1.0 if resta.is_empty() else float(resta[i])
			var f1 := 1.0 if resta.is_empty() else float(resta[i + 1])
			if f0 < 0.02 and f1 < 0.02:
				continue
			var a: Vector3 = su.call(u0, float(j) / teli)
			var b: Vector3 = su.call(u1, float(j) / teli)
			var g: Vector3 = su.call(u1, (j + f1) / teli)
			var d: Vector3 = su.call(u0, (j + f0) / teli)
			var uv := PackedVector2Array([Vector2(u0 * larga, j * 0.25), Vector2(u1 * larga, j * 0.25), Vector2(u1 * larga, (j + f1) * 0.25), Vector2(u0 * larga, (j + f0) * 0.25)])
			var m0 := 0.0 if f0 > 0.98 else 0.9 * f0
			var m1 := 0.0 if f1 > 0.98 else 0.9 * f1
			c.quadro(a, b, g, d, K.VELA, uv)
			c.appeso(0.0, 0.0, m1, m0)
			c.quadro(b, a, d, g, K.VELA, PackedVector2Array([uv[1], uv[0], uv[3], uv[2]]))
			c.ombra(0.8, 0.8, 0.8, 0.8)
			c.appeso(0.0, 0.0, m0, m1)
	_sagoma._t = c._t
	for j in teli:
		var resta: Array = rotta.get(j, [])
		for i in 2:
			var f := 1.0
			if not resta.is_empty():                             # la parte strappata: quanto ne resta in media
				f = 0.0
				for k in range(i * nx / 2, (i + 1) * nx / 2):
					f += float(resta[k]) * 2.0 / nx
			_sagoma.quadro(su.call(i * 0.5, float(j) / teli), su.call((i + 1) * 0.5, float(j) / teli), su.call((i + 1) * 0.5, (j + f) / teli), su.call(i * 0.5, (j + f) / teli), 0)
	for j in teli + 1:
		var r := stecca * (2.2 if j == 0 else 1.0)
		for i in 4:
			c.palo(su.call(i / 4.0 - (0.03 if i == 0 else 0.0), float(j) / teli), su.call((i + 1) / 4.0 + (0.03 if i == 3 else 0.0), float(j) / teli), r, r, K.TRAVE, 5)


# ------------------------------------------------------------------ la roba di bordo
## Un giro di vetri accesi attorno a `p`: raggio `r0` all'altezza `y0`, `r1` a `y1` (0 verde, 1 ambra).
func _vetri(c: Cantiere, p: Vector3, r0: float, r1: float, y0: float, y1: float, quale: int, forza: float, lati := 6) -> void:
	var era := c.tinta
	c.tinta = Color(VERDE, forza) if quale == 0 else Color(1, 1, 1, forza)
	var z: Rect2 = VETRO[quale]
	for k in lati:
		var a := (k - 0.5) * TAU / lati
		var b := (k + 0.5) * TAU / lati
		var da := Vector3(sin(a), 0, cos(a))
		var fa := Vector3(sin(b), 0, cos(b))
		c.quadro(p + da * r1 + Vector3(0, y1, 0), p + fa * r1 + Vector3(0, y1, 0), p + fa * r0 + Vector3(0, y0, 0), p + da * r0 + Vector3(0, y0, 0), K.ONDE,
				PackedVector2Array([z.position, Vector2(z.end.x, z.position.y), z.end, Vector2(z.position.x, z.end.y)]))
	c.tinta = era


## Una lanterna di bordo appesa a `p`: cappello e fondo di rame, vetro (0 verde, 1 ambra), le stecche della gabbia. Alta un metro per `m`.
func _bordo(c: Cantiere, p: Vector3, quale := 0, m := 1.0, forza := 1.5) -> void:
	c.palo(p, p - Vector3(0, 0.12, 0) * m, 0.022 * m, 0.022 * m, K.FERRO, 3)
	c.prisma(p - Vector3(0, 0.34, 0) * m, 0.27 * m, 0.05 * m, 0.0, 0.24 * m, K.RAME, 6, 1.0)
	c.prisma(p - Vector3(0, 0.39, 0) * m, 0.28 * m, 0.29 * m, 0.0, 0.06 * m, K.RAME, 6, 1.0)
	_tappo(c, p - Vector3(0, 0.39, 0) * m, 0.28 * m, K.RAME)
	var su := p - Vector3(0, 0.38, 0) * m
	var giu := p - Vector3(0, 0.86, 0) * m
	_vetri(c, p, 0.18 * m, 0.22 * m, -0.86 * m, -0.38 * m, quale, forza)
	for k in 6:                                              # le stecche della gabbia: una faccia sola, girata in fuori
		var a := (k - 0.5) * TAU / 6.0
		var da := Vector3(sin(a), 0, cos(a)) * m
		var l := Vector3(cos(a), 0, -sin(a)) * 0.024 * m
		c.quadro(su + da * 0.235 - l, su + da * 0.235 + l, giu + da * 0.195 + l, giu + da * 0.195 - l, K.FERRO)
	c.prisma(p - Vector3(0, 0.96, 0) * m, 0.12 * m, 0.24 * m, 0.0, 0.11 * m, K.RAME, 6, 1.0)
	_tappo(c, p - Vector3(0, 0.96, 0) * m, 0.12 * m, K.RAME)


## Una pallina che fa luce: gli occhi della polena, i galleggianti di vetro.
func _biglia(c: Cantiere, p: Vector3, r: float, quale := 0, forza := 1.7, lati := 8) -> void:
	var era := c.tinta
	c.tinta = Color(VERDE, forza) if quale in [0, 3] else Color(1, 1, 1, forza)
	var z: Rect2 = VETRO[quale]
	var cerchi := [Vector2(0.0, 1.0), Vector2(0.92, 0.45), Vector2(0.92, -0.45), Vector2(0.0, -1.0)]
	for j in 3:
		var su: Vector2 = cerchi[j] * r
		var giu: Vector2 = cerchi[j + 1] * r
		for k in lati:
			var a := TAU * k / lati
			var b := TAU * (k + 1) / lati
			var da := Vector3(sin(a), 0, cos(a))
			var fa := Vector3(sin(b), 0, cos(b))
			var v0 := z.position.y + z.size.y * j / 3.0
			var v1 := z.position.y + z.size.y * (j + 1) / 3.0
			c.quadro(p + da * su.x + Vector3(0, su.y, 0), p + fa * su.x + Vector3(0, su.y, 0), p + fa * giu.x + Vector3(0, giu.y, 0), p + da * giu.x + Vector3(0, giu.y, 0), K.ONDE,
					PackedVector2Array([Vector2(z.position.x, v0), Vector2(z.end.x, v0), Vector2(z.end.x, v1), Vector2(z.position.x, v1)]))
	c.tinta = era


## Un anello nel piano xy, col mezzo in `o`.
func _cerchio(c: Cantiere, o: Vector3, r := 0.28, g := 0.05, strato := K.BRONZO, lati := 10) -> void:
	for k in lati:
		var a := TAU * k / lati
		var b := TAU * (k + 1.12) / lati
		c.palo(o + Vector3(sin(a), cos(a), 0) * r, o + Vector3(sin(b), cos(b), 0) * r, g, g, strato, 5)


## Un oblò: la ghiera di rame e il vetro acceso (2 ambra, 3 verde; `forza` bassa: dentro non c'è nessuno).
func _oblo(c: Cantiere, x: float, y: float, r: float, z: float, quale := 2, forza := 1.1) -> void:
	var m: Vector2 = (VETRO[quale] as Rect2).get_center()
	var era := c.tinta
	c.tinta = Color(VERDE, forza) if quale == 3 else Color(1, 1, 1, forza)
	var o := Vector3(x, y, z + 0.03)
	for k in 5:
		var fila := PackedVector3Array([o])
		var uv := PackedVector2Array([m])
		for i in 3:
			var a := TAU * (k * 2 + i) / 10.0
			fila.append(o + Vector3(sin(a), cos(a), 0) * r)
			uv.append(m + Vector2(sin(a), -cos(a)) * 0.121)
		c.quadro(fila[0], fila[1], fila[2], fila[3], K.ONDE, uv)
	c.tinta = era
	for k in 10:
		var a := TAU * k / 10.0
		var b := TAU * (k + 1) / 10.0
		var da := Vector3(sin(a), cos(a), 0)
		var fa := Vector3(sin(b), cos(b), 0)
		var su := Vector3(0, 0, r * 0.17)
		var giu := Vector3(0, 0, -0.03)
		c.quadro(o + da * r * 1.06 + su, o + fa * r * 1.06 + su, o + fa * r * 0.90, o + da * r * 0.90, K.RAME, PackedVector2Array([Vector2(k * 0.1, 0.05), Vector2(k * 0.1 + 0.1, 0.05), Vector2(k * 0.1 + 0.1, 0.10), Vector2(k * 0.1, 0.10)]))
		c.ombra(1.15, 1.15, 0.7, 0.7)
		c.quadro(o + da * r * 1.20 + giu, o + fa * r * 1.20 + giu, o + fa * r * 1.06 + su, o + da * r * 1.06 + su, K.RAME, PackedVector2Array([Vector2(k * 0.1, 0.0), Vector2(k * 0.1 + 0.1, 0.0), Vector2(k * 0.1 + 0.1, 0.05), Vector2(k * 0.1, 0.05)]))
		c.ombra(0.6, 0.6, 1.0, 1.0)


## Una balaustra lungo una fila di punti: colonnine tornite, corrimano, il pomo dove gira.
func _balaustra(c: Cantiere, punti: Array, h := 0.85, strato := K.TRAVE, tornita := false) -> void:
	for i in punti.size() - 1:
		var a: Vector3 = punti[i]
		var b: Vector3 = punti[i + 1]
		var su := Vector3(0, h, 0)
		var piu := (b - a).normalized() * 0.06
		_listello(c, a + su - piu, b + su + piu, 0.18, 0.13, Vector3.ZERO, strato)
		_listello(c, a + Vector3(0, 0.12, 0), b + Vector3(0, 0.12, 0), 0.12, 0.10, Vector3.ZERO, strato)
		var n := maxi(1, roundi(a.distance_to(b) / 0.42))
		for k in range(1, n):
			var p := a.lerp(b, float(k) / n)
			if not tornita:                                      # da sotto e da lontano non cambia niente
				c.palo(p + Vector3(0, 0.12, 0), p + su, 0.052, 0.052, strato, 4)
				continue
			c.palo(p + Vector3(0, 0.12, 0), p + Vector3(0, h * 0.42, 0), 0.030, 0.066, strato, 4)
			c.palo(p + Vector3(0, h * 0.42, 0), p + su, 0.066, 0.030, strato, 4)
	for p: Vector3 in punti:
		c.trave(p - Vector3(0, 0.05, 0), p + Vector3(0, h + 0.14, 0), 0.17, 0.17, strato)
		c.prisma(p + Vector3(0, h + 0.14, 0), 0.11, 0.02, 0.0, 0.16, K.RAME, 4, 1.0)


## Il fanale di poppa: sta in piedi su `p`, coi vetri che si aprono salendo e la cupola di rame. Alto un metro e mezzo per `m`.
func _fanale(c: Cantiere, p: Vector3, m := 1.0, quale := 0, forza := 1.8) -> void:
	c.prisma(p, 0.09 * m, 0.26 * m, 0.0, 0.20 * m, K.RAME, 8, 1.0, -1, true)
	_vetri(c, p, 0.24 * m, 0.42 * m, 0.20 * m, 0.95 * m, quale, forza, 8)
	for k in 8:
		var a := (k - 0.5) * TAU / 8.0
		var da := Vector3(sin(a), 0, cos(a)) * m
		c.trave(p + da * 0.26 + Vector3(0, 0.18 * m, 0), p + da * 0.45 + Vector3(0, 0.98 * m, 0), 0.05 * m, 0.05 * m, K.RAME)
	c.prisma(p, 0.50 * m, 0.50 * m, 0.94 * m, 1.02 * m, K.RAME, 8, 1.0, -1, true)
	c.prisma(p, 0.52 * m, 0.36 * m, 1.02 * m, 1.20 * m, K.SCAGLIE, 8, 1.0)
	c.prisma(p, 0.36 * m, 0.10 * m, 1.20 * m, 1.36 * m, K.SCAGLIE, 8, 1.0)
	c.prisma(p, 0.10 * m, 0.015 * m, 1.36 * m, 1.66 * m, K.BRONZO, 6, 1.0)


## Una catena di maglie grosse lungo una fila di punti (di `c.corda`, o a mano): di traverso e di piatto, una sì e una no.
func _maglie(c: Cantiere, punti: Array, lunga := 0.42, g := 0.055) -> void:
	var giro := 0
	for i in punti.size() - 1:
		var a: Vector3 = punti[i]
		var b: Vector3 = punti[i + 1]
		var n := maxi(1, roundi(a.distance_to(b) / lunga))
		for k in n:
			var p := a.lerp(b, (k - 0.14) / n)
			var q := a.lerp(b, (k + 1.14) / n)
			var z := (q - p).normalized()
			var x := (Vector3.BACK if absf(z.y) > 0.7 else Vector3.UP).cross(z).normalized()
			if giro % 2 == 1:
				x = z.cross(x)
			x *= lunga * 0.25
			c.palo(p + x, q + x, g, g, K.FERRO, 4)
			c.palo(p - x, q - x, g, g, K.FERRO, 4)
			c.palo(p + x * 1.25, p - x * 1.25, g, g, K.FERRO, 4)
			c.palo(q + x * 1.25, q - x * 1.25, g, g, K.FERRO, 4)
			giro += 1


## Un'ancora: la croce sta in `o`, il fuso sale lungo y (quattro metri e mezzo per `m`), i bracci si aprono lungo x. `calda`: i bracci sono ancora rossi di forgia.
func _ancora(c: Cantiere, m := 1.0, ceppo := true, calda := false) -> void:
	c.trave(Vector3(0, -0.12, 0) * m, Vector3(0, 2.3, 0) * m, 0.40 * m, 0.34 * m, K.FERRO)
	c.trave(Vector3(0, 2.3, 0) * m, Vector3(0, 4.5, 0) * m, 0.32 * m, 0.27 * m, K.FERRO)
	var da := c._v.size()
	if calda:
		c.trave(Vector3(0, -0.13, 0) * m, Vector3(0, 1.1, 0) * m, 0.43 * m, 0.37 * m, K.FERRO)
	c.prisma(Vector3(0, -0.10, 0) * m, 0.12 * m, 0.34 * m, -0.24 * m, 0.0, K.FERRO, 6, 0.0, -1, true)
	for s: float in [-1.0, 1.0]:
		c.curva([Vector3(0, 0.02, 0) * m, Vector3(s * 0.85, 0.14, 0) * m, Vector3(s * 1.52, 0.62, 0) * m, Vector3(s * 1.92, 1.50, 0) * m], [0.25 * m, 0.22 * m, 0.17 * m, 0.03 * m], K.FERRO, 6, 3)
		# la patta: una lama larga un metro, di piatto contro il fondo
		var punta := Vector3(s * 1.90, 1.62, 0) * m
		var via := Vector3(s * 0.34, 0.94, 0)
		var fuori := Vector3(s * 0.94, -0.34, 0)
		for l: float in [-1.0, 1.0]:
			var a := punta - via * 1.02 * m + Vector3(0, 0, l * 0.44) * m - fuori * 0.10 * m
			var b := punta - via * 0.95 * m - fuori * 0.02 * m
			for lato: float in [-1.0, 1.0]:
				var dove := -fuori * (0.16 * m) + fuori * 0.045 * m * lato
				if l * lato * s > 0.0:
					c.quadro(punta + dove, a + dove, b + dove, punta + dove, K.FERRO)
				else:
					c.quadro(punta + dove, b + dove, a + dove, punta + dove, K.FERRO)
			c.trave(punta - fuori * 0.16 * m, a - fuori * 0.16 * m, 0.09 * m, 0.10 * m, K.FERRO)
	if calda:
		_rovente(c, da, c._t * (Vector3(0, 0.1, 0) * m), 2.2 * m)
	if ceppo:
		for s: float in [-1.0, 1.0]:
			c.trave(Vector3(0, 3.92, 0) * m, Vector3(0, 3.92, s * 0.72) * m, 0.46 * m, 0.46 * m, K.TRAVE)
			c.trave(Vector3(0, 3.92, s * 0.72) * m, Vector3(0, 3.92, s * 1.42) * m, 0.34 * m, 0.34 * m, K.TRAVE)
			c.trave(Vector3(0, 3.92, s * 0.62) * m, Vector3(0, 3.92, s * 0.74) * m, 0.52 * m, 0.52 * m, K.FERRO)
			c.trave(Vector3(0, 3.92, s * 1.20) * m, Vector3(0, 3.92, s * 1.30) * m, 0.40 * m, 0.40 * m, K.FERRO)
	_cerchio(c, Vector3(0, 4.86, 0) * m, 0.40 * m, 0.085 * m, K.FERRO)


## Ferro uscito adesso dal fuoco: i pezzi messi da `da` in poi fanno luce da sé, gialli vicino a `o` e rosso cupo a `r` metri da lì. Con la brace, su un pezzo sottile, si vedeva una fila di trattini.
func _rovente(c: Cantiere, da: int, o: Vector3, r: float) -> void:
	var z: Rect2 = VETRO[1]
	for i in range(da, c._v.size()):
		var k := clampf(c._v[i].distance_to(o) / r, 0.0, 1.0)
		c._c[i] = Color(Color(1.0, 0.50, 0.15).lerp(Color(0.72, 0.09, 0.02), k), lerpf(1.7, 0.9, k))
		c._u[i] = z.position + z.size * 0.5
		c._u2[i] = Vector2(K.ONDE, c._u2[i].y)


## Una rete tesa fra due punti, che pende: `alta` metri, coi galleggianti di vetro sull'orlo di sotto. `muove`: quanto la muove il vento.
func _rete(c: Cantiere, a: Vector3, b: Vector3, alta: float, freccia := 0.4, sbuffo := Vector3.ZERO, galle := 5, muove := 0.25) -> void:
	var nx := maxi(3, roundi(a.distance_to(b) / 0.9))
	var ny := maxi(2, roundi(alta / 0.9))
	var su := func(u: float, w: float) -> Vector3:
		return a.lerp(b, u) - Vector3(0, freccia * 4.0 * u * (1.0 - u) * (1.0 - w * 0.25) + alta * w, 0) + sbuffo * sin(PI * w * 0.75) * (0.55 + 0.45 * sin(PI * u))
	var k := a.distance_to(b) * 0.36
	for i in nx:
		for j in ny:
			var u0 := float(i) / nx
			var u1 := float(i + 1) / nx
			var w0 := float(j) / ny
			var w1 := float(j + 1) / ny
			var uv := PackedVector2Array([Vector2(u0 * k, w0 * alta * 0.36), Vector2(u1 * k, w0 * alta * 0.36), Vector2(u1 * k, w1 * alta * 0.36), Vector2(u0 * k, w1 * alta * 0.36)])
			c.quadro(su.call(u0, w0), su.call(u1, w0), su.call(u1, w1), su.call(u0, w1), K.RETE, uv)
			c.appeso(muove * w0, muove * w0, muove * w1, muove * w1)
			c.quadro(su.call(u1, w0), su.call(u0, w0), su.call(u0, w1), su.call(u1, w1), K.RETE, PackedVector2Array([uv[1], uv[0], uv[3], uv[2]]))
			c.appeso(muove * w0, muove * w0, muove * w1, muove * w1)
	for i in nx:
		c.palo(su.call(float(i) / nx, 0.0), su.call(float(i + 1) / nx, 0.0), 0.035, 0.035, K.CORDA, 4)
	for i in galle:
		_biglia(c, su.call((i + 0.5) / galle, 1.0) - Vector3(0, 0.05, 0), 0.13 + 0.03 * (i % 2), 0 if i % 3 else 1, 0.75, 6)


## Un pesce appeso per la coda a `p`.
func _pesce(c: Cantiere, p: Vector3, m := 0.5, giro := 0.0, colore := Color(0.72, 0.80, 0.80)) -> void:
	var era := c.tinta
	c.tinta = colore
	var x := Vector3(cos(giro), 0, sin(giro))
	var z := Vector3(-x.z, 0, x.x)
	c.quadro(p - x * 0.13 * m, p + x * 0.13 * m, p - Vector3(0, 0.20 * m, 0), p - x * 0.13 * m, K.OSSO)           # la coda
	c.quadro(p + x * 0.13 * m, p - x * 0.13 * m, p - Vector3(0, 0.20 * m, 0), p + x * 0.13 * m, K.OSSO)
	var prof := [[0.16, 0.03], [0.45, 0.15], [0.80, 0.14], [1.0, 0.03]]
	var giro_ := [x, z * 0.42, -x, -z * 0.42]
	for j in 3:
		var su := p - Vector3(0, float(prof[j][0]) * m, 0)
		var giu := p - Vector3(0, float(prof[j + 1][0]) * m, 0)
		var ra: float = float(prof[j][1]) * m
		var rb: float = float(prof[j + 1][1]) * m
		for k in 4:
			var a: Vector3 = giro_[k]
			var b: Vector3 = giro_[(k + 1) % 4]
			c.quadro(su + b * ra, su + a * ra, giu + a * rb, giu + b * rb, K.OSSO, PackedVector2Array([Vector2(0.6 + 0.03 * k, 0.1 * j), Vector2(0.63 + 0.03 * k, 0.1 * j), Vector2(0.63 + 0.03 * k, 0.1 * j + 0.1), Vector2(0.6 + 0.03 * k, 0.1 * j + 0.1)]))
	c.tinta = era


## Una fila di pesci stesi ad asciugare fra due punti.
func _pesci(c: Cantiere, a: Vector3, b: Vector3, quanti: int, m := 0.55, colore := Color(0.72, 0.80, 0.80), freccia := 0.10) -> void:
	_cima(c, a, b, freccia, 0.022, 6)
	for k in quanti:
		var t := (k + 0.5) / quanti
		_pesce(c, a.lerp(b, t) - Vector3(0, freccia * 4.0 * t * (1.0 - t) - 0.02, 0), m * (0.85 + 0.12 * (k % 3)), k * 1.7, colore)


## Un remo da `a` (l'impugnatura) a `b` (la pala).
func _remo(c: Cantiere, a: Vector3, b: Vector3) -> void:
	var m := a.lerp(b, 0.72)
	c.palo(a, m, 0.040, 0.045, K.TRAVE, 6)
	c.trave(m, b, 0.24, 0.05, K.RITTE)


## Una conchiglia a ventaglio, posata a `p`.
func _conchiglia(c: Cantiere, p: Vector3, m := 0.16, giro := 0.0) -> void:
	var t := c._t
	c._t = t * Transform3D(Basis(Vector3.UP, giro) * Basis(Vector3.RIGHT, -0.9), p)
	for k in 6:
		var a := lerpf(-1.15, 1.15, k / 6.0)
		var b := lerpf(-1.15, 1.15, (k + 1) / 6.0)
		var h := 0.16 * m
		c.quadro(Vector3(sin(a), cos(a), 0) * m + Vector3(0, 0, h * (k % 2)), Vector3(sin(b), cos(b), 0) * m + Vector3(0, 0, h * ((k + 1) % 2)), Vector3(0, 0, h * 1.6), Vector3(0, 0, h * 1.6), K.OSSO)
	c._t = t


## Una cima arrotolata per terra.
func _rotolo(c: Cantiere, o: Vector3, r := 0.34, giri := 3) -> void:
	for j in giri:
		var f := r * (1.0 - 0.10 * j)
		c.prisma(o, f, f * 0.98, 0.02 + 0.13 * j, 0.15 + 0.13 * j, K.CORDA, 10, 2.0)
		c.prisma(o, f * 0.96, 0.10, 0.15 + 0.13 * j, 0.10 + 0.13 * j, K.CORDA, 10, 2.0)


## Una cima a matassa, appesa a un chiodo contro un muro: `o` è il mezzo.
func _matassa(c: Cantiere, o: Vector3, r := 0.36) -> void:
	for j in 2:
		var f := r * (1.0 - 0.20 * j)
		var fila := []
		for k in 10:
			var a := TAU * k / 9.0
			fila.append(o + Vector3(sin(a) * f * 0.86, cos(a) * f * (1.0 if cos(a) > 0.0 else 1.18), 0.05 * j))
		for k in 9:
			c.palo(fila[k], fila[k + 1], 0.066, 0.066, K.CORDA, 4)
	c.trave(o + Vector3(0, r * 1.06, -0.12), o + Vector3(0, r * 1.06, 0.16), 0.09, 0.09, K.FERRO)
	c.trave(o + Vector3(0, r * 1.05, 0.10), o + Vector3(0, r * 0.52, 0.11), 0.17, 0.10, K.CORDA)


## Una barca piccola nel cantiere com'è: dritta, o a pancia in su se il cantiere è già capovolto.
func _barca(c: Cantiere, v: Scafo, corsi := 5, banchi := true) -> void:
	_pelle(c, v, corsi, {"marea": 1, "passo": 0.9, "salto": 0.03, "dentro": true})
	for lato: float in [-1.0, 1.0]:
		_cinta(c, v, 1.0, 0.0, 1.0, lato, 0.12, 0.10, K.TRAVE, 0.02, 0.9)
	_chiglia(c, v, 0.0, 1.0, 0.14)
	_ruota(c, v, 1.0, 0.13, K.TRAVE, 0.14)
	if v.coda < 0.5:
		_ruota(c, v, 0.0, 0.13, K.TRAVE, 0.14)
	if banchi:
		for s: float in [0.30, 0.52, 0.74]:
			c.trave(v.fuori(s, 0.78, -1.0, -0.04), v.fuori(s, 0.78, 1.0, -0.04), 0.24, 0.05, K.RITTE)


## Sartie: `quante` cime dal punto `cima` a una fila di piedi da `a` a `b`, con le griselle in mezzo per salirci.
func _sartie(c: Cantiere, cima: Vector3, a: Vector3, b: Vector3, quante := 3, r := 0.05, griselle := 7) -> void:
	for k in quante:
		c.palo(cima, a.lerp(b, float(k) / maxi(quante - 1, 1)), r * 0.8, r, K.CORDA, 4)
	for j in griselle:
		var t := lerpf(0.30, 0.94, float(j) / maxi(griselle - 1, 1))
		c.palo(cima.lerp(a, t), cima.lerp(b, t), r * 0.55, r * 0.55, K.CORDA, 3)


# ------------------------------------------------------------------ le case
func _edificio(c: Cantiere, b: Dictionary, w: float, d: float) -> void:
	match String(b.kind):
		"pagoda":
			_castello(c)
		"hall":
			_sala(c)
		"forge":
			_fucina(c)
		_:
			match _case % 4:
				0:
					_pescatore(c, w * 0.5, d * 0.5)
				1:
					_maestro(c, w * 0.5, d * 0.5)
				2:
					_lanternaia(c, w * 0.5, d * 0.5)
				_:
					_affumicatoio(c, w * 0.5, d * 0.5)
			_case += 1


func _spigoli(c: Cantiere, w: float, d: float, y0: float, y1: float, g := 0.28, m := Vector3.ZERO) -> void:
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			c.trave(m + Vector3(sx * w, y0, sz * d), m + Vector3(sx * w, y1, sz * d), g, g)


## Lo stesso pezzo sui quattro fianchi: `fai` riceve il fianco (0 davanti) e la distanza dal mezzo.
func _attorno(c: Cantiere, w: float, d: float, fai: Callable, m := Vector3.ZERO) -> void:
	var t := c._t
	for k in 4:
		c._t = t * Transform3D(Basis(Vector3.UP, k * PI * 0.5), m)
		fai.call(k, d if k % 2 == 0 else w)
	c._t = t


## Il basamento di pietra: in basso è scuro di marea.
func _pietra(c: Cantiere, w: float, d: float, alto: float, marea := 1.2, larga := 0.45) -> void:
	var da := c._v.size()
	_scarpa(c, w + larga * 0.45, d + larga * 0.45, 0.0, marea, larga * 0.55, 3)
	_scarpa(c, w, d, marea, alto, larga * 0.45, 2)
	_bagna(c, da, minf(alto, 1.7))


## Un muro a scarpa coi conci che ne seguono la pendenza (quelli di `Cantiere.scarpa` sono scatole ritte, e dove la scarpa è larga le escono dal fianco come gradini).
func _scarpa(c: Cantiere, w: float, d: float, y0: float, y1: float, larga: float, passi := 3) -> void:
	c.scarpa(w, d, y0, y1, larga, K.SECCO, false, passi)
	var fuori := func(y: float) -> float:                    # la stessa spezzata del muro
		var k := (y - y0) / (y1 - y0) * passi
		var j := minf(floorf(k), passi - 1.0)
		return lerpf(larga * pow(1.0 - j / passi, 1.8), larga * pow(maxf(1.0 - (j + 1.0) / passi, 0.0), 1.8), k - j) + 0.055
	var n := maxi(1, roundi((y1 - y0) / 0.46))
	var era := c.tinta
	for j in n:
		var ya := y0 + (j + 0.04) * (y1 - y0) / n
		var yb := y0 + (j + 0.96) * (y1 - y0) / n
		var fa: float = fuori.call(ya)
		var fb: float = fuori.call(yb)
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				var dritto := sx * sz > 0.0
				var pari := (j % 2 == 0) == dritto
				var x := Vector3(-sx * (1.25 if pari else 0.62), 0, 0)
				var z := Vector3(0, 0, -sz * (0.62 if pari else 1.25))
				var a := Vector3(sx * (w + fa), ya, sz * (d + fa))
				var b := Vector3(sx * (w + fb), yb, sz * (d + fb))
				var g := c.caso.randf_range(0.86, 1.10)
				c.tinta = Color(era.r * g, era.g * g, era.b * g, era.a)
				var dentro_z := Vector3(0, 0, -sz * 0.09)
				var dentro_x := Vector3(-sx * 0.09, 0, 0)
				for f: Array in [[b + x, b, a, a + x], [b, b + z, a + z, a], [b + x + dentro_z, b + x, a + x, a + x + dentro_z], [b + z, b + z + dentro_x, a + z + dentro_x, a + z]]:
					if dritto:
						c.quadro(f[0], f[1], f[2], f[3], K.PIETRA, PackedVector2Array(), Vector2(j * 1.3, sx * 0.7))
					else:
						c.quadro(f[1], f[0], f[3], f[2], K.PIETRA, PackedVector2Array(), Vector2(j * 1.3, sx * 0.7))
	c.tinta = era


## Fin dove arriva la marea, sui pezzi messi da `da` in poi: scuro e verde in terra, asciutto ad `alto`.
func _bagna(c: Cantiere, da: int, alto := 1.6) -> void:
	for i in range(da, c._v.size()):
		var q := Color(0.58, 0.76, 0.63).lerp(Color.WHITE, smoothstep(0.0, alto, c._v[i].y))
		var t := c._c[i]
		c._c[i] = Color(t.r * q.r, t.g * q.g, t.b * q.b, t.a)


## I conci di uno spigolo, uno lungo e uno corto: `p` lo spigolo in basso, `via` da che parte sta la casa (±1, ±1); `fondo`, quanto al più corrono sul fianco.
func _conci(c: Cantiere, p: Vector3, alto: float, via: Vector2, fondo := 9.0) -> void:
	var n := maxi(1, roundi(alto / 0.46))
	for j in n:
		var pari := (j % 2 == 0) == (via.x * via.y > 0.0)
		var m := Vector3(1.10 if pari else 0.58, alto / n - 0.035, minf(0.58 if pari else 1.10, fondo))
		c.scatola(p + Vector3(via.x * (m.x * 0.5 - 0.06), (j + 0.5) * alto / n, via.y * (m.z * 0.5 - 0.06)), m, K.PIETRA, "s", Vector2(j * 1.3, p.x))


## Il Castello di Poppa: l'altra metà dell'ammiraglia, tirata su dov'era finita. Tre ponti che sporgono uno sull'altro verso la piazza, le gallerie, i vetri accesi, i due fanali; in cima, nella gabbia di rame,
## il fuoco di sale che in mare si vede da lontano, quando c'è qualcuno che lo guarda.
func _castello(c: Cantiere) -> void:
	_pietra(c, 4.12, 4.12, 3.15, 1.3, 0.8)
	_fregio(c, 4.18, 4.18, 2.66, 3.24)
	c.scatola(Vector3(0, 3.36, 0), Vector3(8.8, 0.26, 8.8), K.PIETRA, "")
	# l'androne
	c.scatola(Vector3(0, 1.62, 4.5), Vector3(4.4, 3.24, 1.0), K.PIETRA, "sd")
	c.uscio(0.0, 0.14, 2.5, 2.6, 5.0, 4, 0.34)
	for l: float in [-1.0, 1.0]:
		c.trave(Vector3(l * 1.85, 2.98, 4.9), Vector3(l * 1.85, 2.98, 5.62), 0.10, 0.10, K.FERRO)
		_bordo(c, Vector3(l * 1.85, 2.94, 5.54), 0, 1.25)
	c.scatola(Vector3(0, 3.38, 4.75), Vector3(4.9, 0.30, 1.5), K.PIETRA, "")
	# i tre ponti. Ogni anello: davanti e dietro quanto è alto, mezza larghezza davanti e dietro, il filo davanti e quello dietro
	var anelli := [[3.46, 3.46, 3.70, 3.70, 3.85, -3.8], [5.85, 5.60, 4.25, 4.05, 4.30, -3.9], [8.05, 7.45, 4.70, 4.3, 4.76, -4.0], [10.05, 9.0, 5.0, 4.5, 5.12, -4.1]]
	var angolo := func(j: int, sx: float, davanti: bool) -> Vector3:
		var a: Array = anelli[j]
		return Vector3(sx * float(a[2] if davanti else a[3]), a[0] if davanti else a[1], a[4] if davanti else a[5])
	_ombra_muri(c, 4.2, 4.2, 0.0, 3.45)
	_ombra_muri(c, 2.2, 0.75, 0.0, 3.45, Vector3(0, 0, 4.55))
	for j in 3:                                              # l'ombra: i tre ponti e le due gallerie
		for f in 4:
			var giro := [[-1.0, true], [1.0, true], [1.0, false], [-1.0, false], [-1.0, true]]
			var p := [angolo.call(j + 1, giro[f][0], giro[f][1]), angolo.call(j + 1, giro[f + 1][0], giro[f + 1][1]), angolo.call(j, giro[f + 1][0], giro[f + 1][1]), angolo.call(j, giro[f][0], giro[f][1])]
			for k in 4:
				p[k] = (p[k] as Vector3) * Vector3(0.97, 1.0, 0.97)
			_sagoma.quadro(p[0], p[1], p[2], p[3], 0)
		if j > 0:
			_sagoma.scatola(Vector3(0, float(anelli[j][0]) + 0.10, float(anelli[j][4]) + 0.36), Vector3(float(anelli[j][2]) * 2.0 + 1.1, 0.12, 0.90), 0, "")
	_sagoma.quadro(angolo.call(3, -1.0, false), angolo.call(3, 1.0, false), angolo.call(3, 1.0, true), angolo.call(3, -1.0, true), 0)
	for j in 3:
		var v0: float = [0.02, 0.14, 0.27][j]                   # i corsi buoni della texture
		for f in 4:                                          # davanti, a destra, dietro, a sinistra
			var p: Vector3 = [angolo.call(j + 1, -1.0, true), angolo.call(j + 1, 1.0, true), angolo.call(j + 1, 1.0, false), angolo.call(j + 1, -1.0, false)][f]
			var q: Vector3 = [angolo.call(j + 1, 1.0, true), angolo.call(j + 1, 1.0, false), angolo.call(j + 1, -1.0, false), angolo.call(j + 1, -1.0, true)][f]
			var r: Vector3 = [angolo.call(j, 1.0, true), angolo.call(j, 1.0, false), angolo.call(j, -1.0, false), angolo.call(j, -1.0, true)][f]
			var o: Vector3 = [angolo.call(j, -1.0, true), angolo.call(j, 1.0, true), angolo.call(j, 1.0, false), angolo.call(j, -1.0, false)][f]
			var u := p.distance_to(q) * 0.25
			var alta_ := (p.distance_to(o) + q.distance_to(r)) * 0.125
			c.quadro(p, q, r, o, K.FASCIAME, PackedVector2Array([Vector2(-u * 0.5, v0), Vector2(u * 0.5, v0), Vector2(u * 0.5, v0 + alta_), Vector2(-u * 0.5, v0 + alta_)]))
			c.ombra(0.62, 0.62, 1.0, 1.0)
			c.trave(p, q, 0.40, 0.36)
			if j == 0:
				c.trave(o, r, 0.34, 0.30)
			c.trave(p.lerp(o, 0.24), q.lerp(r, 0.24), 0.16, 0.16, K.RAME)
			c.trave(o, p, 0.34, 0.34)
			if f % 2 == 1:                                    # le ordinate sui fianchi
				for k in 4:
					var t := (k + 1) / 5.0
					c.trave(o.lerp(r, t), p.lerp(q, t), 0.22, 0.24)
	# le finestre dei fianchi
	for l: float in [-1.0, 1.0]:
		for j in 3:
			for k in 3:
				var t := [0.10, 0.5, 0.90][k] as float
				var a: Vector3 = angolo.call(j, l, true)
				var b: Vector3 = angolo.call(j, l, false)
				var su: Vector3 = (angolo.call(j + 1, l, true) as Vector3).lerp(angolo.call(j + 1, l, false), t)
				var giu := a.lerp(b, t)
				var g := c._t
				var y := (su - giu).normalized()
				var x := (b - a).normalized() * l
				c._t = g * Transform3D(Basis(x, y, x.cross(y)), giu)
				if j == 1 or (j == 2 and k == 1):
					c.finestra(0.0, 0.52, 1.05, 1.0, 0.02, k != 2)
				else:
					_oblo(c, 0.0, 1.06, 0.40, 0.04, 2, 1.1 if (k + j) % 2 == 0 else 0.4)
				c._t = g
	var t := c._t
	# il ponte di mezzo, davanti: quattro finestre fra i pilastrini di rame
	c._t = t * _falda_poppa(anelli, 0)
	for l: float in [-1.0, 1.0]:
		_oblo(c, l * 2.55, 1.16, 0.46, 0.04)
		c.finestra(l * 0.92, 0.66, 1.25, 1.10, 0.02)
	c._t = t * _falda_poppa(anelli, 1)
	for k in 5:
		c.trave(Vector3(-3.9 + k * 1.95, 0.1, 0.10), Vector3(-3.9 + k * 1.95, 2.15, 0.10), 0.24, 0.20, K.RAME)
		if k < 4:
			c.finestra(-2.93 + k * 1.95, 0.74, 1.35, 1.10, 0.02)
	# quello di sopra: la porta della galleria fra due finestre
	c._t = t * _falda_poppa(anelli, 2)
	c.finestra(0.0, 0.12, 1.30, 1.62, 0.02)
	for l: float in [-1.0, 1.0]:
		c.finestra(l * 2.75, 0.66, 1.45, 1.05, 0.02)
		for x: float in [1.36, 4.25]:
			c.trave(Vector3(l * x, 0.1, 0.10), Vector3(l * x, 1.9, 0.10), 0.26, 0.22, K.RAME)
	c._t = t
	# le gallerie
	for j: int in [1, 2]:
		var a: Array = anelli[j]
		var w := float(a[2]) + 0.12
		var z := float(a[4])
		var y := float(a[0]) + 0.10
		c.scatola(Vector3(0, y, z + 0.40), Vector3(w * 2.0 + 1.0, 0.18, 1.0), K.PONTILE, "")
		for l: float in [-1.0, 1.0]:
			c.scatola(Vector3(l * (w + 0.22), y - 0.02, z - 0.85), Vector3(0.60, 0.16, 1.6), K.PONTILE, "")
		for k in 6:
			var x := lerpf(-w + 0.2, w - 0.2, k / 5.0)
			c.curva([Vector3(x, y - 0.86, z - 0.16), Vector3(x, y - 0.62, z + 0.30), Vector3(x, y - 0.12, z + 0.78)], [0.13, 0.12, 0.10], K.RAME, 5, 2)
		_balaustra(c, [Vector3(-w - 0.44, y + 0.08, z - 1.6), Vector3(-w - 0.44, y + 0.08, z + 0.82), Vector3(-w * 0.34, y + 0.08, z + 0.82), Vector3(w * 0.34, y + 0.08, z + 0.82), Vector3(w + 0.44, y + 0.08, z + 0.82), Vector3(w + 0.44, y + 0.08, z - 1.6)], 0.84, K.TRAVE, j == 1)
		for l: float in [-1.0, 1.0]:
			c.stendardo(l * (w - 1.0), y - 0.08, 1.25, 3.0 if j == 2 else 2.5, z + 0.93, 0 if (l > 0.0) == (j == 2) else 1, false)
	for l: float in [-1.0, 1.0]:
		_bordo(c, Vector3(l * 1.95, 7.88, 5.44), 1, 1.0)
	# il ponte di coperta, il coronamento col muso del Drago e i due fanali
	var cop := [angolo.call(3, -1.0, false), angolo.call(3, 1.0, false), angolo.call(3, 1.0, true), angolo.call(3, -1.0, true)]
	c.quadro(cop[0], cop[1], cop[2], cop[3], K.PONTILE)
	var prima := Vector3.ZERO
	for k in 15:
		var x := lerpf(-5.05, 5.05, k / 14.0)
		var su := Vector3(x, 10.75 + 1.75 * pow(cos(x / 5.05 * PI * 0.5), 1.6) + (0.42 if absi(k - 7) == 7 else 0.0), 5.18)
		if k > 0:
			var giu0 := Vector3(prima.x, 10.08, 5.14)
			var giu1 := Vector3(x, 10.08, 5.14)
			c.quadro(prima, su, giu1, giu0, K.RITTE, PackedVector2Array([Vector2(prima.x, -prima.y) * 0.25, Vector2(x, -su.y) * 0.25, Vector2(x, -10.08) * 0.25, Vector2(prima.x, -10.08) * 0.25]))
			var via := Vector3(0, 0, -0.18)
			c.quadro(su + via, prima + via, giu0 + via, giu1 + via, K.ASSI)
			c.trave(prima + via * 0.5, su + via * 0.5, 0.30, 0.24, K.RAME)
			_sagoma._t = c._t
			_sagoma.quadro(prima + via * 0.5, su + via * 0.5, giu1 + via * 0.5, giu0 + via * 0.5, 0)
			var fuori := Vector3(0, 0, 0.05)
			c.quadro(prima + fuori, su + fuori, su + fuori - Vector3(0, 0.62, 0), prima + fuori - Vector3(0, 0.62, 0), K.ONDE, PackedVector2Array([Vector2(prima.x * 0.80, 0.01), Vector2(x * 0.80, 0.01), Vector2(x * 0.80, 0.49), Vector2(prima.x * 0.80, 0.49)]))
		prima = su
	c.scatola(Vector3(0, 11.05, 5.30), Vector3(2.14, 2.14, 0.30), K.BRONZO, "")
	c.quadretto(-0.97, 10.08, 0.97, 12.02, 5.47, K.DRAGO)
	for l: float in [-1.0, 1.0]:                             # le due onde di rame che reggono il muso
		c.curva([Vector3(l * 1.2, 10.35, 5.34), Vector3(l * 2.0, 10.30, 5.38), Vector3(l * 2.7, 10.65, 5.38), Vector3(l * 2.55, 11.15, 5.38), Vector3(l * 2.15, 11.08, 5.38), Vector3(l * 2.25, 10.80, 5.38)], [0.13, 0.15, 0.14, 0.11, 0.08, 0.05], K.RAME, 6, 4)
		c.curva([Vector3(l * 4.7, 10.1, 5.2), Vector3(l * 4.95, 10.5, 5.75), Vector3(l * 4.8, 11.2, 5.95)], [0.14, 0.13, 0.10], K.RAME, 6, 3)
		_fanale(c, Vector3(l * 4.8, 11.2, 5.95), 1.60)
		_balaustra(c, [Vector3(l * 5.0, 10.02, 4.9), Vector3(l * 4.84, 9.74, 2.0), Vector3(l * 4.68, 9.40, -1.0), Vector3(l * 4.5, 9.02, -4.1)], 0.85)
	_balaustra(c, [Vector3(-4.5, 9.02, -4.1), Vector3(0.0, 9.02, -4.1), Vector3(4.5, 9.02, -4.1)], 0.85)
	_faro(c, Vector3(0, 9.55, -0.5))
	_squarcio(c, anelli)


## Il Castello da dietro è il punto dove la nave si è aperta in due: le tavole dei fianchi finiscono spezzate, i bagli escono nel vuoto, e chi ci abita ha tappato con assi di traverso e mezza vela. Un paranco
## tira su quello che non passa dalle scale.
func _squarcio(c: Cantiere, anelli: Array) -> void:
	var t := c._t
	var dietro := t * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	c._t = dietro
	var dove := func(j: int, x: float, su: float, fuori := 0.0) -> Vector3:      # un punto della parete: x da -1 a 1, su da 0 a 1
		var a: Array = anelli[j]
		var b: Array = anelli[j + 1]
		return Vector3(x * lerpf(a[3], b[3], su), lerpf(a[1], b[1], su), fuori - lerpf(a[5], b[5], su))
	for j in 3:
		for l: float in [-1.0, 1.0]:
			for k in 4:
				var p: Vector3 = dove.call(j, l * 1.008, (k + 0.5) / 4.0, -0.2)
				c.trave(p, p + Vector3(l * 0.05, -0.04, 1.0) * c.caso.randf_range(0.45, 1.45), 0.11, 0.46)
		for k in range(3 if j == 0 else 0, 5):                   # in basso c'è la vela, davanti
			var p: Vector3 = dove.call(j, (k - 2) * 0.42, 1.0, -0.2)
			c.trave(p - Vector3(0, 0.34, 0), p + Vector3(0, -0.36, c.caso.randf_range(0.50, 1.35)), 0.26, 0.28)
	for q: Array in [[0, 0.02, 0.90, 0.30, 0.55], [0, 0.10, 0.18, 0.92, 0.40], [1, 0.36, 0.86, 0.95, 0.60], [2, -0.90, 0.30, -0.42, 0.76], [2, 0.46, 0.80, 0.92, 0.38], [2, 0.50, 0.42, 0.90, 0.64]]:
		c.trave(dove.call(q[0], q[1], q[2], 0.06), dove.call(q[0], q[3], q[4], 0.08), 0.08, 0.36, K.RITTE)
	_vela(c, [dove.call(1, -0.86, 0.90, 0.50), dove.call(1, 0.30, 0.90, 0.55), dove.call(0, 0.26, 0.30, 0.45), dove.call(0, -0.92, 0.16, 0.42)], 3, 0.30, {2: [1.0, 0.9, 0.5, 0.7, 1.0, 1.0, 0.75]}, 6, 0.05)
	var piano := func(j: int) -> Transform3D:
		var a: Array = anelli[j]
		var b: Array = anelli[j + 1]
		var su := Vector3(0, float(b[1]) - float(a[1]), float(a[5]) - float(b[5])).normalized()
		return dietro * Transform3D(Basis(Vector3.RIGHT, su, Vector3.RIGHT.cross(su)), Vector3(0, a[1], -float(a[5])))
	c._t = piano.call(0)
	c.finestra(2.35, 0.55, 1.2, 1.05, 0.03)
	c._t = piano.call(1)
	c.finestra(2.55, 0.42, 1.2, 1.0, 0.03, false)
	c._t = piano.call(2)
	c.finestra(-0.15, 0.30, 1.4, 0.95, 0.03)
	_oblo(c, -2.95, 0.74, 0.36, 0.04, 2, 0.5)
	c._t = dietro
	var x := 2.9                                             # il paranco
	c.trave(Vector3(x, 9.20, 2.4), Vector3(x, 9.55, 6.4), 0.26, 0.30)
	c.trave(Vector3(x, 7.95, 4.0), Vector3(x, 9.32, 5.3), 0.18, 0.20)
	c.palo(Vector3(x - 0.10, 9.22, 6.05), Vector3(x + 0.10, 9.22, 6.05), 0.18, 0.18, K.TRAVE, 8, -1, true)
	c.palo(Vector3(x, 9.3, 6.05), Vector3(x, 4.95, 6.05), 0.03, 0.03, K.CORDA, 4)
	c.palo(Vector3(x, 9.3, 5.9), Vector3(x - 0.2, 4.0, 4.35), 0.025, 0.025, K.CORDA, 4)
	c.cassa(Vector3(x, 3.30, 6.05), Vector3(1.15, 0.80, 0.95), 0.0)
	for k in 4:
		var a := PI * 0.25 + k * PI * 0.5
		c.palo(Vector3(x, 4.95, 6.05), Vector3(x + signf(sin(a)) * 0.56, 4.06, 6.05 + signf(cos(a)) * 0.46), 0.022, 0.022, K.CORDA, 4)
	c.scatola(Vector3(-2.2, 1.20, 4.35), Vector3(2.1, 2.5, 0.9), K.PIETRA, "sd")                    # la porticina
	c.uscio(-2.2, 0.10, 1.2, 1.95, 4.80, 2, 0.24)
	c.trave(Vector3(-1.2, 2.72, 4.4), Vector3(-1.2, 2.72, 5.25), 0.08, 0.08, K.FERRO)
	_bordo(c, Vector3(-1.2, 2.70, 5.16), 1, 0.95)
	for k in 2:
		_matassa(c, Vector3(0.9 + k * 0.95, 2.05, 4.62), 0.36)
	c._t = t


## Il piano su cui stanno le finestre di un ponte, davanti: x a destra, y su per il legno, che pende in fuori.
func _falda_poppa(anelli: Array, j: int) -> Transform3D:
	var a: Array = anelli[j]
	var b: Array = anelli[j + 1]
	var su := Vector3(0, float(b[0]) - float(a[0]), float(b[4]) - float(a[4])).normalized()
	return Transform3D(Basis(Vector3.RIGHT, su, Vector3.RIGHT.cross(su)), Vector3(0, a[0], a[4]))


## Il faro in cima al Castello: la torretta di tavole, il ballatoio, il giro di vetri verdi e sopra il fuoco di sale nella gabbia di rame. Alto quanto basta perché dalla piazza si veda oltre il coronamento.
func _faro(c: Cantiere, o: Vector3) -> void:
	c.prisma(o, 2.15, 1.62, -0.6, 5.2, K.RITTE, 8, 3.0)
	for y: float in [0.30, 2.55, 4.85]:
		var r := 2.15 - 0.53 * (y + 0.6) / 5.8
		c.prisma(o, r + 0.07, r + 0.06, y - 0.11, y + 0.11, K.RAME, 8, 3.0, -1, true)
	var t := c._t
	for k in 4:
		c._t = t * Transform3D(Basis(Vector3.UP, k * PI * 0.5), o)
		_oblo(c, 0.0, 1.45, 0.42, 1.80, 2, 1.1 if k != 2 else 0.4)
		_oblo(c, 0.0, 3.70, 0.42, 1.62, 3, 1.3)
	c._t = t
	for k in 8:                                              # le mensole sotto il ballatoio
		var via := Vector3(sin((k + 0.5) * TAU / 8.0), 0, cos((k + 0.5) * TAU / 8.0))
		c.curva([o + via * 1.72 + Vector3(0, 3.95, 0), o + via * 1.95 + Vector3(0, 4.55, 0), o + via * 2.42 + Vector3(0, 5.12, 0)], [0.09, 0.10, 0.08], K.RAME, 5, 2)
	c.prisma(o, 2.20, 2.62, 5.05, 5.28, K.RAME, 8, 2.0, K.PONTILE, true)
	var giro := []
	for k in 9:
		var a := (k + 0.5) * TAU / 8.0
		giro.append(o + Vector3(sin(a) * 2.42, 5.28, cos(a) * 2.42))
	_balaustra(c, giro, 0.72, K.RAME)
	c.prisma(o, 1.18, 1.42, 5.28, 5.80, K.BRONZO, 8, 2.0, K.CARBONE)
	_vetri(c, o, 1.34, 1.62, 5.80, 7.55, 0, 1.55, 8)
	c.prisma(o, 1.74, 1.74, 7.50, 7.66, K.RAME, 8, 2.0, K.RAME, true)
	for k in 8:
		var via := Vector3(sin((k + 0.5) * TAU / 8.0), 0, cos((k + 0.5) * TAU / 8.0))
		_listello(c, o + via * 1.40 + Vector3(0, 5.72, 0), o + via * 1.70 + Vector3(0, 7.55, 0), 0.13, 0.13, Vector3.ZERO, K.RAME)
		c.curva([o + via * 1.66 + Vector3(0, 7.6, 0), o + via * 1.74 + Vector3(0, 8.6, 0), o + via * 1.34 + Vector3(0, 9.75, 0)], [0.075, 0.075, 0.075], K.RAME, 5, 3)
	c.prisma(o, 2.16, 2.06, 9.50, 9.64, K.RAME, 10, 2.0, -1, true)
	c.prisma(o, 2.06, 1.22, 9.62, 10.36, K.SCAGLIE, 10, 2.0, -1, true)
	c.prisma(o, 1.22, 0.22, 10.36, 11.60, K.SCAGLIE, 10, 1.0)
	c.prisma(o, 0.22, 0.03, 11.55, 12.90, K.BRONZO, 6, 1.0)
	_sagoma._t = c._t
	_sagoma.prisma(o, 2.02, 1.52, -0.5, 5.2, 0, 6, 0.0, 0)
	_sagoma.prisma(o, 2.40, 2.40, 5.10, 5.20, 0, 6, 0.0, 0)
	_sagoma.prisma(o, 1.25, 1.50, 5.3, 7.55, 0, 6, 0.0, 0)
	_sagoma.prisma(o, 1.95, 0.12, 9.6, 12.2, 0, 6, 0.0, -1, true)
	c.fiamma(o + Vector3(0, 7.05, 0), 2.7, 0.0)
	c.fiamma(o + Vector3(0.62, 7.05, 0.35), 1.7, 0.0)
	c.fiamma(o + Vector3(-0.60, 7.05, 0.30), 1.9, 0.0)
	c.lumi.append([c._t * (o + Vector3(0, 8.4, 0)), 6.5, 28.0, Color(0.46, 1.0, 0.72)])
	c.lumi.append([c._t * Vector3(0, 6.0, 10.6), 4.2, 15.0, CHIARO_SALE])                     # una sola per la facciata e per l'androne


## La sala grande, dove si fanno le casate: una giunca intera a pancia in su, col timone rimasto in aria; davanti il portico, che è una fila d'alberi.
func _sala(c: Cantiere) -> void:
	c.scatola(Vector3(0, 0.22, 0), Vector3(9.0, 0.44, 6.0), K.PIETRA, "s", Vector2.ZERO, K.LASTRE)
	c.scatola(Vector3(0, 0.12, 2.85), Vector3(3.0, 0.24, 0.5), K.PIETRA)
	var v := Scafo.new()
	v.l = 12.4
	v.b = 4.25
	v.h = 3.7
	v.prua = 0.50
	v.slancio = 1.9
	v.sella = 0.35
	v.alza = 1.0
	v.fine = 2.0
	v.piena = 4.0
	v.tondo = Vector2(0.60, 1.7)
	v.aguzzo = Vector2(1.10, 1.05)
	var tetti := [[v, Vector3(0.1, 3.55, 0), PI * 0.5]]
	var m := Vector3(0, 0, -0.5)
	c.qui(m)
	_assito(c, 4.1, 2.3, 0.44, 2.75)
	c.trave(Vector3(-4.2, 2.75, 2.34), Vector3(4.2, 2.75, 2.34), 0.22, 0.26)
	c.uscio(0.0, 0.46, 2.1, 2.05, 2.3, 4, 0.26)
	for l: float in [-1.0, 1.0]:
		c.finestra(l * 2.65, 1.15, 1.7, 1.25, 2.3)
	c.qui()
	_pareti(c, tetti, 4.12, 2.32, 2.75, K.CALCE, m)
	_spigoli(c, 4.1, 2.3, 0.44, 3.9, 0.3, m)
	_attorno(c, 4.1, 2.3, func(k: int, z: float) -> void:                # sui fianchi e dietro gli scudi di chi ha già giurato
		if k % 2 == 1:
			_oblo(c, 0.0, 1.75, 0.46, z)
			_oblo(c, 0.0, 4.20, 0.55, z + 0.02)
			for l: float in [-1.0, 1.0]:
				_scudo(c, Vector3(l * 1.38, 1.72, z + 0.05), 0.46, 0 if l < 0.0 else 1)
		elif k == 2:
			for l: float in [-1.0, 1.0]:
				c.finestra(l * 1.62, 1.18, 1.35, 1.10, z, l < 0.0)
			for j in 3:
				_scudo(c, Vector3((j - 1) * 3.20, 1.74, z + 0.05), 0.48, j % 2), m)
	_ombra_muri(c, 4.1, 2.3, 0.0, 4.4, m)
	_ombra_muri(c, 4.6, 0.24, 3.25, 3.6, Vector3(0, 0, 2.6))
	# il portico
	for x: float in [-4.15, -1.65, 1.65, 4.15]:
		_ombra_palo(c, Vector3(x, 0.3, 2.6), Vector3(x, 3.4, 2.6), 0.20)
		c.prisma(Vector3(x, 0, 2.6), 0.36, 0.28, 0.42, 0.66, K.PIETRA, 8)
		c.palo(Vector3(x, 0.6, 2.6), Vector3(x, 3.6, 2.6), 0.22, 0.19, K.TRAVE, 8)
		c.prisma(Vector3(x, 0, 2.6), 0.25, 0.25, 1.05, 1.60, K.CORDA, 8, 1.0, K.CORDA, true)
		c.trave(Vector3(x, 3.42, 1.7 if absf(x) > 4.0 else -1.0), Vector3(x, 3.42, 3.5), 0.22, 0.28)
	c.trave(Vector3(-4.7, 3.42, 2.6), Vector3(4.7, 3.42, 2.6), 0.34, 0.44)
	c.quadretto(-4.6, 3.20, -0.72, 3.64, 2.79, K.ONDE, Rect2(0, 0, 4.0, 0.5))
	c.quadretto(0.72, 3.20, 4.6, 3.64, 2.79, K.ONDE, Rect2(0, 0, 4.0, 0.5))
	c.scatola(Vector3(0, 3.42, 2.82), Vector3(1.36, 1.36, 0.26), K.BRONZO, "")
	c.quadretto(-0.62, 2.80, 0.62, 4.04, 2.96, K.DRAGO)
	for l: float in [-1.0, 1.0]:
		c.stendardo(l * 2.9, 3.18, 1.2, 1.9, 2.72, 0 if l < 0.0 else 1)
		_bordo(c, Vector3(l * 1.02, 3.20, 3.0), 0, 1.15)
	c.lumi.append([c._t * Vector3(0, 2.3, 4.2), 2.8, 9.0, CHIARO_SALE])
	_tetto(c, v, Vector3(0.1, 3.55, 0), PI * 0.5, 11, {"buchi": [[1.0, 3, 4, 0.60, 0.74]]}, [0.26, 0.50, 0.74])
	# lo specchio di poppa, coi suoi vetri, e il timone all'aria
	var t := c._t
	c.grande = true
	c._t = t * Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.BACK, PI), Vector3(0.1, 3.55 + v.h, 0)) * Transform3D(Basis(), Vector3(0, 0, -v.l * 0.5))
	_paratia(c, v, 0.004, K.RITTE)
	c._t = t * Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-6.1, 0, 0))
	for x: float in [-1.75, 0.0, 1.75]:
		c.finestra(x, 4.15, 1.25, 1.05, 0.06, x < 1.0)
	c.trave(Vector3(-3.7, 3.95, 0.10), Vector3(3.7, 3.95, 0.10), 0.22, 0.20, K.RAME)
	c.trave(Vector3(-2.9, 5.55, 0.10), Vector3(2.9, 5.55, 0.10), 0.20, 0.18, K.RAME)
	c.palo(Vector3(0, 5.7, 0.35), Vector3(0, 9.7, 0.55), 0.17, 0.15, K.TRAVE, 6)
	c._t = t * Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-6.1, 0, 0)) * Transform3D(Basis(Vector3.UP, 0.35), Vector3(0, 6.7, 0.5))
	for l: float in [-1.0, 1.0]:                             # la pala del timone, di taglio
		var a := [Vector3(l * 0.10, 2.6, 0.10), Vector3(l * 0.10, 2.9, 1.15), Vector3(l * 0.10, 0.5, 1.55), Vector3(l * 0.10, -0.3, 0.10)]
		if l < 0.0:
			c.quadro(a[0], a[1], a[2], a[3], K.RITTE)
		else:
			c.quadro(a[1], a[0], a[3], a[2], K.RITTE)
	for y: float in [0.3, 1.2, 2.2]:
		c.trave(Vector3(0, y, -0.05), Vector3(0, y + 0.08, 1.30), 0.26, 0.14, K.RAME)
	c.trave(Vector3(0, 2.75, 0.02), Vector3(0, 3.0, 1.22), 0.24, 0.18)
	c.trave(Vector3(0, -0.3, 0.05), Vector3(0, 0.5, 1.60), 0.24, 0.16)
	c.trave(Vector3(0, 2.95, 1.18), Vector3(0, 0.45, 1.58), 0.24, 0.16)
	c.grande = false
	c._t = t


## La fucina: qui si fanno le ancore. Il fuoco è fuoco vero, l'unico del paese insieme a quello delle cucine; il tetto è di rame.
func _fucina(c: Cantiere) -> void:
	c.scatola(Vector3(0, 0.08, 0), Vector3(8.0, 0.16, 6.0), K.PIETRA, "s", Vector2.ZERO, K.LASTRE)
	c.scatola(Vector3(0, 2.0, -2.72), Vector3(7.9, 3.9, 0.5), K.SECCO)
	c.scatola(Vector3(-3.7, 2.0, -0.7), Vector3(0.5, 3.9, 3.6), K.SECCO, "")
	c.scatola(Vector3(3.72, 0.7, -0.7), Vector3(0.4, 1.3, 3.6), K.SECCO, "")
	_caldo(c)
	# il forno e il suo camino
	c.scatola(Vector3(-1.7, 1.5, -1.75), Vector3(3.4, 2.9, 1.9), K.MATTONE, "s")
	c.scatola(Vector3(-1.7, 3.0, -1.75), Vector3(3.6, 0.24, 2.1), K.PIETRA, "")
	c.qui(Vector3(-1.7, 0, -0.80))
	c.arco(0.72, 1.05, 0.55, 2.15, 0.42, 0.0, K.PIETRA, K.MATTONE)
	for s in [-1.0, 1.0]:
		c.scatola(Vector3(s * 0.98, 1.08, 0.21), Vector3(0.52, 2.15, 0.42), K.PIETRA)
	c.scatola(Vector3(0, 0.36, 0.30), Vector3(1.5, 0.6, 0.62), K.PIETRA, "s", Vector2.ZERO, K.BRACE)
	c.quadretto(-0.72, 0.62, 0.72, 1.62, 0.03, K.BRACE)
	for k in 4:
		c.fiamma(Vector3(-0.46 + k * 0.31, 0.60, 0.18 + 0.08 * (k % 2)), [0.80, 1.25, 1.05, 0.75][k], 0.0)
	c.lumi.append([c._t * Vector3(1.1, 1.6, 2.2), 3.8, 11.5, Color(1.0, 0.56, 0.28)])
	c.qui()
	c.prisma(Vector3(-1.7, 0, -1.9), 1.30, 0.78, 3.1, 8.2, K.MATTONE, 4)
	for y: float in [4.9, 6.7]:
		c.prisma(Vector3(-1.7, 0, -1.9), 1.24 - (y - 3.1) * 0.10, 1.22 - (y - 3.1) * 0.10, y - 0.10, y + 0.10, K.FERRO, 4, 0.0, -1, true)
	c.prisma(Vector3(-1.7, 0, -1.9), 1.02, 1.02, 8.1, 8.42, K.PIETRA, 4, 0.0, K.BRACE, true)
	c.fiamma(Vector3(-1.7, 8.35, -1.9), 1.6, 0.0)
	# il tetto di rame su quattro alberi corti
	for x in [-3.7, 3.7]:
		c.palo(Vector3(x, 0.1, 2.65), Vector3(x, 3.5, 2.65), 0.20, 0.17, K.TRAVE, 8)
		c.prisma(Vector3(x, 0, 2.65), 0.23, 0.23, 1.3, 1.75, K.CORDA, 8, 1.0, K.CORDA, true)
	c.palo(Vector3(3.72, 1.3, -2.4), Vector3(3.72, 3.5, -2.4), 0.16, 0.16, K.TRAVE, 6)
	c.trave(Vector3(-4.4, 3.46, 2.65), Vector3(4.4, 3.46, 2.65), 0.26, 0.32)
	c.tetto(5.1, 4.1, 3.5, 2.5, 2.7, 0.45, K.SCAGLIE, 0.85)
	_ombra_tetto(c, 5.1, 4.1, 3.5, 2.5, 2.7, 0.45)
	_ombra_muri(c, 3.95, 0.25, 0.0, 3.9, Vector3(0, 0, -2.72))
	_ombra_muri(c, 0.25, 1.8, 0.0, 3.9, Vector3(-3.7, 0, -0.7))
	_ombra_muri(c, 0.20, 1.8, 0.0, 1.35, Vector3(3.72, 0, -0.7))
	_ombra_muri(c, 1.7, 0.95, 0.0, 2.95, Vector3(-1.7, 0, -1.75))
	_ombra_muri(c, 0.85, 0.85, 3.0, 8.3, Vector3(-1.7, 0, -1.9))
	for x: float in [-3.7, 3.7]:
		_ombra_palo(c, Vector3(x, 0.1, 2.65), Vector3(x, 3.5, 2.65), 0.18)
	c.scatola(Vector3(0, 3.95, 3.86), Vector3(1.26, 1.26, 0.26), K.BRONZO, "")
	c.quadretto(-0.57, 3.38, 0.57, 4.52, 4.0, K.DRAGO)
	# l'incudine, e sopra un'ancora appesa al paranco: i bracci sono appena usciti dal fuoco
	c.palo(Vector3(0.95, 0.1, 1.25), Vector3(0.95, 0.66, 1.25), 0.46, 0.42, K.CORTECCIA, 8)
	c.scatola(Vector3(0.95, 0.76, 1.25), Vector3(0.44, 0.20, 0.34), K.FERRO, "")
	c.scatola(Vector3(0.98, 0.96, 1.25), Vector3(0.96, 0.20, 0.30), K.FERRO, "")
	c.palo(Vector3(0.52, 0.96, 1.25), Vector3(0.10, 1.02, 1.25), 0.12, 0.01, K.FERRO, 6)
	c.qui(Vector3(0.92, 1.20, 1.25), -0.18, Vector3(0, 0, -0.05))
	_ancora(c, 0.36, false, true)
	c.qui()
	# il paranco che la tiene, e quella finita, appoggiata al palo
	c.trave(Vector3(0.98, 3.30, 2.5), Vector3(0.98, 3.30, -2.5), 0.22, 0.24)
	_maglie(c, [Vector3(1.02, 3.24, 1.25), Vector3(1.0, 2.96, 1.25)], 0.16, 0.022)
	c.qui(Vector3(2.75, 0.40, 1.85), -0.62, Vector3(-0.20, 0, 0.12))
	_ancora(c, 0.58)
	c.qui()
	# le catene appese in mostra, la botte, le barre
	for k in 4:
		var x := -0.1 + k * 0.62
		_maglie(c, c.corda(Vector3(x, 3.25, -2.35), Vector3(x + 0.42, 3.25, -2.35), 0.95 + 0.18 * (k % 2), 0.001, K.FERRO, 6), 0.20, 0.026)
	c.botte(Vector3(3.05, 0.16, -1.75), 0.44, 1.05)
	c.botte(Vector3(-3.05, 0.16, 2.15), 0.42, 0.95)
	c.cassa(Vector3(-3.05, 0.16, 1.05), Vector3(0.8, 0.6, 0.8), 0.2)
	for k in 5:
		c.trave(Vector3(2.1 + k * 0.13, 0.2, -2.35), Vector3(2.0 + k * 0.17, 2.2 + 0.12 * (k % 3), -2.44), 0.06, 0.06, K.FERRO)
	for l: float in [-1.0, 1.0]:
		_bordo(c, Vector3(l * 3.1, 3.25, 2.9), 1, 1.0)
	# dietro: lo sportello della cenere, le ancore finite che aspettano una nave, le catene stese
	var t := c._t
	c._t = t * Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3.ZERO)
	c.finestra(-0.95, 1.45, 1.45, 1.05, 3.95)
	c._t = t * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	_conci(c, Vector3(3.95, 0.16, 2.97), 3.72, Vector2(-1, -1))
	_conci(c, Vector3(-3.95, 0.16, 2.97), 3.72, Vector2(1, -1), 0.5)
	c.scatola(Vector3(1.7, 1.02, 2.98), Vector3(1.76, 1.70, 0.14), K.PIETRA, "s")
	c.quadretto(1.12, 0.45, 2.28, 1.55, 3.065, K.BRACE)
	for k in 6:
		c.palo(Vector3(1.18 + k * 0.21, 0.42, 3.09), Vector3(1.18 + k * 0.21, 1.58, 3.09), 0.030, 0.030, K.FERRO, 4)
	for y: float in [0.40, 1.0, 1.60]:
		c.trave(Vector3(1.0, y, 3.08), Vector3(2.4, y, 3.08), 0.09 if y == 1.0 else 0.14, 0.08 if y == 1.0 else 0.18, K.FERRO)
	_maglie(c, c.corda(Vector3(-3.3, 3.25, 3.06), Vector3(0.5, 3.25, 3.06), 0.62, 0.001, K.FERRO, 8), 0.24, 0.030)
	var dietro := c._t
	for k in 2:
		c._t = dietro * Transform3D(Basis(Vector3.BACK, [0.10, -0.16][k]) * Basis(Vector3.RIGHT, -0.05), Vector3(-2.35 + k * 1.75, [0.34, 0.28][k], 3.14))
		_ancora(c, [0.50, 0.42][k], false)
	c._t = t
	_caldo(c, false)


## Una casa del paese ha i muri di pietra in basso e di fasciame sopra, e una barca per tetto. Cambia il mestiere, e la barca.
func _scafo_casa(l: float, b: float, h: float, due_prue := true) -> Scafo:
	var v := Scafo.new()
	v.l = l
	v.b = b
	v.h = h
	v.prua = 0.42
	v.poppa = 0.42 if due_prue else 0.0
	v.coda = 0.0 if due_prue else 1.0
	v.slancio = 1.1
	v.slancio_p = 1.1 if due_prue else 0.0
	v.sella = 0.25
	v.sella_p = 0.25 if due_prue else 0.0
	v.alza = 0.8
	v.alza_p = 0.8 if due_prue else 0.0
	v.fine = 2.2
	v.piena = 4.4
	v.tondo = Vector2(0.60, 1.65)
	v.aguzzo = Vector2(1.10, 1.05)
	return v


## Il pescatore: le reti stese dal colmo al palo, i pesci ad asciugare, i remi.
func _pescatore(c: Cantiere, w: float, d: float) -> void:
	var v := _scafo_casa(13.0, 4.15, 3.2)
	var o := Vector3(0, 2.9, 0)
	var tetti := [[v, o, PI * 0.5]]
	w -= 0.65
	d -= 0.75
	_pietra(c, w, d, 1.0, 0.45, 0.4)
	_pareti(c, tetti, w - 0.05, d - 0.05, 1.0, K.FASCIAME)
	_ombra_muri(c, w, d, 0.0, 3.6)
	_spigoli(c, w - 0.05, d - 0.05, 0.9, 3.3, 0.30)
	c.scatola(Vector3(0, 1.02, 0), Vector3(w * 2.0 + 0.12, 0.14, d * 2.0 + 0.12), K.TRAVE, "")
	var z := d - 0.05
	c.uscio(-1.5, 0.10, 1.5, 2.15, z + 0.30, 3, 0.26)
	c.finestra(1.25, 1.40, 1.8, 1.1, z)
	_oblo(c, -3.35, 1.98, 0.40, z)
	_attorno(c, w - 0.05, z, func(k: int, q: float) -> void:
		if k != 0:
			_oblo(c, -1.4, 2.0, 0.38, q, 2, 1.1 if k == 1 else 0.4)
			_oblo(c, 1.4, 2.0, 0.38, q, 2, 1.1 if k == 3 else 0.4)
			_oblo(c, 0.0, 3.9, 0.46, q, 2, 1.1 if k % 2 == 1 else 0.0))
	_tetto(c, v, o, PI * 0.5, 9, {"buchi": [[-1.0, 4, 5, 0.62, 0.80]]}, [0.30, 0.68])
	_nastro_tetto(c, v, o, PI * 0.5, 0.42, 0.70, 0.60, 0.82, -1.0, K.VELA)
	# la rete: dal colmo a un'antenna, sopra il tetto
	c.palo(Vector3(4.6, 0.0, 3.2), Vector3(4.75, 6.4, 3.3), 0.11, 0.07, K.TRAVE, 6)
	_rete(c, Vector3(-0.4, 6.35, 0.0), Vector3(4.75, 6.2, 3.3), 2.0, 0.35, Vector3(0.3, 0, 0.8), 5)
	c.corda(Vector3(-0.4, 6.3, 0.0), Vector3(-5.8, 5.3, 0.0), 0.1, 0.04, K.CORDA, 4)
	_rete(c, Vector3(-4.35, 2.62, 3.45), Vector3(-2.55, 2.70, 3.45), 1.5, 0.12, Vector3(0, 0, 0.1), 3, 0.12)
	for x: float in [0.35, 2.15, 4.3]:
		c.trave(Vector3(x, 2.80, z), Vector3(x, 2.72, 3.42), 0.09, 0.10)
	_pesci(c, Vector3(0.35, 2.70, 3.38), Vector3(4.3, 2.70, 3.38), 7, 0.55)
	_remo(c, Vector3(3.15, 2.55, z + 0.12), Vector3(3.45, 0.02, z + 0.62))
	_remo(c, Vector3(3.40, 2.60, z + 0.12), Vector3(3.90, 0.02, z + 0.62))
	c.botte(Vector3(-4.3, 0.0, d + 0.15), 0.40, 0.95)
	_rotolo(c, Vector3(2.6, 0.0, 3.1), 0.36)
	c.cassa(Vector3(0.95, 0.0, 3.05), Vector3(0.9, 0.5, 0.6), 0.12)
	for k in 3:
		_biglia(c, Vector3(0.75 + k * 0.24, 0.60, 3.05 + 0.10 * (k % 2)), 0.14, k % 2, 0.7, 6)
	_bordo(c, Vector3(-0.30, 2.78, z + 0.55), 1, 1.15)
	c.lumi.append([c._t * Vector3(-0.2, 2.1, z + 1.7), 2.5, 8.5, CALDO])
	var t := c._t                                            # dietro: la barca tirata in secco, le nasse, le cime
	c._t = t * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	_barca_ritta(c, Vector3(3.05, 0, 2.72), 2.7, -0.07)
	_remo(c, Vector3(3.95, 2.5, 2.80), Vector3(4.15, 0.05, 3.28))
	for q: Array in [[-3.65, 0.0, 0.10], [-2.66, 0.0, -0.12], [-3.20, 0.47, 0.28]]:
		_nassa(c, Vector3(q[0], q[1], 3.16), q[2])
	for l: float in [-0.32, 0.36]:
		_matassa(c, Vector3(l, 2.0, z + 0.10), 0.32)
	c.botte(Vector3(-1.72, 0, 3.12), 0.36, 0.85)
	c._t = t


## Una nassa: il fondo di assi, tre archi di giunco, la rete tutt'attorno.
func _nassa(c: Cantiere, o: Vector3, giro := 0.0) -> void:
	var t := c._t
	c._t = t * Transform3D(Basis(Vector3.UP, giro), o)
	var arco := [Vector3(0, 0.05, 0.27), Vector3(0, 0.35, 0.22), Vector3(0, 0.47, 0), Vector3(0, 0.35, -0.22), Vector3(0, 0.05, -0.27)]
	c.scatola(Vector3(0, 0.04, 0), Vector3(0.88, 0.07, 0.56), K.RITTE, "s")
	var l := Vector3(0.40, 0, 0)
	for k in 4:
		for x: float in [-1.0, 0.0, 1.0]:
			_listello(c, arco[k] + l * x, arco[k + 1] + l * x, 0.055, 0.055)
		var v0 := k * 0.12
		c.quadro(arco[k + 1] - l, arco[k + 1] + l, arco[k] + l, arco[k] - l, K.RETE, PackedVector2Array([Vector2(0, v0 + 0.12), Vector2(0.32, v0 + 0.12), Vector2(0.32, v0), Vector2(0, v0)]))
	for s: float in [-1.0, 1.0]:
		var f: Array = arco if s < 0.0 else [arco[4], arco[3], arco[2], arco[1], arco[0]]
		var uv := PackedVector2Array(f.map(func(p: Vector3) -> Vector2: return Vector2(p.z, -p.y) * 0.4))
		c.quadro(f[0] + l * s, f[1] + l * s, f[2] + l * s, f[3] + l * s, K.RETE, uv.slice(0, 4))
		c.quadro(f[0] + l * s, f[3] + l * s, f[4] + l * s, f[0] + l * s, K.RETE, PackedVector2Array([uv[0], uv[3], uv[4], uv[0]]))
	c._t = t


## Un pezzo di qualcos'altro sopra la falda di un tetto: una lastra di rame, un telo, dove la barca ha ceduto.
func _nastro_tetto(c: Cantiere, v: Scafo, o: Vector3, giro: float, s0: float, s1: float, q0: float, q1: float, lato: float, strato: int) -> void:
	var t := c._t
	c._t = t * Transform3D(Basis(Vector3.UP, giro) * Basis(Vector3.BACK, PI), o + Vector3(0, v.h, 0)) * Transform3D(Basis(), Vector3(0, 0, -v.l * 0.5))
	c.grande = true
	_nastro(c, v, q0, q1, s0, s1, lato, strato, (q1 - q0) * v.h * 0.34, 0.14, 1.2)
	for s: float in [s0, s1]:
		c.trave(v.fuori(s, q0, lato, 0.15), v.fuori(s, q1, lato, 0.15), 0.10, 0.06, K.TRAVE)
	c.grande = false
	c._t = t


## Il maestro d'ascia: due piani in fondo, davanti la barca che sta facendo, sotto la tenda di una vela.
func _maestro(c: Cantiere, w: float, d: float) -> void:
	var v := _scafo_casa(11.6, 3.15, 2.9, false)
	var m := Vector3(0, 0, -1.35)
	var o := Vector3(0.2, 5.15, -1.35)
	var tetti := [[v, o, PI * 0.5]]
	c.scatola(Vector3(0, 0.10, 0), Vector3(w * 2.0 - 0.2, 0.20, d * 2.0 - 0.2), K.PIETRA, "s", Vector2.ZERO, K.PONTILE)
	c.qui(m)
	c.corpo(4.3, 1.85, 0.2, 2.75, K.SECCO, 0.72, 0.6)
	c.uscio(3.0, 0.20, 1.5, 2.1, 1.85, 3, 0.26)
	# la bottega, aperta: la rastrelliera degli attrezzi
	c.quadretto(-3.9, 0.95, 1.4, 2.35, 1.88, K.RITTE, Rect2(0, 0, 1.32, 0.35))
	for x: float in [-3.95, -1.25, 1.45]:
		c.trave(Vector3(x, 0.2, 1.92), Vector3(x, 2.7, 1.92), 0.20, 0.18)
	for k in 6:
		var x := -3.5 + k * 0.42
		c.palo(Vector3(x, 1.35, 1.98), Vector3(x, 2.05, 1.98), 0.025, 0.025, K.TRAVE, 5)
		c.trave(Vector3(x - 0.11, 2.04, 1.99), Vector3(x + 0.13, 2.0 + 0.05 * (k % 2), 1.99), 0.05, 0.16 - 0.03 * (k % 3), K.FERRO)
	c.trave(Vector3(-0.9, 2.05, 2.0), Vector3(1.0, 1.95, 2.0), 0.03, 0.22, K.FERRO)
	c.scatola(Vector3(-1.25, 0.95, 2.12), Vector3(5.4, 0.12, 0.55), K.TRAVE, "")
	_attorno(c, 4.3, 1.85, func(k: int, q: float) -> void:
		var l := 4.3 if k % 2 == 0 else 1.85
		for i in 7 if k % 2 == 0 else 4:
			var x := lerpf(-l, l, i / (6.0 if k % 2 == 0 else 3.0))
			c.trave(Vector3(x, 2.86, q - 0.4), Vector3(x, 2.86, q + 0.55), 0.20, 0.22), m)
	c.qui(m)
	c.scatola(Vector3(0, 2.99, 0), Vector3(9.2, 0.12, 4.3), K.TRAVE, "")
	c.qui()
	_pareti(c, tetti, 4.55, 2.10, 3.0, K.FASCIAME, m)
	_ombra_muri(c, 4.3, 1.85, 0.0, 3.0, m)
	_ombra_muri(c, 4.55, 2.10, 2.95, 5.8, m)
	_spigoli(c, 4.55, 2.10, 2.98, 5.3, 0.28, m)
	_attorno(c, 4.55, 2.10, func(k: int, q: float) -> void:
		for x: float in ([-2.9, 0.0, 2.9] if k % 2 == 0 else [0.0]):
			c.finestra(x, 3.65, 1.45, 1.10, q, (k + int(x)) % 3 != 1)
		if k % 2 == 1:
			_oblo(c, 0.0, 5.75, 0.5, q, 2), m)
	_tetto(c, v, o, PI * 0.5, 9, {"buchi": [[1.0, 5, 6, 0.20, 0.36]]}, [0.36, 0.72])
	var t := c._t
	c.grande = true
	c._t = t * Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.BACK, PI), o + Vector3(0, v.h, 0)) * Transform3D(Basis(), Vector3(0, 0, -v.l * 0.5))
	_paratia(c, v, 0.004, K.RITTE)
	c.grande = false
	# la barca sullo scalo: la chiglia, le ordinate, i primi quattro corsi
	var b := Scafo.new()
	b.l = 5.0
	b.b = 1.02
	b.h = 1.15
	b.prua = 0.45
	b.slancio = 0.7
	b.sella = 0.35
	b.alza = 0.12
	b.tondo = Vector2(0.55, 1.5)
	c._t = t * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-3.5, 0.72, 2.05))
	_ombra_scafo(c, b, 3, 2)
	c.tinta = Color(1.0, 0.74, 0.44)                         # legno nuovo, ancora chiaro: in mezzo al catrame si vede subito
	_pelle(c, b, 9, {"ultimo": 4, "marea": 0, "passo": 0.8, "salto": 0.03, "dentro": true, "luce": 0.92, "strato": K.OSSO})
	c.tinta = Color(1.0, 0.82, 0.56)
	for lato: float in [-1.0, 1.0]:
		for k in 9:
			_ordinata(c, b, 0.03 + k * 0.112, 0.02, 1.06 + 0.05 * (k % 2), lato, 0.10, 0.02, K.OSSO, 4)
		_cinta(c, b, 0.96, 0.0, 0.98, lato, 0.07, 0.10, K.OSSO, 0.05, 0.8)
	_chiglia(c, b, 0.0, 1.0, 0.18, K.OSSO)
	_ruota(c, b, 1.0, 0.17, K.OSSO, 0.25)
	c.tinta = Color.WHITE
	c._t = t
	for x: float in [-3.0, -1.0, 0.9]:
		c.scatola(Vector3(x, 0.44, 2.05), Vector3(0.26, 0.46, 1.5), K.TRAVE, "s")
	# la vela tesa sopra, le tavole, i trucioli
	for x: float in [-4.6, 0.7]:
		c.palo(Vector3(x, 0.0, 3.35), Vector3(x, 3.0, 3.35), 0.10, 0.08, K.TRAVE, 6)
	_vela(c, [Vector3(-4.7, 3.55, 0.8), Vector3(0.8, 3.55, 0.8), Vector3(0.8, 2.95, 3.45), Vector3(-4.7, 2.95, 3.45)], 3, -0.25, {2: [0.8, 1, 1, 0.7, 1, 1, 0.9, 1, 1]}, 8, 0.05)
	for k in 5:
		c.trave(Vector3(1.9 + 0.05 * (k % 2), 0.28 + 0.13 * k, 2.95), Vector3(4.6 - 0.12 * (k % 3), 0.28 + 0.13 * k, 2.95), 0.42 - 0.05 * (k % 2), 0.11, K.RITTE)
	_rotolo(c, Vector3(4.2, 0.2, 1.5), 0.34)
	_bordo(c, Vector3(1.95, 2.78, 0.95), 1, 1.15)
	c.lumi.append([c._t * Vector3(0.9, 2.2, 3.1), 2.5, 9.0, CALDO])
	# i tronchi da segare di fianco, le tavole nuove e le storte ad asciugare contro il muro di dietro
	for l: float in [-1.0, 1.0]:
		_conci(c, Vector3(l * 4.3, 0.2, -3.20), 2.55, Vector2(-l, 1))
	_conci(c, Vector3(4.3, 0.2, 0.50), 2.55, Vector2(-1, -1), 1.10)
	c._t = t * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO)
	c.legna(1.75, 2.1, 1.05, 4.36, 0.55)
	for x: float in [0.02, 0.50]:
		c.trave(Vector3(x, 0.2, 4.98), Vector3(x, 2.95, 4.52), 0.08, 0.10)
	for k in 7:
		_listello(c, Vector3(0.0, 0.52 + k * 0.36, 4.925 - k * 0.060), Vector3(0.52, 0.52 + k * 0.36, 4.925 - k * 0.060), 0.06, 0.06)
	c._t = t * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	for k in 7:
		var x := -3.55 + k * 0.40
		c.trave(Vector3(x, 0.2, 3.46), Vector3(x + 0.05 * ((k * 3) % 4 - 1.5), 2.20 + 0.22 * ((k * 5) % 3), 3.27), 0.36, 0.07, K.PONTILE, Vector2(0.51, 0.65) if k % 3 else Vector2(0.68, 0.82))
	c.finestra(0.35, 1.30, 1.10, 0.95, 3.20, false)
	for k in 3:
		var x := 1.75 + k * 0.62
		c.curva([Vector3(x - 0.30, 0.25, 3.44), Vector3(x + 0.05, 0.95, 3.40), Vector3(x + 0.12, 1.65, 3.34), Vector3(x - 0.18, 2.25 - 0.18 * k, 3.28)], [0.10, 0.12, 0.10, 0.07], K.CORTECCIA, 6, 2)
	c._t = t


## La lanternaia della nebbia: chi esce in mare compra da lei la luce per tornare. Due barche affiancate, con la prua sulla strada e una lanterna appesa per una.
func _lanternaia(c: Cantiere, w: float, d: float) -> void:
	var v := _scafo_casa(9.0, 2.62, 2.5)
	v.prua = 0.48
	v.poppa = 0.36
	v.sella = 0.0
	var tetti := [[v, Vector3(-2.38, 3.15, 0.35), 0.0], [v, Vector3(2.38, 3.15, 0.35), 0.0]]
	w -= 0.65
	d -= 0.65
	_pietra(c, w, d, 0.8, 0.4, 0.35)
	_pareti(c, tetti, w - 0.05, d - 0.05, 0.8, K.FASCIAME)
	_ombra_muri(c, w, d, 0.0, 3.4)
	_spigoli(c, w - 0.05, d - 0.05, 0.7, 3.4, 0.28)
	var z := d - 0.05
	c.trave(Vector3(-w, 0.85, z + 0.05), Vector3(w, 0.85, z + 0.05), 0.20, 0.22)
	c.trave(Vector3(-w, 3.02, z + 0.08), Vector3(w, 3.02, z + 0.08), 0.24, 0.26)
	c.uscio(0.0, 0.10, 1.5, 2.15, z + 0.20, 4, 0.26)
	# la vetrina: vetri verdi e d'ambra a scacchi, e davanti le lanterne finite
	for l: float in [-1.0, 1.0]:
		var era := c.tinta
		for i in 4:
			for j in 2:
				var x := l * 2.55 - 1.24 + i * 0.62
				var r: Rect2 = VETRO[(i + j + int(l > 0.0)) % 2]
				c.tinta = Color(VERDE, 0.9) if (i + j + int(l > 0.0)) % 2 == 0 else Color(1, 1, 1, 0.9)
				c.quadretto(x, 1.15 + j * 0.68, x + 0.62, 1.83 + j * 0.68, z + 0.03, K.ONDE, r)
		c.tinta = era
		for i in 5:
			c.trave(Vector3(l * 2.55 - 1.24 + i * 0.62, 1.10, z + 0.06), Vector3(l * 2.55 - 1.24 + i * 0.62, 2.56, z + 0.06), 0.07, 0.08)
		c.trave(Vector3(l * 2.55 - 1.24, 1.83, z + 0.06), Vector3(l * 2.55 + 1.24, 1.83, z + 0.06), 0.08, 0.07)
		c.scatola(Vector3(l * 2.55, 1.02, z + 0.24), Vector3(2.8, 0.12, 0.55), K.TRAVE, "")
		c.trave(Vector3(l * 2.55 - 1.36, 2.62, z + 0.10), Vector3(l * 2.55 + 1.36, 2.62, z + 0.10), 0.16, 0.16)
		for k in 4:
			_biglia(c, Vector3(l * 2.55 - 0.95 + k * 0.62, 1.22, z + 0.30), 0.13 + 0.02 * (k % 2), (k + int(l > 0.0)) % 2, 1.0, 7)
		# le lanterne appese alla gronda, a tre altezze
		for k in 3:
			var x := l * (1.15 + k * 1.15)
			c.trave(Vector3(x, 3.02, z), Vector3(x, 3.02, 3.42), 0.07, 0.08)
			c.palo(Vector3(x, 3.0, 3.34), Vector3(x, 2.88 - 0.22 * ((k + 1) % 3), 3.34), 0.016, 0.016, K.CORDA, 4)
			_bordo(c, Vector3(x, 2.88 - 0.22 * ((k + 1) % 3), 3.34), (k + int(l > 0.0)) % 2, 0.85, 1.7)
	_attorno(c, w - 0.05, z, func(k: int, q: float) -> void:
		if k != 0:
			for x: float in [-1.6, 1.6]:
				_oblo(c, x, 1.9, 0.42, q, 3 if (k + int(x > 0.0)) % 2 else 2, 1.0))
	# il frontone fra le due barche, con l'occhio di vetro che è la sua insegna
	c.quadro(Vector3(-0.12, 5.35, z + 0.06), Vector3(0.12, 5.35, z + 0.06), Vector3(1.55, 3.1, z + 0.06), Vector3(-1.55, 3.1, z + 0.06), K.RITTE)
	_oblo(c, 0.0, 3.92, 0.50, z + 0.10, 3, 1.6)
	for l: float in [-1.0, 1.0]:
		c.trave(Vector3(l * 1.62, 3.05, z + 0.14), Vector3(0, 5.42, z + 0.14), 0.18, 0.16)
	for t: Array in tetti:
		_tetto(c, v, t[1], t[2], 8, {"passo": 1.3}, [0.42] if (t[1] as Vector3).x < 0.0 else [0.30, 0.58])
		var x := (t[1] as Vector3).x
		_fanale(c, Vector3(x, 4.95, 4.72), 0.95, 0, 1.9)
	c.trave(Vector3(0, 3.05, -3.2), Vector3(0, 3.05, 3.4), 0.44, 0.12, K.RAME)
	c.botte(Vector3(-4.35, 0, 3.05), 0.38, 0.9)
	c.cassa(Vector3(4.2, 0, 3.0), Vector3(0.85, 0.6, 0.6), -0.1)
	_biglia(c, Vector3(4.1, 0.74, 3.0), 0.15, 0, 1.0, 7)
	c.lumi.append([c._t * Vector3(0.0, 2.2, z + 2.0), 3.0, 9.5, CHIARO_SALE])
	var g := c._t                                            # dietro: i vetri a raffreddare sugli scaffali, i galleggianti nella rete, i fanali da aggiustare
	c._t = g * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	_rete(c, Vector3(-4.05, 2.74, 3.02), Vector3(-2.35, 2.80, 3.02), 1.55, 0.10, Vector3(0, 0, 0.12), 5, 0.12)
	for j in 2:
		c.scatola(Vector3(3.20, 1.00 + j * 0.66, 3.02), Vector3(1.85, 0.08, 0.40), K.TRAVE, "")
		for k in 5 - j:
			if (k + j) % 3 == 2:
				_biglia(c, Vector3(2.52 + k * 0.36 + j * 0.15, 1.17 + j * 0.66, 3.04), 0.14, k % 2, 0.9, 6)
			else:
				_fiasco(c, Vector3(2.52 + k * 0.36 + j * 0.15, 1.04 + j * 0.66, 3.04), 0.95 + 0.12 * (k % 2), (k + j) % 2)
	for l: float in [-1.0, 1.0]:
		c.trave(Vector3(3.20 + l * 0.86, 0.75, 2.92), Vector3(3.20 + l * 0.86, 2.30, 2.92), 0.09, 0.12)
	c.cassa(Vector3(-0.35, 0, 3.12), Vector3(1.05, 0.70, 0.62), 0.05)
	c.cassa(Vector3(0.65, 0, 3.10), Vector3(0.72, 0.50, 0.56), -0.12)
	_fanale(c, Vector3(-0.50, 0.70, 3.12), 0.52, 1, 0.5)
	_fanale(c, Vector3(0.62, 0.50, 3.10), 0.46, 0, 0.6)
	c._t = g


## L'affumicatoio: muri di mattoni neri, il fumo che esce dal camino, i pesci in fila sotto la gronda, le barili del sale.
func _affumicatoio(c: Cantiere, w: float, d: float) -> void:
	var v := _scafo_casa(12.6, 4.1, 2.9)
	var o := Vector3(0, 3.0, 0)
	var tetti := [[v, o, PI * 0.5]]
	w -= 0.7
	d -= 0.8
	_pietra(c, w, d, 0.9, 0.4, 0.35)
	c.corpo(w - 0.05, d - 0.05, 0.9, 2.45, K.MATTONE, 0.7, 0.9)
	_ombra_muri(c, w, d, 0.0, 3.6)
	_ombra_muri(c, 0.65, 0.65, 2.6, 8.3, Vector3(2.7, 0, -1.0))
	_pareti(c, tetti, w - 0.04, d - 0.04, 2.45, K.CARBONE)
	_spigoli(c, w - 0.05, d - 0.05, 0.8, 3.4, 0.30)
	var z := d - 0.05
	c.trave(Vector3(-w, 2.45, z + 0.05), Vector3(w, 2.45, z + 0.05), 0.20, 0.22)
	_caldo(c)
	c.uscio(1.7, 0.10, 1.5, 2.15, z + 0.25, 3, 0.26)
	# la bocca: una nicchia di pietra, la brace in terra, i pesci appesi neri contro il rosso, le sbarre
	c.quadretto(-3.3, 0.95, -0.5, 2.25, z + 0.02, K.CARBONE, Rect2(0.1, 0.1, 0.7, 0.32))
	c.quadretto(-3.2, 0.95, -0.6, 1.36, z + 0.05, K.BRACE, Rect2(0, 0.30, 1.1, 0.17))
	c.scatola(Vector3(-1.9, 0.86, z + 0.20), Vector3(3.3, 0.20, 0.44), K.PIETRA, "")
	c.scatola(Vector3(-1.9, 2.36, z + 0.20), Vector3(3.5, 0.30, 0.46), K.PIETRA, "")
	for l: float in [-1.0, 1.0]:
		c.scatola(Vector3(-1.9 + l * 1.50, 1.58, z + 0.18), Vector3(0.36, 1.34, 0.40), K.PIETRA)
	for k in 6:
		_pesce(c, Vector3(-2.95 + k * 0.42, 2.18, z + 0.12), 0.62, 0.3 + k, Color(0.16, 0.10, 0.08))
	for k in 7:
		c.palo(Vector3(-3.05 + k * 0.385, 0.95, z + 0.30), Vector3(-3.05 + k * 0.385, 2.25, z + 0.30), 0.026, 0.026, K.FERRO, 4)
	c.trave(Vector3(-3.3, 1.62, z + 0.30), Vector3(-0.5, 1.62, z + 0.30), 0.05, 0.06, K.FERRO)
	for k in 3:
		c.fiamma(Vector3(-2.75 + k * 0.80, 0.94, z + 0.14), 0.42 + 0.10 * (k % 2), 0.0)
	c.finestra(3.55, 1.45, 0.8, 0.95, z, true)
	_attorno(c, w - 0.05, z, func(k: int, q: float) -> void:
		if k != 0:
			var l := z if k % 2 == 1 else w
			c.trave(Vector3(-l, 2.45, q + 0.05), Vector3(l, 2.45, q + 0.05), 0.20, 0.22)
			c.finestra(0.0, 1.28, 1.4, 0.95, q, k != 2)
			_oblo(c, 0.0, 3.75, 0.44, q, 2, 0.5)
			if k == 2:                                       # la legna di quercia, i barili del sale, le grate di ferro da grattare
				c.legna(-2.65, 2.3, 1.10, q + 0.18, 0.55)
				c.botte(Vector3(1.55, 0, q + 0.44), 0.38, 0.92)
				c.botte(Vector3(2.42, 0, q + 0.40), 0.36, 0.86)
				c.trave(Vector3(3.55, 0.02, q + 0.62), Vector3(3.50, 1.72, q + 0.12), 1.05, 0.05, K.RAME))
	_tetto(c, v, o, PI * 0.5, 9, {"buchi": [[1.0, 4, 5, 0.24, 0.40], [-1.0, 5, 6, 0.55, 0.70]]}, [0.46])
	_nastro_tetto(c, v, o, PI * 0.5, 0.18, 0.44, 0.34, 0.70, 1.0, K.RAME)
	_nastro_tetto(c, v, o, PI * 0.5, 0.50, 0.74, 0.44, 0.80, -1.0, K.RAME)
	# il camino
	var f := Vector3(2.7, 0, -1.0)
	c.prisma(f, 0.95, 0.72, 2.6, 7.2, K.MATTONE, 4)
	c.prisma(f, 0.92, 0.92, 7.1, 7.4, K.PIETRA, 4, 0.0, K.CARBONE, true)
	for k in 4:
		var a := PI * 0.25 + k * PI * 0.5
		c.trave(f + Vector3(sin(a) * 0.6, 7.4, cos(a) * 0.6), f + Vector3(sin(a) * 0.6, 7.95, cos(a) * 0.6), 0.10, 0.10, K.FERRO)
	c.prisma(f, 1.05, 0.10, 7.9, 8.5, K.RAME, 4, 1.0, -1, true)
	_camini.append(c._t * (f + Vector3(0, 7.7, 0)))
	# i pesci: due file sotto la gronda, una fuori su due pali
	var fumati := Color(0.86, 0.56, 0.30)
	for x: float in [-4.2, -0.35, 0.55, 4.2]:
		c.trave(Vector3(x, 2.92, z), Vector3(x, 2.86, 3.46), 0.09, 0.10)
	_pesci(c, Vector3(-4.2, 2.84, 3.40), Vector3(-0.35, 2.84, 3.40), 8, 0.60, fumati)
	_pesci(c, Vector3(-4.2, 2.90, 3.02), Vector3(-0.35, 2.90, 3.02), 7, 0.52, fumati)
	_pesci(c, Vector3(0.55, 2.84, 3.40), Vector3(4.2, 2.84, 3.40), 7, 0.55, fumati)
	c.legna(-1.9, 2.4, 0.72, z + 0.10, 0.55)
	c.botte(Vector3(-4.25, 0.0, 3.05), 0.40, 0.95)
	c.botte(Vector3(3.55, 0.0, 3.05), 0.40, 0.95)
	c.botte(Vector3(4.35, 0.0, 2.85), 0.38, 0.90)
	_bordo(c, Vector3(0.30, 2.86, z + 0.60), 1, 1.15)
	c.lumi.append([c._t * Vector3(-0.4, 2.0, z + 1.8), 2.8, 9.0, Color(1.0, 0.62, 0.34)])
	_caldo(c, false)


# ------------------------------------------------------------------ la piazza e i banchi
## L'ancora dell'ammiraglia: quando la nebbia li ha buttati a riva l'hanno calata qui, e non è più venuta su. Un braccio è dentro la pietra; la catena le gira attorno e va sotto terra.
func _piazza(c: Cantiere) -> void:
	c.prisma(Vector3.ZERO, 1.30, 1.20, 0.0, 0.34, K.PIETRA, 10, 0.0, K.LASTRE)
	c.prisma(Vector3(0.05, 0, 0.0), 1.02, 0.86, 0.34, 0.74, K.SECCO, 9, 0.0, K.LASTRE)
	for k in 6:                                              # la pietra che il ferro ha alzato
		var a := 2.2 + k * 0.62
		c.qui(Vector3(sin(a) * 0.72, 0.46, cos(a) * 0.72), a, Vector3(0.5 + 0.12 * (k % 3), 0, 0.2 * (k % 2)))
		c.scatola(Vector3(0, 0.12, 0), Vector3(0.52, 0.22, 0.40 + 0.1 * (k % 2)), K.PIETRA, "")
	_ombra_muri(c, 1.1, 1.1, 0.0, 0.7)
	c.qui(Vector3(0.42, 0.86, 0), 0.28, Vector3(0, 0, 0.40))
	_ancora(c, 1.0)
	_ombra_palo(c, Vector3(0, -0.1, 0), Vector3(0, 4.5, 0), 0.22)
	_ombra_palo(c, Vector3(0, 3.92, -1.4), Vector3(0, 3.92, 1.4), 0.24)
	for s: float in [-1.0, 1.0]:
		_ombra_palo(c, Vector3.ZERO, Vector3(s * 1.30, 0.42, 0), 0.20, 3)
		_ombra_palo(c, Vector3(s * 1.30, 0.42, 0), Vector3(s * 1.90, 1.55, 0), 0.24, 3)
	# la fune coi segni e coi nodi di chi parte
	var giro := []
	for k in 9:
		var a := TAU * k / 8.0
		giro.append(Vector3(sin(a) * 0.36, 2.15 + 0.05 * sin(k * 2.4), cos(a) * 0.34))
	for k in 8:
		c.palo(giro[k], giro[k + 1], 0.075, 0.075, K.CORDA, 6)
	var cima: Vector3 = c._t * Vector3(0, 4.55, 0)
	var ceppo := [c._t * Vector3(0, 3.92, 1.30), c._t * Vector3(0, 3.92, -1.30)]
	var fune := [c._t * Vector3(0.1, 2.10, 0.36), c._t * Vector3(-0.2, 2.10, 0.34)]
	c.qui()
	var via := c.casa.affine_inverse()
	for k in 4:
		var p: Vector3 = via * (fune[0] as Vector3).lerp(fune[1], k / 3.0)
		c.carta(p + Vector3(0, -0.04, 0.05), 0.19, 0.62 + 0.14 * (k % 2), k + 1)
	for k in 2:
		var p: Vector3 = via * (ceppo[k] as Vector3)
		_bordo(c, p - Vector3(0, 0.24, 0), k, 1.05, 1.7)
	# la catena: dalla cicala giù, un giro attorno alla pietra, e sotto
	var fila := []
	var da: Vector3 = via * cima
	for p: Vector3 in [da, Vector3(-1.02, 3.5, -0.30), Vector3(-1.10, 2.2, -0.42), Vector3(-1.14, 1.1, -0.36), Vector3(-1.10, 0.52, 0.0), Vector3(-0.86, 0.46, 0.66), Vector3(-0.2, 0.44, 1.04), Vector3(0.55, 0.44, 0.96), Vector3(1.05, 0.42, 0.45), Vector3(1.22, 0.10, -0.12)]:
		fila.append(p)
	_maglie(c, fila, 0.40, 0.058)
	_caldo(c)
	for k in 9:
		var a := TAU * (k + 0.5) / 9.0
		c.candela(Vector3(sin(a) * 1.08, 0.34, cos(a) * 1.08), 0.13 + 0.07 * (k % 3))
	_caldo(c, false)
	for k in 6:
		var a := TAU * k / 6.0 + 0.25
		_conchiglia(c, Vector3(sin(a) * 1.10, 0.36, cos(a) * 1.10), 0.15 + 0.05 * (k % 2), a)
	c.lumi.append([c._t * Vector3(0.3, 3.3, 2.7), 3.7, 10.5, CHIARO_SALE])


## Un banco è mezza barca col fondo contro chi compra, sotto un pezzo di vela.
func _banco(c: Cantiere, ruolo: String) -> void:
	for x in [-1.95, 1.95]:
		c.palo(Vector3(x, 0, 0.72), Vector3(x, 2.92, 0.72), 0.085, 0.07, K.TRAVE, 6)
		c.palo(Vector3(x, 0, -0.70), Vector3(x, 3.45, -0.70), 0.085, 0.07, K.TRAVE, 6)
		c.prisma(Vector3(x, 0, 0.72), 0.11, 0.11, 1.15, 1.45, K.CORDA, 6, 1.0, K.CORDA, true)
		c.trave(Vector3(x, 3.38, -0.85), Vector3(x, 2.86, 0.95), 0.09, 0.10)
	c.trave(Vector3(-2.2, 2.90, 0.72), Vector3(2.2, 2.90, 0.72), 0.12, 0.13)
	c.trave(Vector3(-2.2, 3.40, -0.70), Vector3(2.2, 3.40, -0.70), 0.12, 0.13)
	_vela(c, [Vector3(-2.3, 3.54, -1.0), Vector3(2.3, 3.54, -1.0), Vector3(2.25, 2.96, 1.10), Vector3(-2.25, 2.96, 1.10)], 2, -0.16, {}, 6, 0.045)
	for i in 8:                                              # l'orlo, stracciato
		var x0 := lerpf(-2.25, 2.25, i / 8.0)
		var x1 := lerpf(-2.25, 2.25, (i + 1) / 8.0)
		var orlo := 0.26 + 0.13 * ((i * 3) % 4) / 3.0
		var u := 0.58 + 0.04 * (i % 3)                       # il pezzo di vela senza toppe
		c.tinta = [Color(0.42, 0.92, 0.72), Color(1.0, 0.96, 0.88)][i % 2]
		c.quadro(Vector3(x0, 2.96, 1.12), Vector3(x1, 2.96, 1.12), Vector3(x1, 2.96 - orlo, 1.13), Vector3(x0, 2.96 - orlo, 1.13), K.VELA, PackedVector2Array([Vector2(u, 0.285), Vector2(u + 0.14, 0.285), Vector2(u + 0.14, 0.285 + orlo * 0.25), Vector2(u, 0.285 + orlo * 0.25)]))
		c.appeso(0.0, 0.0, 0.35, 0.35)
	c.tinta = Color.WHITE
	# la fiancata: tre corsi panciuti, le ordinate, il piano sopra
	for j in 3:
		var z0: float = [0.56, 0.72, 0.78, 0.76][j]
		var z1: float = [0.56, 0.72, 0.78, 0.76][j + 1]
		var y0: float = [0.0, 0.30, 0.62, 0.92][j]
		var y1: float = [0.0, 0.30, 0.62, 0.92][j + 1]
		var riga: int = [7, 6, 2][j]
		c.quadro(Vector3(-2.05, y1, z1), Vector3(2.05, y1, z1), Vector3(2.0, y0, z0 + 0.03), Vector3(-2.0, y0, z0 + 0.03), K.FASCIAME, PackedVector2Array([Vector2(0, riga * 0.125), Vector2(1.02, riga * 0.125), Vector2(1.02, riga * 0.125 + 0.123), Vector2(0, riga * 0.125 + 0.123)]))
		if j == 0:
			c.ombra(1.0, 1.0, 0.6, 0.6)
	c.scatola(Vector3(0, 0.46, 0.18), Vector3(4.0, 0.90, 0.74), K.ASSI, "s")
	_ombra_muri(c, 2.1, 0.55, 0.0, 0.95, Vector3(0, 0, 0.30))
	for x: float in [-1.95, 1.95]:
		_ombra_palo(c, Vector3(x, 0, 0.72), Vector3(x, 2.92, 0.72), 0.08, 3)
		_ombra_palo(c, Vector3(x, 0, -0.70), Vector3(x, 3.45, -0.70), 0.08, 3)
	for k in 5:
		var x := -1.9 + k * 0.95
		c.trave(Vector3(x, 0.0, 0.62), Vector3(x, 0.32, 0.79), 0.12, 0.10)
		c.trave(Vector3(x, 0.30, 0.79), Vector3(x, 0.96, 0.82), 0.12, 0.10)
	c.scatola(Vector3(0, 0.97, 0.38), Vector3(4.3, 0.10, 1.02), K.TRAVE, "")
	for s: float in [-1.0, 1.0]:                             # i fanali fuori dai pali, su un braccio: davanti al banco coprivano la faccia di chi vende
		c.trave(Vector3(s * 1.95, 2.68, 0.72), Vector3(s * 2.56, 2.80, 0.80), 0.07, 0.07)
		c.trave(Vector3(s * 1.95, 2.30, 0.72), Vector3(s * 2.34, 2.74, 0.77), 0.045, 0.045)
		_bordo(c, Vector3(s * 2.50, 2.74, 0.79), 0 if s < 0.0 else 1, 0.82, 1.6)
	c.lumi.append([c._t * Vector3(0, 2.0, 1.7), 2.4, 8.0, CHIARO_SALE])
	if ruolo == "armi":
		for k in 4:                                          # gli scudi, in fila sul fianco come su una nave
			_scudo(c, Vector3(-1.425 + k * 0.95, 0.52, 0.86), 0.37, k % 2)
		c.trave(Vector3(-1.75, 1.36, 0.02), Vector3(0.75, 1.36, 0.02), 0.06, 0.09)
		for x: float in [-1.70, 0.70]:
			c.trave(Vector3(x, 1.0, 0.0), Vector3(x, 1.44, 0.0), 0.10, 0.08)
		for k in 6:
			_sciabola(c, Vector3(-1.52 + k * 0.40, 1.30, 0.10), 0.72 + 0.08 * ((k * 2) % 3))
		# le fiocine, ritte contro il fondo: tre punte e l'asta
		var ferro := Color(0.54, 0.64, 0.72)
		for k in 4:
			var x := -1.5 + k * 1.0
			c.palo(Vector3(x, 0.05, -0.55), Vector3(x + 0.05, 2.30, -0.62), 0.032, 0.032, K.TRAVE, 5)
			c.tinta = ferro
			for u: float in [-0.14, 0.0, 0.14]:
				c.palo(Vector3(x + 0.05 + u, 2.36, -0.62), Vector3(x + 0.05 + u, 2.94 if u == 0.0 else 2.78, -0.63), 0.034, 0.004, K.OSSO, 4)
			c.trave(Vector3(x - 0.13, 2.36, -0.62), Vector3(x + 0.23, 2.36, -0.62), 0.06, 0.06, K.OSSO)
			c.tinta = Color.WHITE
		c.qui(Vector3(1.38, 1.06, 0.42), 0.4, Vector3(-PI * 0.5, 0, 0.3))
		_ancora(c, 0.17)
		c.qui()
		_rotolo(c, Vector3(1.62, 1.02, 0.52), 0.20, 2)
	else:
		# il gradino coi fiaschi, davanti i vasi e le conchiglie
		c.scatola(Vector3(-0.25, 1.13, 0.10), Vector3(3.3, 0.22, 0.30), K.RITTE, "sd")
		for k in 8:
			_fiasco(c, Vector3(-1.72 + k * 0.42, 1.24, 0.10), 0.92 + 0.22 * ((k * 2) % 3) * 0.5, [0, 1, 0, 0, 1, 0, 1, 0][k])
		for k in 4:
			var x := -1.55 + k * 0.62
			c.tinta = [Color(0.50, 0.86, 0.74), Color(1.0, 0.72, 0.46), Color(0.92, 0.96, 0.92), Color(0.50, 0.86, 0.74)][k]
			c.prisma(Vector3(x, 0, 0.60), 0.10, 0.17, 1.02, 1.17, K.OSSO, 8, 1.0)
			c.prisma(Vector3(x, 0, 0.60), 0.17, 0.12, 1.17, 1.32, K.OSSO, 8, 1.0, K.CARBONE)
			c.tinta = Color.WHITE
			if k % 2 == 0:
				_biglia(c, Vector3(x + 0.31, 1.14, 0.66), 0.11, (k / 2) % 2, 1.1, 6)
		_conchiglia(c, Vector3(1.02, 1.04, 0.62), 0.20, 0.3)
		_conchiglia(c, Vector3(1.42, 1.04, 0.56), 0.27, -0.4)
		for k in 6:                                              # le alghe ad asciugare
			var x := -1.7 + k * 0.66
			c.palo(Vector3(x, 3.34, -0.62), Vector3(x, 3.18, -0.62), 0.02, 0.03, K.CORDA, 4)
			c.fronda(Vector3(x, 3.22, -0.62), 0.78 + 0.12 * (k % 2), x * 3.0, 0.0)
		_pesci(c, Vector3(0.2, 2.88, 0.62), Vector3(1.9, 2.88, 0.62), 3, 0.42)


## Uno scudo tondo di piatto contro una parete che guarda +z: la faccia dipinta (0 la spira, 1 l'onda), il cerchio di rame, l'umbone.
func _scudo(c: Cantiere, p: Vector3, r: float, quale := 0) -> void:
	var m: Vector2 = [Vector2(0.755, 0.402), Vector2(0.245, 0.43)][quale]
	var largo: float = [0.20, 0.225][quale]
	var cerchio := func(k: float, f: float, z: float) -> Vector3: return p + Vector3(sin(TAU * k / 12.0) * f * r, cos(TAU * k / 12.0) * f * r, z)
	for k in range(0, 12, 2):
		var uv := PackedVector2Array([m])
		for i in 3:
			uv.append(m + Vector2(sin(TAU * (k + i) / 12.0), -cos(TAU * (k + i) / 12.0)) * largo)
		c.quadro(p + Vector3(0, 0, 0.09), cerchio.call(k, 0.92, 0.03), cerchio.call(k + 1, 0.92, 0.03), cerchio.call(k + 2, 0.92, 0.03), K.BANDIERE, uv)
	for k in 12:
		c.quadro(cerchio.call(k, 1.05, 0.045), cerchio.call(k + 1, 1.05, 0.045), cerchio.call(k + 1, 0.90, 0.055), cerchio.call(k, 0.90, 0.055), K.RAME, PackedVector2Array([Vector2(k * 0.1, 0.05), Vector2(k * 0.1 + 0.1, 0.05), Vector2(k * 0.1 + 0.1, 0.10), Vector2(k * 0.1, 0.10)]))
		c.quadro(cerchio.call(k, 1.05, -0.04), cerchio.call(k + 1, 1.05, -0.04), cerchio.call(k + 1, 1.05, 0.045), cerchio.call(k, 1.05, 0.045), K.RAME)
	for k in range(0, 12, 2):
		c.quadro(p + Vector3(0, 0, 0.17), cerchio.call(k, 0.20, 0.08), cerchio.call(k + 1, 0.20, 0.08), cerchio.call(k + 2, 0.20, 0.08), K.BRONZO)


## Una sciabola ritta nella rastrelliera: l'impugnatura fasciata, la guardia di rame, la lama che piega verso `via`. `o` è la guardia.
func _sciabola(c: Cantiere, o: Vector3, lunga := 0.95, via := 1.0) -> void:
	c.trave(o + Vector3(-0.14, 0, 0), o + Vector3(0.14, 0, 0), 0.08, 0.055, K.RAME)
	c.palo(o + Vector3(0, -0.24, 0), o, 0.030, 0.034, K.CORDA, 5)
	c.palo(o + Vector3(0, -0.29, 0), o + Vector3(0, -0.23, 0), 0.030, 0.044, K.RAME, 5)
	var era := c.tinta
	c.tinta = Color(0.54, 0.64, 0.72)
	var fili := [[0.0, 0.045, 0.045], [0.45, 0.050, 0.050], [0.80, 0.058, 0.050], [1.0, 0.0, 0.0]]
	var punto := func(k: int, l: float) -> Vector3:
		var t: float = fili[k][0]
		return o + Vector3(via * 0.16 * t * t + l * float(fili[k][1 if l * via < 0.0 else 2]), 0.03 + lunga * t, 0.0)
	for k in 3:
		var u := PackedVector2Array([Vector2(0.80, 0.30 - 0.06 * k), Vector2(0.83, 0.30 - 0.06 * k), Vector2(0.83, 0.36 - 0.06 * k), Vector2(0.80, 0.36 - 0.06 * k)])
		c.quadro(punto.call(k + 1, -1.0), punto.call(k + 1, 1.0), punto.call(k, 1.0), punto.call(k, -1.0), K.OSSO, u)
		c.quadro(punto.call(k + 1, 1.0), punto.call(k + 1, -1.0), punto.call(k, -1.0), punto.call(k, 1.0), K.OSSO, u)
	c.tinta = era


## Un fiasco di vetro col suo tappo di corda, posato su `p`.
func _fiasco(c: Cantiere, p: Vector3, m := 1.0, quale := 0) -> void:
	_vetri(c, p, 0.085 * m, 0.115 * m, 0.0, 0.17 * m, quale, 1.2)
	_vetri(c, p, 0.115 * m, 0.034 * m, 0.17 * m, 0.29 * m, quale, 0.9)
	c.prisma(p, 0.034 * m, 0.034 * m, 0.29 * m, 0.38 * m, K.RAME, 5, 1.0)
	c.prisma(p, 0.045 * m, 0.035 * m, 0.38 * m, 0.45 * m, K.CORDA, 5, 1.0, K.CORDA)


## Un palo d'ormeggio, più alto degli altri, col braccio di ferro e la lanterna di bordo.
func _lampione(c: Cantiere, quale: int) -> void:
	var o := c._t.origin
	var via := Vector3(-signf(o.x), 0, 0)
	if absf(o.z + 7.0) < 3.0 or absf(o.x) > 9.0:
		via = (Vector3(0, 0, -7) - o).normalized()
		via.y = 0.0
	var storto := Vector3(0.10 * sin(quale * 2.1), 3.45, 0.10 * cos(quale * 1.7))
	c.palo(Vector3.ZERO, storto, 0.17, 0.13, K.TRAVE, 7)
	_ombra_palo(c, Vector3.ZERO, storto, 0.14)
	_ombra_palo(c, storto * 0.72 + via * 0.84, storto * 0.95 + via * 0.84, 0.26)
	c.prisma(storto, 0.17, 0.15, -0.10, 0.06, K.RAME, 7, 1.0)
	c.prisma(storto, 0.15, 0.02, 0.06, 0.22, K.RAME, 7, 1.0)
	c.prisma(storto * 0.40, 0.19, 0.19, -0.18, 0.18, K.CORDA, 7, 1.0, K.CORDA, true)
	c.curva([storto * 0.78, storto * 0.86 + via * 0.34, storto * 0.985 + via * 0.62, storto * 0.985 + via * 0.86], [0.038, 0.036, 0.034, 0.030], K.FERRO, 5, 3)
	c.trave(storto * 0.93, storto * 0.975 + via * 0.60, 0.045, 0.045, K.FERRO)
	_bordo(c, storto * 0.985 + via * 0.84, 0 if quale % 4 != 2 else 1, 1.18, 1.8)
	# la luce sta in mezzo ai vetri: appena fuori, li schiarirebbe fino al bianco
	c.lumi.append([c._t * (storto * 0.985 + via * 0.84 - Vector3(0, 0.73, 0)), 2.9, 10.0, CHIARO_SALE if quale % 4 != 2 else CALDO])


# ------------------------------------------------------------------ altarino, campana, albero
func _elemento(c: Cantiere, tipo: String) -> void:
	match tipo:
		"altarino":
			_altarino(c)
		"campana":
			_campana(c)
		"desideri":
			_desideri(c)


## Una barca ritta sulla poppa, tagliata a metà: dentro, la polena di una nave che non è arrivata.
func _altarino(c: Cantiere) -> void:
	c.scatola(Vector3(0, 0.14, 0), Vector3(2.4, 0.28, 2.0), K.PIETRA, "s", Vector2.ZERO, K.LASTRE)
	c.scatola(Vector3(0, 0.42, -0.20), Vector3(1.9, 0.28, 1.3), K.PIETRA, "s", Vector2.ZERO, K.LASTRE)
	_ombra_muri(c, 1.0, 0.85, 0.0, 0.5)
	_ombra_muri(c, 0.90, 0.35, 0.5, 3.0, Vector3(0, 0, -0.62))
	for l: float in [-1.0, 1.0]:
		_ombra_palo(c, Vector3(l * 1.02, 0.28, 0.55), Vector3(l * 1.02, 2.65, 0.50), 0.08, 3)
	var v := Scafo.new()
	v.l = 2.5
	v.b = 0.92
	v.h = 0.95
	v.prua = 0.45
	v.slancio = 0.25
	v.sella = 0.05
	v.alza = 0.25
	v.tondo = Vector2(0.55, 1.5)
	var t := c._t
	# la prua in alto (z della barca → y), la chiglia dietro
	c._t = t * Transform3D(Basis(Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)), Vector3(0, 0.54, -0.72))
	_barca(c, v, 6, false)
	c._t = t
	c.scatola(Vector3(0, 0.86, -0.30), Vector3(1.30, 0.62, 0.62), K.FREGIO, "s", Vector2(0.4, 0.9), K.PIETRA)
	if not _polena.is_empty():
		var era := c.tinta
		var g := Transform3D(Basis(Vector3.UP, -0.55) * Basis(Vector3.RIGHT, 0.12) * Basis.from_scale(Vector3.ONE * 0.45), Vector3(0.24, 1.86, -0.22))
		c.tinta = Color(0.40, 0.92, 1.0)
		c.scolpito(_polena.rotta, g, K.OSSO, 2.0, 0.26)
		c.tinta = era
		_biglia(c, g * Vector3(0.50, 0.53, 0.98), 0.08, 0, 1.8, 6)
	for l: float in [-1.0, 1.0]:
		c.trave(Vector3(l * 1.02, 0.28, 0.55), Vector3(l * 1.02, 2.62, 0.50), 0.13, 0.13)
		_bordo(c, Vector3(l * 0.86, 2.60, 0.66), 0, 0.62, 1.6)
	c.trave(Vector3(-1.25, 2.68, 0.52), Vector3(1.25, 2.68, 0.52), 0.16, 0.16)
	var fila := c.corda(Vector3(-1.02, 2.42, 0.60), Vector3(1.02, 2.42, 0.60), 0.16, 0.05, K.CORDA, 6)
	for k in range(1, 6):                                    # corti in mezzo, dove guarda lei
		c.carta((fila[k] as Vector3) - Vector3(0, 0.04, -0.02), 0.15, 0.20 if k in [2, 3, 4] else 0.46, k)
	_caldo(c)
	for k in 7:
		c.candela(Vector3(-0.84 + k * 0.28, 0.56 if k % 2 == 0 else 0.28, 0.32 + 0.38 * (k % 2)), 0.13 + 0.05 * (k % 3))
	_caldo(c, false)
	for k in 3:
		_conchiglia(c, Vector3(-0.7 + k * 0.62, 0.30, 0.86), 0.13 + 0.03 * k, 0.3 * (k - 1))
	c.lumi.append([c._t * Vector3(0.25, 1.35, 1.75), 2.6, 6.5, Color(1.0, 0.82, 0.58)])


## La campana di bordo dell'ammiraglia, sotto un tettuccio di rame retto da quattro bitte. Quando c'è nebbia la suona chi passa.
func _campana(c: Cantiere) -> void:
	c.scatola(Vector3(0, 0.10, 0), Vector3(3.1, 0.20, 3.1), K.PIETRA, "s", Vector2.ZERO, K.LASTRE)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			c.palo(Vector3(sx * 1.40, 0.2, sz * 1.40), Vector3(sx * 1.10, 4.5, sz * 1.10), 0.20, 0.15, K.TRAVE, 8)
			c.prisma(Vector3(sx * 1.33, 0, sz * 1.33), 0.24, 0.23, 0.95, 1.40, K.CORDA, 8, 1.0, K.CORDA, true)
			c.prisma(Vector3(sx * 1.39, 0, sz * 1.39), 0.26, 0.24, 0.2, 0.42, K.RAME, 8, 1.0, K.RAME)
	for y in [3.95, 4.42]:
		for s in [-1.0, 1.0]:
			c.trave(Vector3(-1.5, y, s * 1.12), Vector3(1.5, y, s * 1.12), 0.18, 0.22)
			c.trave(Vector3(s * 1.12, y, -1.5), Vector3(s * 1.12, y, 1.5), 0.18, 0.22)
	_attorno(c, 1.23, 1.23, func(_k: int, z: float) -> void:
		c.quadretto(-1.0, 4.04, 1.0, 4.33, z - 0.06, K.ONDE, Rect2(0, 0, 1.7, 0.5)))
	c.trave(Vector3(-1.3, 4.40, 0), Vector3(1.3, 4.40, 0), 0.24, 0.28)
	c.tetto(2.5, 2.5, 4.55, 1.8, 0.5, 0.42, K.SCAGLIE, 0.62)
	_ombra_tetto(c, 2.5, 2.5, 4.55, 1.8, 0.5, 0.42)
	_ombra_palo(c, Vector3(0, 2.7, 0), Vector3(0, 4.0, 0), 0.60, 6)
	for a: float in [0.25, 0.75, 1.25, 1.75]:
		_ombra_palo(c, Vector3(sin(a * PI) * 1.98, 0.2, cos(a * PI) * 1.98), Vector3(sin(a * PI) * 1.56, 4.5, cos(a * PI) * 1.56), 0.15)
	# bronzo verde, il labbro largo, il fregio; la corda pende dalla bocca (campana.gd)
	var prof := [[2.62, 0.78], [2.74, 0.74], [2.95, 0.64], [3.45, 0.59], [3.78, 0.53], [3.96, 0.34], [4.02, 0.10]]
	for j in prof.size() - 1:
		c.prisma(Vector3.ZERO, prof[j][1], prof[j + 1][1], prof[j][0], prof[j + 1][0], K.BRONZO, 12, 3.0)
	c.prisma(Vector3.ZERO, 0.0, 0.72, 3.2, 2.63, K.FERRO, 12)
	for y: float in [3.02, 3.36]:
		c.prisma(Vector3.ZERO, 0.655, 0.655, y - 0.03, y + 0.03, K.RAME, 12, 1.0, -1, true)
	c.palo(Vector3(-0.18, 4.0, 0), Vector3(-0.10, 4.30, 0), 0.05, 0.05, K.FERRO, 5)
	c.palo(Vector3(0.18, 4.0, 0), Vector3(0.10, 4.30, 0), 0.05, 0.05, K.FERRO, 5)
	for s in [-1.0, 1.0]:
		c.trave(Vector3(s * 1.12, 3.92, 1.1), Vector3(s * 1.12, 3.92, 1.75), 0.08, 0.08, K.FERRO)
		_bordo(c, Vector3(s * 1.12, 3.88, 1.66), 0 if s < 0.0 else 1, 0.95, 1.7)
	c.lumi.append([c._t * Vector3(0, 3.0, 2.6), 2.5, 8.0, CHIARO_SALE])


## L'albero dei desideri è un albero di nave, spezzato: alle sartie ci si legano i segni e i pesci di carta, per chi è fuori.
func _desideri(c: Cantiere) -> void:
	c.prisma(Vector3.ZERO, 1.34, 1.22, 0.0, 0.46, K.SECCO, 9, 0.0, K.LASTRE)
	c.prisma(Vector3.ZERO, 0.60, 0.46, 0.46, 0.86, K.TRAVE, 8, 1.0, K.TRAVE)
	var cima := Vector3(0.45, 7.1, -0.10)
	c.palo(Vector3(0, 0.3, 0), cima, 0.31, 0.21, K.TRAVE, 8)
	_ombra_muri(c, 1.2, 1.2, 0.0, 0.45)
	_ombra_palo(c, Vector3(0, 0.3, 0), cima, 0.24)
	for k in 5:
		var a := k * 1.26
		c.palo(cima + Vector3(sin(a) * 0.12, -0.1, cos(a) * 0.12), cima + Vector3(sin(a) * 0.18, 0.45 + 0.3 * ((k * 2) % 3), cos(a) * 0.18), 0.08, 0.006, K.TRAVE, 4)
	for y: float in [2.3, 4.6]:
		c.prisma(Vector3(0, 0, 0).lerp(cima, y / 7.1), 0.33, 0.33, -0.10, 0.10, K.RAME, 8, 1.0, K.RAME, true)
	# il pennone, che pende da una parte, e appese le carpe di chi aspetta
	var croce := cima * 0.76
	c.palo(croce + Vector3(-3.0, -0.42, 0.32), croce + Vector3(2.75, 0.62, 0.22), 0.14, 0.10, K.TRAVE, 6)
	_ombra_palo(c, croce + Vector3(-3.0, -0.42, 0.32), croce + Vector3(2.75, 0.62, 0.22), 0.11)
	c.prisma(croce + Vector3(0, 0.08, 0.10), 0.30, 0.30, -0.18, 0.18, K.CORDA, 8, 1.0, K.CORDA, true)
	for x: float in [-2.7, 2.5]:
		c.palo(cima - Vector3(0, 0.35, 0), croce + Vector3(x, x * 0.18 + 0.05, 0.28), 0.035, 0.035, K.CORDA, 4)
	for k in 4:
		var x: float = [-2.75, -1.35, 0.95, 2.15][k]
		var giu: float = [0.55, 1.25, 0.75, 1.55][k]
		var p := croce + Vector3(x, x * 0.18, 0.28)
		c.palo(p, p - Vector3(0, giu, 0), 0.018, 0.018, K.CORDA, 3)
		_carpa(c, p - Vector3(0, giu, 0), Vector3(0.86, -0.34, 0.30), [1.25, 1.0, 1.15, 0.90][k], [1, 0, 2, 1][k])
	for k in 2:
		var x: float = [-2.05, 1.60][k]
		var p := croce + Vector3(x, x * 0.18 - 0.12, 0.28)
		c.palo(p + Vector3(0, 0.1, 0), p - Vector3(0, 0.3, 0), 0.014, 0.014, K.CORDA, 3)
		_bordo(c, p - Vector3(0, 0.26, 0), k, 0.90, 1.7)
	# le sartie, dalla cima al bordo della pietra, coi segni legati
	for k in 7:
		var a := TAU * k / 7.0 + 0.3
		var piede := Vector3(sin(a) * 1.16, 0.44, cos(a) * 1.16)
		var su: Vector3 = cima - Vector3(0, 0.9 + 0.12 * (k % 3), 0)
		c.palo(su, piede, 0.032, 0.038, K.CORDA, 4)
		for j in 5:
			var p := su.lerp(piede, 0.30 + 0.135 * j)
			var g := c._t
			c._t = g * Transform3D(Basis(Vector3.UP, a + 0.5 * sin(j * 2.1 + k)), p + Vector3(sin(a), 0, cos(a)) * 0.05)
			c.carta(Vector3.ZERO, 0.20, 0.50 + 0.12 * (j % 3), j * 3 + k)
			c._t = g
	_caldo(c)
	for k in 7:
		var a := TAU * (k + 0.5) / 7.0 + 0.3
		c.candela(Vector3(sin(a) * 1.06, 0.46, cos(a) * 1.06), 0.13 + 0.06 * (k % 3))
	_caldo(c, false)
	c.lumi.append([c._t * Vector3(0, 2.0, 2.0), 2.3, 7.5, CHIARO_SALE])


## Una carpa di carta, di quelle che si appendono per chi è via: la bocca è un cerchio in `p`, il resto lo riempie il vento, che la porta verso `via`. Lunga un metro e sessanta per `m`.
func _carpa(c: Cantiere, p: Vector3, via: Vector3, m := 1.0, quale := 0) -> void:
	var era := c.tinta
	var z := via.normalized()
	var x := (Vector3.UP if absf(z.y) < 0.95 else Vector3.BACK).cross(z).normalized()
	var y := z.cross(x)
	var scuro: Color = [Color(0.24, 0.74, 0.52), Color(1.0, 0.42, 0.18), Color(0.36, 0.44, 0.50)][quale % 3]
	var chiaro: Color = [Color(0.74, 1.0, 0.88), Color(1.0, 0.84, 0.60), Color(1.0, 1.0, 1.0)][quale % 3]
	var prof := [[0.0, 0.125, 0.15], [0.20, 0.19, 0.24], [0.48, 0.20, 0.25], [0.80, 0.155, 0.19], [1.10, 0.085, 0.115], [1.26, 0.03, 0.08]]
	var q := func(t: float, u: float, v: float) -> Vector3:
		return p + (z * t + x * u + y * v - Vector3(0, 0.16 * t * t, 0)) * m
	for j in 5:
		for k in 6:
			var a := TAU * k / 6.0
			var b := TAU * (k + 1) / 6.0
			var t0: float = prof[j][0]
			var t1: float = prof[j + 1][0]
			var f := absf(k - 2.5) / 2.5                         # 1 sul dorso, 0 sulla pancia
			c.tinta = chiaro.lerp(scuro, smoothstep(0.2, 0.7, f)) * (1.0 if (j + k) % 2 == 0 else 0.84)
			c.tinta.a = 1.0
			c.quadro(q.call(t0, sin(a) * prof[j][1], cos(a) * prof[j][2]), q.call(t0, sin(b) * prof[j][1], cos(b) * prof[j][2]), q.call(t1, sin(b) * prof[j + 1][1], cos(b) * prof[j + 1][2]), q.call(t1, sin(a) * prof[j + 1][1], cos(a) * prof[j + 1][2]), K.VELA,
					PackedVector2Array([Vector2(0.58 + t0 * 0.25, 0.30 + k * 0.03), Vector2(0.58 + t0 * 0.25, 0.33 + k * 0.03), Vector2(0.58 + t1 * 0.25, 0.33 + k * 0.03), Vector2(0.58 + t1 * 0.25, 0.30 + k * 0.03)]))
			c.appeso(0.3 * t0 * m, 0.3 * t0 * m, 0.3 * t1 * m, 0.3 * t1 * m)
	var pezza := PackedVector2Array([Vector2(0.60, 0.30), Vector2(0.68, 0.30), Vector2(0.68, 0.38), Vector2(0.60, 0.38)])
	for l: float in [-1.0, 1.0]:
		c.tinta = scuro
		var pezzi := [[q.call(1.64, 0.0, 0.32), q.call(1.22, 0.0, 0.07), q.call(1.22, 0.0, -0.07), q.call(1.44, 0.0, 0.0)], [q.call(1.44, 0.0, 0.0), q.call(1.22, 0.0, -0.07), q.call(1.60, 0.0, -0.28), q.call(1.44, 0.0, 0.0)],
				[q.call(0.90, 0.0, 0.17), q.call(0.62, 0.0, 0.42), q.call(0.30, 0.0, 0.24), q.call(0.90, 0.0, 0.17)], [q.call(0.60, l * 0.36, -0.20), q.call(0.28, l * 0.18, -0.02), q.call(0.32, l * 0.17, -0.12), q.call(0.60, l * 0.36, -0.20)]]
		for n in 4:                                              # la coda, la pinna del dorso, quella del fianco (dalle due parti)
			var d: Array = pezzi[n]
			for faccia_ in (2 if n == 3 else 1):
				if (l > 0.0) == (faccia_ == 0):
					c.quadro(d[0], d[1], d[2], d[3], K.VELA, pezza)
				else:
					c.quadro(d[0], d[3], d[2], d[1], K.VELA, pezza)
				var muove := 0.45 * m if n < 2 else 0.2 * m
				c.appeso(muove, muove, muove, muove)
		for g: Array in [[K.OSSO, 0.062, 0.0], [K.CARBONE, 0.036, 0.010]]:
			c.tinta = Color(1.0, 0.94, 0.80)
			var o: Vector3 = q.call(0.17, l * (0.180 + float(g[2])), 0.055)
			var giro := []
			for k in 6:
				var a := TAU * k / 6.0
				giro.append(o + (-z * l * sin(a) + y * cos(a)) * float(g[1]) * m)
			c.quadro(giro[0], giro[1], giro[2], giro[3], g[0])
			c.quadro(giro[3], giro[4], giro[5], giro[0], g[0])
	c.tinta = era


# ------------------------------------------------------------------ le porte
## La porta grande: l'ammiraglia, finita fra le due torri con la prua sulla strada. Le altre due sono due mezze prue che si guardano.
func _porta(c: Cantiere, l: float, quale: int) -> void:
	if quale > 0:
		_mezze_prue(c)
	else:
		_ammiraglia(c, l)


## Una porta di lato: due giunche piccole, una per torre, con la poppa sulla pietra e la prua in aria sopra chi passa. Si guardano; in mezzo, appeso alle due ruote di prua, il muso del Drago.
func _mezze_prue(c: Cantiere) -> void:
	var fermo := c._t
	c.grande = true
	for s: float in [-1.0, 1.0]:
		var v := Scafo.new()
		v.l = 7.4
		v.b = 1.62
		v.h = 2.45
		v.prua = 0.30
		v.poppa = 0.25
		v.coda = 0.80
		v.slancio = 2.2
		v.slancio_p = 0.4
		v.sella = 1.15
		v.sella_p = 0.55
		v.alza = 0.35
		v.tondo = Vector2(0.55, 1.6)
		c._t = fermo * Transform3D(Basis(Vector3.UP, -s * PI * 0.5), Vector3(s * 11.2, 4.75, 0))
		c.tinta = Color(0.90, 0.95, 0.95) if s > 0.0 else Color(1.04, 1.0, 0.94)
		_ombra_scafo(c, v)
		_pelle(c, v, 7, {"marea": 1, "passo": 1.1, "salto": 0.05, "dentro": true, "buchi": [[1.0, 3, 3, 0.30, 0.46]] if s > 0.0 else [[-1.0, 2, 3, 0.36, 0.52]]})
		c.tinta = Color.WHITE
		for lato: float in [-1.0, 1.0]:
			_cinta(c, v, 1.0, 0.0, 1.0, lato, 0.30, 0.24, K.TRAVE, 0.04, 1.2)
			_cinta(c, v, 0.62, 0.0, 0.985, lato, 0.20, 0.20, K.TRAVE, 0.09, 1.2)
			_nastro(c, v, 0.80, 0.965, 0.05, 0.985, lato, K.ONDE, 0.5, 0.06, 1.2)
			_occhio_di_prua(c, v, 0.80, 0.50, lato, 0.56)
			for k in 4:
				_ordinata(c, v, 0.10 + k * 0.165, 0.3, 1.12, lato, 0.17, -0.10, K.TRAVE, 3)
		_chiglia(c, v, 0.0, 1.0, 0.34)
		_ruota(c, v, 1.0, 0.36, K.TRAVE, 0.7)
		_paratia(c, v, 0.004, K.RITTE)
		_ponte(c, v, 0.74, 0.02, 0.90, 5)
		# dalla ruota di prua pende la lanterna
		var becco := v.punto(1.0, 1.0) + Vector3(0, 0.45, 0.30)
		c.trave(becco - Vector3(0, 0.1, 0.4), becco + Vector3(0, 0.1, 0.55), 0.10, 0.10, K.FERRO)
		_bordo(c, becco + Vector3(0, 0.06, 0.48), 0, 1.15, 1.8)
		c._t = fermo
		for z: float in [-1.0, 1.0]:
			_maglie(c, [Vector3(s * 2.55, 7.0, z * 0.12), Vector3(s * 0.92, 6.72, z * 0.12)], 0.30, 0.035)
			_maglie(c, [Vector3(s * 3.3, 5.35, z * 0.12), Vector3(s * 0.92, 5.05, z * 0.12)], 0.30, 0.035)
		c.trave(Vector3(s * 8.4, 4.60, 0), Vector3(0, 4.60, 0), 0.44, 0.38)                      # la trave che le regge, da torre a torre
		_ombra_palo(c, Vector3(s * 8.4, 4.60, 0), Vector3(0, 4.60, 0), 0.24)
		c.trave(Vector3(s * 8.1, 3.05, 0), Vector3(s * 6.7, 4.45, 0), 0.32, 0.32)
		c.trave(Vector3(s * 5.3, 4.36, 0), Vector3(s * 5.3, 4.84, 0), 0.54, 0.56, K.FERRO)
	c.scatola(Vector3(0, 5.88, 0), Vector3(2.26, 2.26, 0.36), K.BRONZO, "")
	_ombra_muri(c, 1.2, 0.22, 4.75, 7.0)
	for l: float in [0.0, PI]:
		c._t = fermo * Transform3D(Basis(Vector3.UP, l), Vector3.ZERO)
		c.quadretto(-1.02, 4.86, 1.02, 6.90, 0.20, K.DRAGO)
	c._t = fermo
	c.grande = false
	for z: float in [-2.6, 3.4]:                             # una dentro e una fuori: la nave ha due fianchi
		c.lumi.append([c._t * Vector3(0, 5.0, z), 2.8 if z < 0.0 else 3.8, 10.5 if z < 0.0 else 13.0, CHIARO_SALE])


## L'occhio dipinto sulla prua, perché la nave veda dove va: la mandorla bianca, l'iride (`vivo`: accesa), la pupilla. `alza`: da che parte la coda va in su.
func _occhio(c: Cantiere, x: float, y: float, z: float, m := 0.5, vivo := 0.0, alza := 0.0) -> void:
	var era := c.tinta
	for g: Array in [[K.CARBONE, 1.66, 0.94, 0.0, true], [K.OSSO, 1.40, 0.72, 0.018, true], [K.RAME, 0.60, 0.60, 0.034, false], [K.CARBONE, 0.34, 0.40, 0.050, false]]:
		var o := Vector3(x, y, z + float(g[3]))
		var fila := []
		for k in 13:
			var a := TAU * k / 12.0
			var su := cos(a) * absf(cos(a)) if g[4] else cos(a)
			fila.append(o + Vector3(sin(a) * float(g[1]), su * float(g[2]) + (sin(a) * alza * 0.42 if g[4] else 0.0), 0) * m)
		var uv := PackedVector2Array()
		var strato: int = g[0]
		if strato == K.RAME and vivo > 0.0:
			strato = K.ONDE
			c.tinta = Color(VERDE, vivo)
		for k in range(0, 12, 2):
			if strato == K.ONDE:
				var mezzo: Vector2 = (VETRO[3] as Rect2).get_center()
				uv = PackedVector2Array([mezzo])
				for i in 3:
					uv.append(mezzo + Vector2(sin(TAU * (k + i) / 12.0), -cos(TAU * (k + i) / 12.0)) * 0.121)
			c.quadro(o, fila[k], fila[k + 1], fila[k + 2], strato, uv)
		c.tinta = era


func _occhio_di_prua(c: Cantiere, v: Scafo, s: float, q: float, lato: float, m: float) -> void:
	var t := c._t
	var n := v.verso(s, q, lato)
	var y := (Vector3.UP - n * n.y).normalized()
	c._t = t * Transform3D(Basis(y.cross(n), y, n), v.fuori(s, q, lato, 0.09))
	_occhio(c, 0.0, 0.0, 0.0, m, 0.75, -lato)
	c._t = t


## L'ammiraglia. È salita sulle mura con l'onda e ci è rimasta, un po' coricata e col muso in giù, coi fianchi sulle due torri: la chiglia sta a quattro metri e mezzo dalla strada, la poppa non c'è più (la sua
## metà è il Castello, in fondo al paese). Dalla porta si passa sotto la pancia.
func _ammiraglia(c: Cantiere, _l: float) -> void:
	var v := Scafo.new()
	v.l = 11.2
	v.b = 8.7
	v.h = 5.9
	v.prua = 0.22
	v.slancio = 3.9
	v.sella = 0.9
	v.alza = 0.6
	v.tondo = Vector2(0.56, 1.8)
	v.aguzzo = Vector2(1.16, 1.0)
	var fermo := c._t
	c._t = fermo * Transform3D(Basis(Vector3.UP, 0.25) * Basis(Vector3.RIGHT, 0.12) * Basis(Vector3.BACK, 0.08), Vector3(-2.8, 5.65, -11.9))
	c.grande = true
	_ombra_scafo(c, v, 9, 6)
	_pelle(c, v, 14, {"marea": 2, "dentro": true, "passo": 1.1, "salto": 0.08, "rotto": Vector2(0.13, 0.0),
			"buchi": [[-1.0, 7, 9, 0.40, 0.66], [1.0, 5, 7, 0.10, 0.30], [1.0, 9, 11, 0.42, 0.56], [-1.0, 3, 4, 0.66, 0.78]]})
	for lato: float in [-1.0, 1.0]:
		for k in 8:
			_ordinata(c, v, -0.05 + k * 0.118, 0.05, 1.0, lato, 0.30, 0.26)
		_cinta(c, v, 0.60, 0.06, 0.985, lato, 0.42, 0.42, K.TRAVE, 0.14)
		_nastro(c, v, 0.79, 0.93, 0.14, 0.985, lato)
		_cinta(c, v, 0.775, 0.10, 0.985, lato, 0.20, 0.20, K.RAME, 0.13)
		_cinta(c, v, 1.0, 0.04, 1.0, lato, 0.56, 0.36, K.TRAVE, 0.06)
		_parapetto(c, v, lato)
	_chiglia(c, v, 0.0, 1.0, 0.66)
	_ruota(c, v, 1.0, 0.66, K.TRAVE, 0.4)
	_ponte(c, v, 0.80, 0.04, 0.93, 9)
	_ponte(c, v, 0.44, 0.02, 0.70, 6)
	_stiva(c, v)
	_polena_in_punta(c, v)
	# l'albero spezzato e quello che resta della vela grande
	var piede := Vector3(0.0, 4.0, 4.4)
	var cima := Vector3(-0.35, 13.5, 3.8)
	c.palo(piede, cima, 0.50, 0.34, K.TRAVE, 8)
	_ombra_palo(c, piede, cima, 0.40)
	for k in 6:
		var a := k * 1.05
		c.palo(cima + Vector3(sin(a) * 0.18, -0.15, cos(a) * 0.18), cima + Vector3(sin(a) * 0.26, 0.5 + 0.45 * ((k * 2) % 3), cos(a) * 0.26), 0.12, 0.01, K.TRAVE, 4)
	for y: float in [7.4, 9.6, 12.0]:
		c.prisma(piede.lerp(cima, (y - 4.0) / 9.5), 0.52, 0.50, -0.16, 0.16, K.FERRO, 8, 1.0)
	_vela(c, [Vector3(-6.9, 13.5, 5.0), Vector3(2.2, 11.8, 4.1), Vector3(2.7, 7.4, 4.7), Vector3(-7.9, 6.9, 5.6)], 6, 1.0,
			{1: [1, 1, 1, 0.8, 0.35, 0.2, 0.6, 1, 1], 2: [1, 1, 1, 1, 0.6, 0.3, 0.4, 1, 1], 3: [0.3, 0.6, 1, 1, 1, 1, 0.5, 0.2, 0.4], 4: [0.0, 0.25, 0.7, 1, 1, 0.9, 0.3, 0.0, 0.2], 5: [0.0, 0.0, 0.35, 0.8, 0.6, 0.25, 0.1, 0.0, 0.0]})
	for lato: float in [-1.0, 1.0]:
		_sartie(c, cima - Vector3(0, 0.7, 0), v.punto(0.08, 1.0, lato), v.punto(0.32, 1.0, lato), 4, 0.05, 9)
	c.palo(cima - Vector3(0, 0.5, 0), v.punto(1.0, 1.0) + Vector3(0, 0.2, 0.2), 0.05, 0.07, K.CORDA, 5)
	# le lanterne lungo l'orlo: di notte disegnano la nave
	for lato: float in [-1.0, 1.0]:
		for k in 4:
			var p := v.fuori(0.22 + k * 0.205, 0.985, lato, 0.66)
			c.trave(v.punto(0.22 + k * 0.205, 1.0, lato), p + Vector3(0, 0.12, 0), 0.08, 0.08, K.FERRO)
			_bordo(c, p + Vector3(0, 0.12, 0), 0 if (k + int(lato > 0.0)) % 3 != 1 else 1, 0.95)
	c.lumi.append([c._t * Vector3(-2.4, 8.4, 9.0), 3.4, 14.0, CHIARO_SALE])                     # in coperta: di notte tiene accesa la vela
	var cubia := [v.fuori(0.86, 0.66, -1.0, 0.1), v.fuori(0.86, 0.66, 1.0, 0.1)]
	var nave := fermo.affine_inverse() * c._t
	c._t = fermo
	c.grande = false
	for lato: float in [-1.0, 1.0]:
		# le catene dell'ancora, che adesso tengono la nave alle torri; i puntelli dalle torri alla pancia
		var fila := []
		for k in 7:
			var u := k / 6.0
			fila.append((nave * (cubia[0 if lato < 0.0 else 1] as Vector3)).lerp(Vector3(lato * 8.6, 5.0, 0.95), u) - Vector3(0, 3.2 * u * (1.0 - u), 0))
		_maglie(c, fila, 0.62, 0.085)
		for k in 3:
			c.trave(Vector3(lato * 7.9, 4.9 + 0.5 * (k % 2), -2.7 + k * 1.25), nave * v.fuori(0.50 + k * 0.13, 0.46, lato, 0.0), 0.5, 0.5)


## Quello che è rimasto sotto coperta, dalla parte dov'è rotta: si vede da chi sta in strada e guarda la porta.
func _stiva(c: Cantiere, v: Scafo) -> void:
	var y := v.punto(0.2, 0.44).y
	c.botte(Vector3(-3.4, y, 2.0), 0.52, 1.25)
	c.botte(Vector3(-2.2, y, 1.5), 0.48, 1.2)
	c.botte(Vector3(-2.9, y + 0.5, 3.4), 0.50, 1.3, true, 0.4)
	c.cassa(Vector3(2.8, y, 1.7), Vector3(1.3, 0.95, 1.0), 0.25)
	c.cassa(Vector3(2.9, y + 0.95, 1.8), Vector3(0.9, 0.7, 0.8), -0.3)
	_bordo(c, Vector3(0.6, v.punto(0.12, 0.80).y - 0.4, 1.5), 1, 1.25)
	for lato: float in [-1.0, 1.0]:
		c.trave(Vector3(lato * 1.5, y, 2.6), Vector3(lato * 1.5, v.punto(0.12, 0.80).y, 2.6), 0.26, 0.26)
	# la scala che non arriva più a niente
	for lato: float in [-0.35, 0.35]:
		c.trave(Vector3(-0.9 + lato, y, 0.6), Vector3(-0.9 + lato, v.punto(0.12, 0.80).y + 0.3, 1.5), 0.09, 0.12)
	for k in 7:
		var p := Vector3(-0.9, y, 0.6).lerp(Vector3(-0.9, v.punto(0.12, 0.80).y + 0.3, 1.5), (k + 0.6) / 7.6)
		c.trave(p - Vector3(0.4, 0, 0), p + Vector3(0.4, 0, 0), 0.07, 0.07)


## Il parapetto sopra l'orlo: i candelieri e il corrimano, dove non li ha portati via il mare.
func _parapetto(c: Cantiere, v: Scafo, lato: float) -> void:
	var prima := Vector3.ZERO
	for k in 13:
		var s := 0.10 + k * 0.072
		var manca := (k * 7 + int(lato > 0.0) * 3) % 11 == 4
		if manca:
			prima = Vector3.ZERO
			continue
		var p := v.punto(s, 1.0, lato)
		var su := p + Vector3(lato * 0.06, 0.92, 0.0)
		c.trave(p, su + Vector3(0, 0.12, 0), 0.16, 0.16)
		if prima != Vector3.ZERO:
			_listello(c, prima, su, 0.16, 0.14)
			_listello(c, prima - Vector3(0, 0.44, 0), su - Vector3(0, 0.44, 0), 0.09, 0.09)
		prima = su


## Un ponte di tavole dentro lo scafo, a una certa altezza `q`; sotto si vedono i bagli.
func _ponte(c: Cantiere, v: Scafo, q: float, s0: float, s1: float, n: int) -> void:
	for k in n:
		var a := lerpf(s0, s1, float(k) / n)
		var b := lerpf(s0, s1, float(k + 1) / n)
		var p := [v.fuori(a, q, -1.0, -0.12), v.fuori(a, q, 1.0, -0.12), v.fuori(b, q, 1.0, -0.12), v.fuori(b, q, -1.0, -0.12)]
		c.quadro(p[0], p[1], p[2], p[3], K.PONTILE)
		c.quadro(p[1] - Vector3(0, 0.1, 0), p[0] - Vector3(0, 0.1, 0), p[3] - Vector3(0, 0.1, 0), p[2] - Vector3(0, 0.1, 0), K.ASSI)
		c.ombra(0.5, 0.5, 0.5, 0.5)
		_listello(c, p[0] - Vector3(0, 0.24, 0), p[1] - Vector3(0, 0.24, 0), 0.24, 0.28, Vector3.DOWN)


## Il drago di prua: il collo a scaglie che esce dalla ruota, la testa di rame scolpita, la lanterna fra i denti.
func _polena_in_punta(c: Cantiere, v: Scafo) -> void:
	var m := 1.34
	var t := v.punto(1.0, 1.0)
	var testa := Transform3D(Basis(Vector3.UP, -0.25) * Basis(Vector3.RIGHT, 0.56), t + Vector3(-0.25, -1.70, 2.78))
	var nuca := testa * (Vector3(0, -0.30, -0.80) * m)
	c.curva([v.punto(1.0, 0.18), v.punto(1.0, 0.52) + Vector3(0, 0, 0.20), t + Vector3(-0.05, -0.75, 0.70), nuca], [0.46, 0.84, 0.98, 0.86], K.SCAGLIE, 10, 4)
	# il piede della ruota di prua è calzato di rame e finisce a punta: ci passano sotto tutti, e una trave mozza si vedeva
	var piede := v.punto(1.0, 0.0) + Vector3(0, -0.44, 0.06)
	var collo := v.punto(1.0, 0.18) + Vector3(0, 0, 0.10)
	var su := (collo - piede).normalized()
	c.palo(piede, collo, 0.58, 0.55, K.RAME, 8)
	c.palo(piede + Vector3(0, -0.24, 0.16), piede, 0.10, 0.58, K.RAME, 8)
	c.palo(collo - su * 0.08, collo + su * 0.10, 0.63, 0.63, K.FERRO, 8)
	_sagoma._t = c._t * testa * Transform3D(Basis.from_scale(Vector3.ONE * m), Vector3.ZERO)
	_sagoma.scatola(Vector3(0, 0.25, 0.70), Vector3(0.90, 0.60, 3.20), 0, "")
	_sagoma.scatola(Vector3(0, -0.95, 1.10), Vector3(0.70, 0.30, 1.30), 0, "")
	_sagoma.scatola(Vector3(0, 0.30, -0.80), Vector3(2.30, 1.90, 0.60), 0, "")
	for lato: float in [-1.0, 1.0]:
		_sagoma.quadro(Vector3(lato * 0.40, 0.70, -0.05), Vector3(lato * 0.60, 0.70, -0.05), Vector3(lato * 1.24, 2.20, -0.72), Vector3(lato * 1.10, 2.20, -0.72), 0)
	_sagoma._t = c._t
	_sagoma.scatola((v.punto(1.0, 0.75) + nuca) * 0.5, Vector3(1.1, 2.2, 2.0), 0, "")
	if _polena.is_empty():
		return
	var fermo := c._t
	var era := c.tinta
	c._t = fermo * testa * Transform3D(Basis.from_scale(Vector3.ONE * m), Vector3.ZERO)
	c.scolpito(_polena.avorio, Transform3D.IDENTITY, K.OSSO, 4.0, 0.50)
	c.scolpito(_polena.criniera, Transform3D.IDENTITY, K.BRONZO, 4.0, 0.25)
	c.tinta = PATINA
	c.scolpito(_polena.testa, Transform3D.IDENTITY, K.OSSO, 4.0, 0.12)
	c.tinta = Color(0.46, 0.90, 1.0)
	for lato: float in [-1.0, 1.0]:
		c.curva([Vector3(lato * 0.40, 0.20, 2.48), Vector3(lato * 0.80, 0.16, 2.60), Vector3(lato * 1.18, -0.16, 2.36), Vector3(lato * 1.26, -0.70, 2.20), Vector3(lato * 1.04, -1.10, 2.30), Vector3(lato * 0.98, -1.48, 2.46)],
				[0.066, 0.062, 0.054, 0.044, 0.032, 0.006], K.OSSO, 6, 4)
	c.tinta = era
	for lato: float in [-1.0, 1.0]:
		_biglia(c, Vector3(lato * 0.50, 0.53, 0.98), 0.18, 0, 2.2)
	_bordo(c, Vector3(0, 0.02, 1.80), 0, 1.12, 2.0)
	c.lumi.append([c._t * Vector3(0, -0.6, 3.2), 4.4, 16.0, Color(0.42, 1.0, 0.70)])
	c._t = fermo


# ------------------------------------------------------------------ mura e torri
## Il fregio d'onde attorno a un pezzo quadrato, alto da `y0` a `y1`.
func _fregio(c: Cantiere, w: float, d: float, y0: float, y1: float) -> void:
	var t := c._t
	var u := 0.5 / (y1 - y0)
	for k in 4:
		c._t = t * Transform3D(Basis(Vector3.UP, k * PI * 0.5), Vector3.ZERO)
		var l := w if k % 2 == 0 else d
		var z := d if k % 2 == 0 else w
		c.quadro(Vector3(-l, y1, z), Vector3(l, y1, z), Vector3(l, y0, z), Vector3(-l, y0, z), K.ONDE, PackedVector2Array([Vector2(-l * u, 0), Vector2(l * u, 0), Vector2(l * u, 0.5), Vector2(-l * u, 0.5)]))
	c._t = t


## Una torre è un albero maestro piantato nella pietra, con la coffa coperta di rame. Le due della porta grande portano la nave, e la pietra sale di più; quelle delle porte di lato portano una giunca a testa.
func _torre(c: Cantiere, _alta: float, quale: int) -> void:
	var tipo := 0 if quale < 2 else (1 if quale < 6 else 2)
	var y: float = [7.5, 4.35, 5.5][tipo]
	var su: float = [10.3, 9.7, 9.0][tipo]
	_sagoma._t = c._t
	_sagoma.scatola(Vector3(0, y * 0.5, 0), Vector3(3.35, y, 3.35), 0)
	_sagoma.scatola(Vector3(0, y + 0.08, 0), Vector3(3.85, 0.22, 3.85), 0, "")
	var da := c._v.size()
	_scarpa(c, 2.02, 2.02, 0.0, 1.5, 0.24, 2)
	_scarpa(c, 1.80, 1.80, 1.5, y - 0.9, 0.22, 2)
	_bagna(c, da, 1.9)
	c.scatola(Vector3(0, y - 0.45, 0), Vector3(3.5, 0.95, 3.5), K.PIETRA, "")
	_fregio(c, 1.79, 1.79, y - 0.86, y - 0.10)
	c.scatola(Vector3(0, y + 0.10, 0), Vector3(4.1, 0.36, 4.1), K.PIETRA, "")
	# l'albero, la coffa, il cappello
	var lato := (1.0 if quale % 2 == 0 else -1.0) if quale < 6 else 0.0
	var o := Vector3(-lato * 0.75, 0, -0.55 if tipo == 0 else 0.0)
	c.palo(o + Vector3(0, y, 0), o + Vector3(0, su + 4.6, 0), 0.34, 0.20, K.TRAVE, 8)
	c.prisma(o, 0.62, 0.42, y + 0.25, y + 0.75, K.TRAVE, 8, 1.0)
	_coffa(c, o + Vector3(0, su, 0))
	_sagoma.prisma(o, 0.26, 0.20, y, su, 0, 4)
	_sagoma.prisma(o + Vector3(0, su, 0), 0.60, 1.12, -0.45, 0.92, 0, 6, 0.0, 0)
	_sagoma.prisma(o + Vector3(0, su, 0), 1.50, 0.10, 2.10, 3.80, 0, 6, 0.0, -1, true)
	for k in 4:
		var a := PI * 0.25 + k * PI * 0.5
		c.palo(o + Vector3(sin(a) * 1.0, su, cos(a) * 1.0), Vector3(sin(a) * 2.35, y + 0.26, cos(a) * 2.35), 0.045, 0.05, K.CORDA, 5)
	if tipo == 1:                                            # la vela della giunca, ammainata sul pennone
		_raccolta(c, o + Vector3(-lato * 1.6, su - 1.95, 0.42), o + Vector3(lato * 3.6, su - 1.55, 0.42), 4, 0.26)
		c.prisma(o + Vector3(0, su - 1.80, 0.12), 0.34, 0.34, -0.16, 0.16, K.CORDA, 8, 1.0, K.CORDA, true)
	if tipo != 0:
		return
	# la porta grande: lo stendardo su chi arriva, i travi che fanno da parabordo, gli anelli d'ormeggio, la lanterna sul passaggio
	c.stendardo(0.0, 6.35, 1.75, 3.7, 2.10, 0 if lato > 0.0 else 1)
	for x: float in [-1.05, 1.05]:
		c.trave(Vector3(x, 6.38, 1.7), Vector3(x, 6.38, 2.20), 0.10, 0.10, K.FERRO)
	for z: float in [-0.95, 0.95]:
		c.trave(Vector3(lato * 1.95, 2.6, z), Vector3(lato * 1.90, 6.5, z), 0.34, 0.34)
		for y1: float in [3.2, 5.9]:
			c.trave(Vector3(lato * 1.75, y1, z), Vector3(lato * 2.14, y1, z), 0.42, 0.14, K.FERRO)
	c.trave(Vector3(lato * 1.75, 5.35, 0), Vector3(lato * 2.72, 5.35, 0), 0.10, 0.12, K.FERRO)
	c.trave(Vector3(lato * 1.80, 4.75, 0), Vector3(lato * 2.45, 5.32, 0), 0.07, 0.07, K.FERRO)
	_bordo(c, Vector3(lato * 2.58, 5.30, 0), 0, 1.35, 1.8)
	c.lumi.append([c._t * Vector3(lato * 3.3, 4.2, 0.6), 2.6, 9.5, CHIARO_SALE])


## Una vela ammainata: il telo arrotolato sul pennone, che fa la pancia fra una legatura e l'altra.
func _raccolta(c: Cantiere, a: Vector3, b: Vector3, nodi: int, r := 0.26) -> void:
	c.palo(a - (b - a) * 0.04 + Vector3(0, r * 0.7, 0), b + (b - a) * 0.04 + Vector3(0, r * 0.7, 0), r * 0.42, r * 0.36, K.TRAVE, 6)
	_ombra_palo(c, a, b, r)
	var via := (b - a).normalized()
	for k in nodi:
		var p := a.lerp(b, float(k) / nodi)
		var q := a.lerp(b, float(k + 1) / nodi)
		var m := p.lerp(q, 0.5) - Vector3(0, r * (0.55 + 0.35 * ((k * 2) % 3)), 0)
		c.palo(p, m, r * 0.62, r * (1.08 + 0.12 * (k % 2)), K.VELA, 7)
		c.palo(m, q, r * (1.08 + 0.12 * (k % 2)), r * 0.62, K.VELA, 7)
		if k > 0:
			c.palo(p - via * 0.07, p + via * 0.07, r * 0.80, r * 0.80, K.CORDA, 7)


## La coffa: il cesto di tavole attorno all'albero, il tetto a cono di scaglie di rame, la lanterna.
func _coffa(c: Cantiere, o: Vector3) -> void:
	c.prisma(o, 0.55, 1.12, -0.55, 0.0, K.TRAVE, 10, 2.0, -1, true)
	c.prisma(o, 1.12, 1.30, 0.0, 0.95, K.RITTE, 10, 2.0, K.ASSI)
	c.prisma(o, 1.38, 1.38, 0.88, 1.02, K.RAME, 10, 2.0, K.RAME, true)
	for k in 5:
		var a := TAU * (k + 0.5) / 5.0
		c.trave(o + Vector3(sin(a) * 1.18, 0.95, cos(a) * 1.18), o + Vector3(sin(a) * 1.18, 2.15, cos(a) * 1.18), 0.11, 0.11)
	c.prisma(o, 1.62, 0.85, 2.05, 2.75, K.SCAGLIE, 10, 2.0, -1, true)
	c.prisma(o, 0.85, 0.16, 2.75, 3.75, K.SCAGLIE, 10, 1.0)
	c.prisma(o, 1.70, 1.62, 1.96, 2.08, K.RAME, 10, 2.0, -1, true)
	c.prisma(o, 0.16, 0.03, 3.70, 4.70, K.BRONZO, 6, 1.0)
	_bordo(c, o + Vector3(0.0, 2.02, 0.62), 0, 1.05, 1.9)
	_bordo(c, o + Vector3(0.0, 2.02, -0.62), 0, 1.05, 1.9)


## Le navi delle mura: da che tratto a che tratto va ognuna. I confini cadono quasi tutti dentro una torre.
const NAVI := [[0, 3], [4, 7], [8, 13], [14, 19], [20, 25], [26, 31], [32, 37], [38, 43], [44, 47], [48, 51]]


## Le mura sono le navi più grosse, messe in fila e murate nella pietra fino alla pancia: l'orlo che sale a prua e a poppa, le costole che spuntano come denti dove il ponte non c'è più, in mezzo il cammino di
## guardia. Ognuna ha qualcosa di suo: il rame sotto, i remi ritirati a metà, una rete, un occhio che guarda ancora la strada.
func _tratto(c: Cantiere, l: float, quale: int) -> void:
	var nave := 0
	for k in NAVI.size():
		if quale >= int(NAVI[k][0]) and quale <= int(NAVI[k][1]):
			nave = k
	var da := int(NAVI[nave][0])
	var quanti := int(NAVI[nave][1]) - da + 1
	var x0 := -1.65 if quale in [14, 26, 38] else -l            # la bocca delle porte: il muro finisce dentro la torre
	var x1 := 1.65 if quale in [13, 25, 37] else l
	var orlo := func(x: float) -> float:
		var u := ((quale - da) + clampf(x / l, -1.0, 1.0) * 0.5 + 0.5) / quanti * 2.0 - 1.0
		return 4.05 + 0.22 * (nave % 3) + 1.15 * pow(absf(u), 2.6)
	var t := c._t
	_sagoma._t = t
	for i in 2:
		var xa := lerpf(x0, x1, i * 0.5)
		var xb := lerpf(x0, x1, (i + 1) * 0.5)
		var ya: float = orlo.call(xa) - 0.25
		var yb: float = orlo.call(xb) - 0.25
		_sagoma.quadro(Vector3(xa, ya, 0.72), Vector3(xb, yb, 0.72), Vector3(xb, 0, 0.72), Vector3(xa, 0, 0.72), 0)
		_sagoma.quadro(Vector3(xa, ya, -0.72), Vector3(xb, yb, -0.72), Vector3(xb, yb, 0.72), Vector3(xa, ya, 0.72), 0)
		_sagoma.quadro(Vector3(xb, yb, -0.72), Vector3(xa, ya, -0.72), Vector3(xa, 0, -0.72), Vector3(xb, 0, -0.72), 0)
	var legno: Color = [Color(1, 1, 1), Color(0.76, 0.80, 0.82), Color(1.10, 1.02, 0.92), Color(0.86, 0.96, 0.90)][nave % 4]
	for lato in 2:
		var s := 1.0 if lato == 0 else -1.0                    # 0 fuori, 1 dentro
		c._t = t * Transform3D(Basis(Vector3.UP, PI * lato), Vector3.ZERO)
		var a := x0 if lato == 0 else -x1
		var b := x1 if lato == 0 else -x0
		var passo := 1.0121 if lato == 0 else -0.9531             # quanta texture c'è da un tratto all'altro, fuori e dentro il giro: così il disegno continua
		var ga := quale * passo + a * 0.25
		var gb := ga + (b - a) * 0.25
		var bagnato := c._v.size()
		c.quadro(Vector3(a, 0.85, 1.20), Vector3(b, 0.85, 1.20), Vector3(b, 0.0, 1.31), Vector3(a, 0.0, 1.31), K.SECCO, PackedVector2Array([Vector2(ga, 0.6375), Vector2(gb, 0.6375), Vector2(gb, 0.85), Vector2(ga, 0.85)]))
		c.ombra(1.0, 1.0, 0.66, 0.66)
		c.quadro(Vector3(a, 1.72, 1.10), Vector3(b, 1.72, 1.10), Vector3(b, 0.85, 1.20), Vector3(a, 0.85, 1.20), K.SECCO, PackedVector2Array([Vector2(ga, 0.42), Vector2(gb, 0.42), Vector2(gb, 0.6375), Vector2(ga, 0.6375)]))
		_bagna(c, bagnato, 1.7)
		c.quadro(Vector3(a, 1.80, 0.70), Vector3(b, 1.80, 0.70), Vector3(b, 1.72, 1.10), Vector3(a, 1.72, 1.10), K.PIETRA)
		c.ombra(0.45, 0.45, 1.0, 1.0)
		c.grande = true                                      # da qui in su: chi cammina sotto le mura ha la visuale al di là, sopra il cammino di guardia
		var filo := [Vector2(1.55, 0.80), Vector2(2.35, 1.10), Vector2(3.15, 1.15)]
		var righe := [0.995, 0.80, 0.60, 0.115]
		for i in 2:
			var xa := lerpf(a, b, i * 0.5)
			var xb := lerpf(a, b, (i + 1) * 0.5)
			var ya: float = orlo.call(xa * s)
			var yb: float = orlo.call(xb * s)
			var ua := quale * passo + xa * 0.25 + nave * 0.37
			var ub := ua + (xb - xa) * 0.25
			for j in 3:
				var p := Vector3(xa, ya, 0.92) if j == 2 else Vector3(xa, filo[j + 1].x, filo[j + 1].y)
				var q := Vector3(xb, yb, 0.92) if j == 2 else Vector3(xb, filo[j + 1].x, filo[j + 1].y)
				var rame := j == 0 and nave % 3 == 1
				c.tinta = legno if not rame else Color.WHITE
				c.quadro(p, q, Vector3(xb, filo[j].x, filo[j].y), Vector3(xa, filo[j].x, filo[j].y), K.RAME if rame else K.FASCIAME,
						PackedVector2Array([Vector2(ua, righe[j + 1]), Vector2(ub, righe[j + 1]), Vector2(ub, righe[j]), Vector2(ua, righe[j])]))
				if j == 0:
					c.ombra(1.0, 1.0, 0.75 if rame else 0.55, 0.75 if rame else 0.55)
				elif j == 2:                                  # sotto la cinta dell'orlo c'è sempre un po' di buio
					c.ombra(0.74, 0.74, 1.0, 1.0)
			c.tinta = legno
			_listello(c, Vector3(xa, ya, 0.94), Vector3(xb, yb, 0.94) + Vector3((xb - xa) * 0.02, 0, 0), 0.34, 0.24)
			_listello(c, Vector3(xa, filo[1].x, filo[1].y + 0.05), Vector3(xb, filo[1].x, filo[1].y + 0.05), 0.20, 0.22, Vector3.BACK)
			c.tinta = Color.WHITE
			if nave % 3 == 0:                                # la fascia dipinta, dov'è rimasta
				c.quadro(Vector3(xa, ya - 0.14, 0.965), Vector3(xb, yb - 0.14, 0.965), Vector3(xb, yb - 0.66, 1.065), Vector3(xa, ya - 0.66, 1.065), K.ONDE, PackedVector2Array([Vector2(ua, 0.0), Vector2(ub, 0.0), Vector2(ub, 0.5), Vector2(ua, 0.5)]))
			if lato == 0:                                    # il cammino di guardia, che si vede da sopra
				c.quadro(Vector3(xa, ya - 0.14, -0.9), Vector3(xb, yb - 0.14, -0.9), Vector3(xb, yb - 0.14, 0.9), Vector3(xa, ya - 0.14, 0.9), K.PONTILE)
		# le costole: seguono la pancia e passano l'orlo
		c.tinta = legno
		for k in 4:
			var x := lerpf(a, b, (k + 0.5) / 4.0) + c.caso.randf_range(-0.06, 0.06)
			var y: float = orlo.call(x * s)
			var sopra := c.caso.randf_range(0.30, 0.75) if c.caso.randf() > 0.16 else c.caso.randf_range(1.1, 1.7)
			_listello(c, Vector3(x, 1.72, 0.94), Vector3(x, 2.45, 1.20), 0.20, 0.20, Vector3.BACK)
			_listello(c, Vector3(x, 2.40, 1.20), Vector3(x, 3.20, 1.24), 0.20, 0.20, Vector3.BACK)
			c.trave(Vector3(x, 3.15, 1.24), Vector3(x, y + sopra, 1.00 - sopra * 0.10), 0.20, 0.20)
			_sagoma._t = c._t
			_sagoma.quadro(Vector3(x - 0.09, y + sopra - 0.05, 0.95), Vector3(x + 0.09, y + sopra - 0.05, 0.95), Vector3(x + 0.09, y - 0.3, 0.95), Vector3(x - 0.09, y - 0.3, 0.95), 0)
		c.tinta = Color.WHITE
		_di_bordo(c, l, (quale * 5 + nave * 2 + lato * 4) % 9, orlo.call(0.0), lato == 0)
		c.grande = false
	c._t = t
	if quale in [4, 8, 44, 48]:                              # dove una nave finisce contro l'altra, senza una torre a nasconderlo: la ruota di prua
		var y: float = orlo.call(-l)
		c.trave(Vector3(-l, 1.2, 0), Vector3(-l - 0.05, y + 1.5, 0), 0.52, 2.5)
		c.trave(Vector3(-l - 0.05, y + 1.4, 0.0), Vector3(-l - 0.05, y + 1.62, 0.0), 0.62, 2.62, K.RAME)
		for z: float in [-1.0, 1.0]:
			c.trave(Vector3(-l - 0.05, y + 0.95, z * 1.1), Vector3(-l - 0.05, y + 0.95, z * 1.9), 0.09, 0.09, K.FERRO)
			_bordo(c, Vector3(-l - 0.05, y + 0.92, z * 1.78), 0, 1.0, 1.7)
	if quale % 3 == 1 and not quale in [13, 25, 37]:          # fuori, i pali d'ormeggio: qualcuno ha ancora la cima
		var via := 0.18 * sin(quale * 1.9)
		c.palo(Vector3(0, -0.2, 1.72), Vector3(via, 2.9 + 0.4 * (quale % 2), 1.86), 0.17, 0.14, K.TRAVE, 7)
		c.prisma(Vector3(via * 0.7, 0, 1.82), 0.19, 0.19, 2.05, 2.40, K.CORDA, 7, 1.0, K.CORDA, true)
		_cima(c, Vector3(via * 0.7, 2.3, 1.82), Vector3(1.3, orlo.call(1.3) - 0.1, 1.05), 0.22, 0.045, 4)


## Quello che una fiancata ha ancora addosso, tratto per tratto.
func _di_bordo(c: Cantiere, l: float, che: int, y: float, fuori: bool) -> void:
	match che:
		0:
			_rete(c, Vector3(-l * 0.72, y + 0.06, 1.14), Vector3(l * 0.60, y + 0.02, 1.14), 1.9, 0.22, Vector3(0, 0, 0.24), 4, 0.15)
		1:
			for x: float in [-0.52, 0.52]:
				_oblo(c, x, 2.80, 0.32, 1.13, 2, 1.0 if not fuori else 0.35)
		2:
			c.stendardo(0.0, y - 0.18, 1.15, 2.1, 1.32, 0 if fuori else 1)
		3, 7:                                                # i portelli dei remi, sopra la testa di chi passa
			for k in 2:
				var x := -0.52 + k * 1.03
				c.quadretto(x - 0.24, 2.66, x + 0.24, 3.08, 1.165, K.CARBONE)
				c.trave(Vector3(x - 0.30, 3.14, 1.20), Vector3(x + 0.30, 3.14, 1.20), 0.12, 0.10)
				c.trave(Vector3(x - 0.30, 2.62, 1.20), Vector3(x + 0.30, 2.62, 1.20), 0.12, 0.08)
				if (k + che) % 3 != 1:
					_remo(c, Vector3(x, 2.80, 0.9), Vector3(x + 0.25, 3.35 + 0.2 * k, 3.05))
		4:
			c.quadro(Vector3(-0.72, 3.22, 1.185), Vector3(0.60, 3.10, 1.185), Vector3(0.66, 2.36, 1.165), Vector3(-0.66, 2.42, 1.165), K.RAME)
		5:                                                   # le cime, a matassa sui loro chiodi
			for x: float in [-0.52, 0.52]:
				_matassa(c, Vector3(x, 3.10, 1.30), 0.40)
		6:
			_occhio(c, 0.0, 3.05, 1.21, 0.60, 0.0, 1.0)
		_:
			if not fuori:
				c.trave(Vector3(0, y + 0.18, 0.9), Vector3(0, y + 0.18, 1.85), 0.09, 0.10, K.FERRO)
				_bordo(c, Vector3(0, y + 0.14, 1.74), 0, 1.05, 1.7)


# ------------------------------------------------------------------ il mercato
## Fra la nave e la piazza, il mercato: quattro coppie d'alberi maestri coi pennoni di traverso sulla strada, le vele tirate a tenda sopra i banchi, le lanterne in fila sulle drizze e i pesci di carta di chi
## aspetta qualcuno.
func _mercato(c: Cantiere) -> void:
	c.grande = true
	var dove := [27.2, 22.6, 18.0, 13.4]
	var croci := [9.4, 8.7, 9.2, 8.8]
	var cime := {}
	for k in 4:
		var z: float = dove[k]
		var y: float = croci[k]
		for s: float in [-1.0, 1.0]:
			var piede := Vector3(s * 10.9, 0, z)
			var cima := Vector3(s * (10.45 + 0.4 * ((k + int(s > 0.0)) % 2)), 11.4 + 0.7 * ((k * 2 + int(s > 0.0)) % 3), z + 0.18 * s)
			cime[Vector2i(k, int(s))] = cima
			c.palo(piede, cima, 0.27, 0.15, K.TRAVE, 8)
			_ombra_palo(c, piede, cima, 0.20)
			c.prisma(piede, 0.31, 0.30, 0.0, 0.40, K.RAME, 8, 1.0)
			c.prisma(piede.lerp(cima, 0.12), 0.29, 0.29, -0.28, 0.28, K.CORDA, 8, 1.0, K.CORDA, true)
			c.prisma(piede.lerp(cima, y / cima.y), 0.30, 0.30, -0.24, 0.30, K.CORDA, 8, 1.0, K.CORDA, true)
			_sartie(c, piede.lerp(cima, 0.93), piede + Vector3(s * 0.55, 0, -0.30), piede + Vector3(s * 0.55, 0, 0.30), 2, 0.035, 13)
			_pennello(c, cima, 2.6 - 0.3 * (k % 2), 0 if (k + int(s > 0.0)) % 2 == 0 else 1)
		var mezzo := Vector3(0, y + 0.22 * (1 - k % 2), z + 0.24)
		c.palo(mezzo, Vector3(-11.6, y, z + 0.24), 0.19, 0.10, K.TRAVE, 7)
		c.palo(mezzo, Vector3(11.6, y, z + 0.24), 0.19, 0.10, K.TRAVE, 7)
		_ombra_palo(c, Vector3(-11.6, y, z + 0.24), Vector3(11.6, y, z + 0.24), 0.14)
	# le vele sui pennoni: una a brandelli, le altre ammainate
	_vela(c, [Vector3(-5.4, 9.35, 27.5), Vector3(3.4, 9.5, 27.5), Vector3(3.2, 6.9, 27.6), Vector3(-5.6, 6.6, 27.7)], 3, 0.55, {1: [1, 1, 0.7, 0.3, 0.6, 1, 1, 1, 0.8], 2: [0.5, 0.2, 0.0, 0.0, 0.0, 0.5, 0.9, 0.6, 0.2]})
	_raccolta(c, Vector3(-8.6, 8.35, 22.9), Vector3(-0.7, 8.40, 22.9), 5, 0.30)
	_raccolta(c, Vector3(-9.0, 8.85, 18.3), Vector3(-1.2, 8.95, 18.3), 5, 0.28)
	_vela(c, [Vector3(1.0, 9.1, 18.3), Vector3(8.2, 9.0, 18.3), Vector3(8.5, 6.6, 18.5), Vector3(0.9, 6.9, 18.4)], 3, 0.5, {1: [1, 1, 1, 0.8, 0.4, 0.7, 1, 1, 1], 2: [0.8, 0.9, 0.4, 0.0, 0.0, 0.2, 0.7, 1, 0.6]})
	_raccolta(c, Vector3(0.8, 8.45, 13.7), Vector3(8.6, 8.45, 13.7), 5, 0.30)
	# e le reti messe ad asciugare, coi galleggianti di vetro: l'orlo resta sopra i sei metri
	_rete(c, Vector3(0.7, 8.62, 22.95), Vector3(8.9, 8.42, 22.95), 1.95, 0.24, Vector3(0, 0, -0.35), 6)
	_rete(c, Vector3(-8.8, 8.50, 13.75), Vector3(-0.5, 8.72, 13.75), 2.05, 0.22, Vector3(0, 0, -0.35), 6)
	_rete(c, Vector3(10.6, 8.55, 17.9), Vector3(10.6, 8.30, 13.5), 1.45, 0.25, Vector3(-0.30, 0, 0), 3)
	# le tende sopra i banchi
	for k in 3:
		for s: float in [-1.0, 1.0]:
			var a := Vector3(s * 10.55, 6.35, dove[k])
			var b := Vector3(s * 10.55, 6.35, dove[k + 1])
			var ga := Vector3(s * 6.1, 5.05 + 0.25 * (k % 2), dove[k] - 0.35)
			var gb := Vector3(s * 6.1, 5.30 - 0.25 * (k % 2), dove[k + 1] + 0.35)
			var cuoio := (k + int(s > 0.0)) % 2 == 0
			c.tinta = Color(1.0, 0.64, 0.42) if cuoio else Color.WHITE
			var rotta := {2: [1, 1, 0.8, 1, 1, 1, 0.55, 0.8, 1]} if not cuoio else {1: [1, 1, 1, 0.5, 0.6, 1, 1, 1, 1], 2: [1, 1, 0.6, 0.0, 0.0, 0.7, 1, 1, 1]}
			_vela(c, [b, a, ga, gb] if s > 0.0 else [a, b, gb, ga], 3, -0.40, rotta, 8, 0.055)
			c.tinta = Color.WHITE
			c.palo(ga, Vector3(ga.x, croci[k], dove[k] + 0.2), 0.03, 0.03, K.CORDA, 4)
			c.palo(gb, Vector3(gb.x, croci[k + 1], dove[k + 1] + 0.2), 0.03, 0.03, K.CORDA, 4)
	c.grande = false
	# le lanterne, su due file; gli stragli da un albero all'altro; i pesci di carta in mezzo alla strada
	for k in 3:
		var z0: float = dove[k] + 0.2
		var z1: float = dove[k + 1] + 0.2
		for s: float in [-1.0, 1.0]:
			var fila := _cima(c, Vector3(s * 4.7, float(croci[k]) - 0.1, z0), Vector3(s * 4.7, float(croci[k + 1]) - 0.1, z1), 0.65, 0.035, 6)
			for j: int in [1, 3, 5]:
				var p: Vector3 = fila[j]
				var giu := 0.45 + 0.40 * ((j + k + int(s > 0.0)) % 3)
				c.palo(p, p - Vector3(0, giu, 0), 0.016, 0.016, K.CORDA, 4)
				_bordo(c, p - Vector3(0, giu, 0), 0 if (j + k) % 3 else 1, 1.15, 1.7)
			c.palo(cime[Vector2i(k, int(s))] - Vector3(0, 0.6, 0), cime[Vector2i(k + 1, int(s))] - Vector3(0, 0.6, 0), 0.04, 0.04, K.CORDA, 5)
		var m := (z0 + z1) * 0.5
		var fila := _cima(c, Vector3(-4.7, float(croci[k]) - 0.95, m), Vector3(4.7, float(croci[k + 1]) - 0.95, m), 0.45, 0.035, 8)
		for j in range(1, 8):
			var t := c._t
			c._t = t * Transform3D(Basis(Vector3.UP, 0.5 * sin(j * 2.3 + k)), (fila[j] as Vector3) - Vector3(0, 0.03, 0))
			if j % 2 == 0:
				_carpa(c, Vector3.ZERO, Vector3(0.80 if (j / 2 + k) % 2 == 0 else -0.80, -0.42, 0.42), 0.86 + 0.16 * ((j + k) % 2), (j / 2 + k) % 3)
			else:
				c.carta(Vector3.ZERO, 0.24, 0.7 + 0.16 * (j % 3), j + k)
			c._t = t
	for z: float in [23.4, 15.8]:
		c.lumi.append([Vector3(0, 5.2, z), 3.2, 14.0, CHIARO_SALE])


## La fiamma in testa a un albero: una striscia di stoffa che il vento tiene quasi dritta.
func _pennello(c: Cantiere, p: Vector3, lungo: float, quale := 0) -> void:
	c.palo(p, p + Vector3(0, 0.75, 0), 0.05, 0.02, K.RAME, 5)
	var era := c.tinta
	c.tinta = [Color(0.40, 0.92, 0.70), Color(1.0, 0.62, 0.40)][quale]
	for k in 5:
		var a := k / 5.0
		var b := (k + 1) / 5.0
		var su := func(t: float, giu: float) -> Vector3:
			return p + Vector3(t * lungo * 0.92, 0.72 - giu * (0.52 * (1.0 - t) + 0.05) - t * t * 0.55, 0.16 * sin(t * 6.0))
		var uv := PackedVector2Array([Vector2(a * 0.6, 0.30), Vector2(b * 0.6, 0.30), Vector2(b * 0.6, 0.44), Vector2(a * 0.6, 0.44)])
		c.quadro(su.call(a, 0.0), su.call(b, 0.0), su.call(b, 1.0), su.call(a, 1.0), K.VELA, uv)
		c.appeso(a * 2.0, b * 2.0, b * 2.0, a * 2.0)
		c.quadro(su.call(b, 0.0), su.call(a, 0.0), su.call(a, 1.0), su.call(b, 1.0), K.VELA, PackedVector2Array([uv[1], uv[0], uv[3], uv[2]]))
		c.appeso(b * 2.0, a * 2.0, a * 2.0, b * 2.0)
	c.tinta = era


# ------------------------------------------------------------------ contro le mura, e fra le case
func _vita(c: Cantiere) -> void:
	for a: Array in _aperti:                                 # l'ombra di tutto il paese è la sagoma: un disegno solo, invece di quaranta rifatti per ogni cascata
		a[2] = false
	var mi := MeshInstance3D.new()
	mi.name = "sagoma"
	mi.mesh = _sagoma.mesh()
	var buia := StandardMaterial3D.new()
	buia.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = buia
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	radice.add_child(mi)
	var giri := [0.50, -0.50, 1.03, -1.03, 2.06, -2.06, 2.40, -2.40, 2.75, -2.75]
	for k in giri.size():
		var a: float = giri[k]
		c.qui(Vector3(sin(a), 0, cos(a)) * 38.50, a + PI)
		match k % 5:
			0:                                               # una barca ritta contro il muro, i remi accanto
				_barca_ritta(c, Vector3(-0.35, 0, 0.05), 3.3, 0.10)
				_remo(c, Vector3(0.75, 3.0, -0.25), Vector3(0.95, 0.02, 0.38))
				_remo(c, Vector3(1.05, 2.9, -0.25), Vector3(1.28, 0.02, 0.36))
			1:
				c.cassa(Vector3(-0.75, 0, 0), Vector3(0.95, 0.75, 0.75), 0.15)
				c.cassa(Vector3(-0.65, 0.77, 0), Vector3(0.7, 0.55, 0.6), -0.3)
				c.botte(Vector3(0.40, 0, 0.05), 0.42, 1.0)
				_rotolo(c, Vector3(1.25, 0, 0.10), 0.34, 4)
				_biglia(c, Vector3(-0.55, 1.48, 0.05), 0.15, 0, 1.0, 7)
			2:                                               # la rastrelliera dei pesci
				for x: float in [-1.35, 1.35]:
					c.palo(Vector3(x, 0, 0.02), Vector3(x, 2.35, -0.02), 0.075, 0.06, K.TRAVE, 6)
				for y: float in [2.22, 1.35]:
					c.trave(Vector3(-1.55, y, 0), Vector3(1.55, y, 0), 0.08, 0.09)
				_pesci(c, Vector3(-1.35, 2.18, 0.08), Vector3(1.35, 2.18, 0.08), 6, 0.55)
				_pesci(c, Vector3(-1.35, 1.30, 0.08), Vector3(1.35, 1.30, 0.08), 5, 0.60, Color(0.86, 0.56, 0.30))
			3:                                               # un'ancora appoggiata al muro
				c.qui(Vector3(sin(a), 0, cos(a)) * 38.50, a + PI, Vector3(-0.17, 0, 0.10))
				c._t = c._t * Transform3D(Basis(), Vector3(0, 0.35, 0.30))
				_ancora(c, 0.56)
				c.qui(Vector3(sin(a), 0, cos(a)) * 38.50, a + PI)
				_rotolo(c, Vector3(1.35, 0, 0.05), 0.38, 3)
			_:
				_barca_ritta(c, Vector3(0.55, 0, 0.05), 2.9, -0.08)
				c.botte(Vector3(-0.80, 0.42, -0.35), 0.42, 0.95, true)
				c.botte(Vector3(-0.30, 0.0, 0.10), 0.36, 0.85)
	c.qui()
	# le due corde di festa, dai fanali del Castello alle ultime antenne del mercato
	for s: float in [-1.0, 1.0]:
		var fila := _cima(c, Vector3(s * 4.8, 11.5, -19.0), Vector3(s * 10.5, 10.6, 13.4), 2.0, 0.04, 24)
		for j in range(1, 24):
			var p: Vector3 = fila[j]
			var t := c._t
			c._t = t * Transform3D(Basis(Vector3.UP, PI * 0.5 + 0.17 * s), p - Vector3(0, 0.02, 0))
			if j % 6 == 3:
				c._t = t
				c.palo(p, p - Vector3(0, 0.35, 0), 0.016, 0.016, K.CORDA, 4)
				_bordo(c, p - Vector3(0, 0.35, 0), 0 if j % 12 == 3 else 1, 1.1, 1.7)
			elif j % 6 == 0:
				_carpa(c, Vector3.ZERO, Vector3(0.80, -0.45, 0.40), 1.0, j / 6 + int(s > 0.0))
			else:
				_bandierina(c, 0.62, 0.80, (j + int(s > 0.0)) % 3)
			c._t = t
	_nebbie()
	# il fumo dell'affumicatoio
	for p: Vector3 in _camini:
		var f := Equip.particelle(radice, 14, 1.7, 6.5, Color(0.30, 0.29, 0.30), Color(0.14, 0.14, 0.16), 0.55, true)
		f.position = p
		f.direction = Vector3(0.3, 1.0, 0.1).normalized()
		f.spread = 10.0
		f.gravity = Vector3(0.12, 0.08, 0.04)
		f.initial_velocity_min = 0.7
		f.initial_velocity_max = 1.1
		f.preprocess = 6.0
		f.visibility_range_end = 130.0


## La nebbia che ha portato qui le navi: lembi che strisciano per terra, larghi, radi, lenti. (Niente banchi volumetrici: di notte ci sono già quelli del mondo, fitti perché l'Approdo sta in una conca, e coi miei sopra il Castello spariva.)
func _nebbie() -> void:
	for q: Array in [[Vector3(0, 0.8, 49), Vector3(24, 0.3, 8), Vector3(0.5, 0, -0.3), 16], [Vector3(0, 0.7, 2), Vector3(12, 0.2, 26), Vector3(-0.4, 0, 0.3), 18], [Vector3(-48, 0.8, 0), Vector3(6, 0.3, 26), Vector3(0.2, 0, 0.5), 10],
			[Vector3(48, 0.8, 0), Vector3(6, 0.3, 26), Vector3(-0.2, 0, -0.5), 10]]:
		var n := Equip.particelle(radice, int(q[3]), 1.0, 12.0, Color(0.46, 0.54, 0.52), Color(0.40, 0.48, 0.47), 0.13, true)
		(n.mesh as QuadMesh).size = Vector2(9.0, 2.4)
		Equip.fumo_basso(n, (q[0] as Vector3).y)
		n.position = q[0]
		n.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		n.emission_box_extents = q[1]
		n.direction = (q[2] as Vector3).normalized()
		n.spread = 12.0
		n.initial_velocity_min = 0.25
		n.initial_velocity_max = 0.60
		n.angle_min = -4.0
		n.angle_max = 4.0
		n.angular_velocity_min = -0.4
		n.angular_velocity_max = 0.4
		n.preprocess = 12.0
		n.visibility_range_end = 130.0


## Una barca ritta sulla poppa, contro il muro che sta a z meno: si vede la pancia.
func _barca_ritta(c: Cantiere, o: Vector3, lunga: float, piega: float) -> void:
	var v := Scafo.new()
	v.l = lunga
	v.b = 0.66
	v.h = 0.60
	v.prua = 0.45
	v.poppa = 0.25
	v.coda = 0.72
	v.slancio = 0.30
	v.sella = 0.16
	v.alza = 0.20
	v.tondo = Vector2(0.55, 1.5)
	var t := c._t
	c._t = t * Transform3D(Basis(Vector3.BACK, piega) * Basis(Vector3.RIGHT, -0.10) * Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)), o + Vector3(0, 0.02, 0.52))
	_barca(c, v, 5, false)
	_paratia(c, v, 0.004, K.RITTE)
	c._t = t


## Una bandierina a punta, sulla corda.
func _bandierina(c: Cantiere, w: float, h: float, quale: int) -> void:
	var era := c.tinta
	c.tinta = [Color(0.40, 0.92, 0.70), Color(1.0, 0.98, 0.92), Color(1.0, 0.62, 0.40)][quale]
	var a := Vector3(-w * 0.5, 0, 0)
	var b := Vector3(w * 0.5, 0, 0)
	var g := Vector3(0, -h, 0)
	c.quadro(a, b, g, a, K.VELA, PackedVector2Array([Vector2(0.60, 0.30), Vector2(0.76, 0.30), Vector2(0.68, 0.46), Vector2(0.60, 0.30)]))
	c.appeso(0.0, 0.0, h, 0.0)
	c.quadro(b, a, g, b, K.VELA, PackedVector2Array([Vector2(0.76, 0.30), Vector2(0.60, 0.30), Vector2(0.68, 0.46), Vector2(0.76, 0.30)]))
	c.appeso(0.0, 0.0, h, 0.0)
	c.tinta = era


# ------------------------------------------------------------------ per terra
## La strada è una passerella di tavole prese dalle coperte, posate una per una sul bagnato; in piazza le lastre e, intarsiata, la rosa dei venti dell'ammiraglia: qui il nord non torna mai due volte.
func _strade(c: Cantiere) -> void:
	_tavolato(c, Vector3(0, 0, 43.0), Vector3(0, 0, -0.2), 5.2)
	_tavolato(c, Vector3(0, 0, -13.8), Vector3(0, 0, -19.3), 4.2)
	for s: float in [-1.0, 1.0]:
		_tavolato(c, Vector3(s * 41.5, 0, 0), Vector3(s * 3.0, 0, 0), 3.4)
	var o := Vector3(0, 0, -7)
	c.prisma(o, 6.75, 6.65, 0.0, 0.075, K.PIETRA, 24)
	var su := func(a: float, r: float, y: float) -> Vector3: return o + Vector3(sin(a) * r, y, cos(a) * r)
	for k in 24:
		var a := TAU * (k - 0.5) / 24.0
		var b := TAU * (k + 0.5) / 24.0
		for g: Array in [[6.65, 6.30, K.PIETRA], [5.62, 1.0, K.LASTRE]]:
			_steso(c, [su.call(a, g[1], 0.075), su.call(b, g[1], 0.075), su.call(b, g[0], 0.075), su.call(a, g[0], 0.075)], g[2])
		c.quadro(su.call(a, 5.62, 0.075), su.call(b, 5.62, 0.075), su.call(b, 6.30, 0.075), su.call(a, 6.30, 0.075), K.ONDE,      # le onde girano attorno alla rosa
				PackedVector2Array([Vector2(k * 1.25, 0.49), Vector2(k * 1.25 + 1.25, 0.49), Vector2(k * 1.25 + 1.25, 0.01), Vector2(k * 1.25, 0.01)]))
	for giro in 2:                                           # prima le punte piccole, sotto; poi le otto grandi
		var lunga: float = [4.1, 5.8][giro]
		var valle: float = [1.9, 2.1][giro]
		var y: float = [0.088, 0.100][giro]
		for k in 8:
			var a := TAU * (k + 0.5 * (1 - giro)) / 8.0
			var punta: Vector3 = su.call(a, lunga, y)
			var cuore: Vector3 = su.call(a, 0.8, y)
			_steso(c, [cuore, punta, su.call(a - TAU / 32.0, valle, y), cuore], K.RAME)
			c.tinta = Color(0.70, 0.74, 0.72)
			_steso(c, [cuore, su.call(a + TAU / 32.0, valle, y), punta, cuore], K.OSSO)
			c.tinta = Color.WHITE
	# le passerelle: da ogni porta alla strada più vicina, che qui coll'acqua alta si va per tavole
	for via: Array in [[Vector3(-17.6, 0, -9.5), Vector3(-15.8, 0, -1.8), 1.6], [Vector3(18.3, 0, -8.0), Vector3(16.4, 0, -1.8), 1.6], [Vector3(-17.7, 0, 14.0), Vector3(-16.4, 0, 1.8), 1.7],
			[Vector3(17.7, 0, 15.6), Vector3(16.6, 0, 1.8), 1.6], [Vector3(-16.0, 0, -21.6), Vector3(-15.5, 0, -17.0), 2.2], [Vector3(-15.3, 0, -16.6), Vector3(-5.6, 0, -10.6), 1.7],
			[Vector3(5.6, 0, -10.6), Vector3(15.5, 0, -17.4), 1.7], [Vector3(15.8, 0, -17.8), Vector3(16.0, 0, -21.4), 2.2]]:
		_tavolato(c, via[0], via[1], via[2])
	# le reti stese ad asciugare, coi galleggianti ancora legati, e le cime lasciate lì
	_stesa(c, Vector3(-13.6, 0, -12.2), 0.35, 4.6, 3.0)
	_stesa(c, Vector3(30.6, 0, 20.4), -0.62, 5.2, 3.4)
	_stesa(c, Vector3(-9.8, 0, 32.4), 0.22, 4.4, 3.0)
	_stesa(c, Vector3(-30.4, 0, 8.4), 1.25, 4.8, 3.2)
	for fila: Array in [[Vector3(8.3, 0, 36.6), Vector3(6.9, 0, 34.4), Vector3(8.6, 0, 32.2), Vector3(7.0, 0, 30.4), Vector3(9.2, 0, 29.2)], [Vector3(33.6, 0, 4.6), Vector3(30.8, 0, 3.0), Vector3(29.0, 0, 5.0), Vector3(26.8, 0, 3.4)]]:
		c.curva(fila.map(func(q: Vector3) -> Vector3: return q + Vector3(0, 0.045, 0)), fila.map(func(_q: Vector3) -> float: return 0.05), K.CORDA, 4, 5)
		_rotolo(c, fila[-1], 0.40)


## Una rete stesa per terra ad asciugare: gli orli storti, qualche piega, una fila di galleggianti da una parte.
func _stesa(c: Cantiere, o: Vector3, giro: float, lx: float, lz: float) -> void:
	var t := Transform3D(Basis(Vector3.UP, giro), o)
	var fila := []
	for i in 5:
		for j in 4:
			var orlo := i in [0, 4] or j in [0, 3]
			var sto := c.caso.randf_range(-0.34, 0.34) if orlo else 0.0
			fila.append(Vector3((i / 4.0 - 0.5) * lx + sto, 0.022 if orlo or c.caso.randf() < 0.5 else c.caso.randf_range(0.05, 0.13), (j / 3.0 - 0.5) * lz + sto * 0.8))
	for i in 4:
		for j in 3:
			var p := [fila[i * 4 + j], fila[i * 4 + 4 + j], fila[i * 4 + 5 + j], fila[i * 4 + 1 + j]]
			c.quadro(t * p[0], t * p[1], t * p[2], t * p[3], K.RETE, PackedVector2Array(p.map(func(q: Vector3) -> Vector2: return Vector2(q.x, q.z) * 0.36)))
	for i in 4:
		c.palo(t * (fila[i * 4 + 3] + Vector3(0, 0.02, 0)), t * (fila[i * 4 + 7] + Vector3(0, 0.02, 0)), 0.035, 0.035, K.CORDA, 4)
		_biglia(c, t * ((fila[i * 4 + 3] as Vector3).lerp(fila[i * 4 + 7], 0.5) + Vector3(0, 0.10, 0.08)), 0.13, 0 if i % 3 else 1, 0.7, 6)


## Tavole di traverso da `a` a `b`, larghe `w` tutte insieme: ognuna un po' storta, qualcuna rotta, qualcuna che manca.
func _tavolato(c: Cantiere, a: Vector3, b: Vector3, w: float) -> void:
	var via := (b - a).normalized()
	var x := Vector3.UP.cross(-via)
	var lunga := a.distance_to(b)
	var d := 0.0
	while d < lunga:
		var p := c.caso.randf_range(0.44, 0.64)
		var riga: int = [0, 1, 2, 5, 0, 3, 1, 4][c.caso.randi() % 8]
		var sx := -w * 0.5 + c.caso.randf_range(-0.22, 0.10)
		var dx := w * 0.5 + c.caso.randf_range(-0.10, 0.22)
		var sorte := c.caso.randf()
		if sorte < 0.03:
			d += p
			continue
		if sorte < 0.10:
			sx += c.caso.randf_range(0.6, 1.8)
		elif sorte < 0.17:
			dx -= c.caso.randf_range(0.6, 1.8)
		var st := c.caso.randf_range(-0.045, 0.045)
		var y := c.caso.randf_range(0.035, 0.070)
		var m := a + via * (d + p * 0.5)
		var g := p * 0.5 - 0.018
		var q := func(l: float, z: float) -> Vector3: return m + x * l + via * (-z + l * st * 0.25) + Vector3(0, y, 0)
		var u := c.caso.randf()
		c.tinta = Color.WHITE * c.caso.randf_range(0.80, 1.06)
		c.tinta.a = 1.0
		c.quadro(q.call(sx, -g), q.call(dx, -g), q.call(dx, g), q.call(sx, g), K.PONTILE, PackedVector2Array([Vector2(u, (riga + 0.04) / 6.0), Vector2(u + (dx - sx) * 0.25, (riga + 0.04) / 6.0), Vector2(u + (dx - sx) * 0.25, (riga + 0.96) / 6.0), Vector2(u, (riga + 0.96) / 6.0)]))
		var giu := Vector3(0, -0.09, 0)
		c.quadro(q.call(sx, g), q.call(dx, g), (q.call(dx, g) as Vector3) + giu, (q.call(sx, g) as Vector3) + giu, K.TRAVE)
		c.ombra(0.7, 0.7, 0.4, 0.4)
		d += p
	c.tinta = Color.WHITE


## Un pezzo di selciato: il disegno è quello del villaggio visto da sopra, così le pietre passano da un pezzo all'altro.
func _steso(c: Cantiere, p: Array, strato: int) -> void:
	c.quadro(p[0], p[1], p[2], p[3], strato, PackedVector2Array(p.map(func(q: Vector3) -> Vector2: return Vector2(q.x, q.z) / 2.7)))
