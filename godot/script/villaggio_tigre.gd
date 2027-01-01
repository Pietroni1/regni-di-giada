extends VillaggioAntico
## La Rocca dei Bambù (regno della Tigre), rifatta nello stile antico il 31 dicembre: un castello di montagna tirato su dentro la carcassa di una bestia. Il teschio sta sopra la porta grande, con la
## brace nelle orbite; la spina dorsale corre sopra la strada del mercato e le costole la reggono, con le lanterne appese. Il resto è quello di chi ci vive: pietra a secco, assi affumicate, tegole nere,
## paglia, ferro, stendardi con l'artigliata, bambù contro le mura. In piazza una lastra sola, con i tre solchi che la Bestia ci ha lasciato prima di morire.
## (Prima era tutto scolpito, con le case che facevano la faccia di una tigre: all'autore non è piaciuto.)

const K := preload("res://script/cantiere.gd")
const ROSSA := Color(1.0, 0.34, 0.18)

var _case := 0
var _bestia := {}
var _ossa := {}


func prepara() -> void:
	_bestia = forme("res://modelli/rocca.glb")
	_ossa = forme("res://modelli/ossa.glb")


func _vesti(c: Cantiere) -> void:
	c.insegna = K.ARTIGLI


func _spigoli_ritti(c: Cantiere, w: float, d: float, y0: float, y1: float, g := 0.28) -> void:
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			c.trave(Vector3(sx * w, y0, sz * d), Vector3(sx * w, y1, sz * d), g, g)


## Lo stesso pezzo sui quattro fianchi: `fai` riceve il fianco (0 davanti) e la distanza dal mezzo.
func _attorno(c: Cantiere, o: Vector3, w: float, d: float, fai: Callable) -> void:
	for k in 4:
		c.qui(o, k * PI * 0.5)
		fai.call(k, d if k % 2 == 0 else w)
	c.qui()


# ------------------------------------------------------------------ le case
func _edificio(c: Cantiere, b: Dictionary, w: float, d: float) -> void:
	match String(b.kind):
		"pagoda":
			_mastio(c)
		"hall":
			_sala(c)
		"forge":
			_fucina(c)
		_:
			_casa(c, w * 0.5, d * 0.5, _case)
			_case += 1


## Il mastio: un basamento di massi con la porta di ferro, tre piani che si stringono, e in cima il fuoco che si vede da tutta la valle.
func _mastio(c: Cantiere) -> void:
	c.scarpa(4.25, 4.25, 0.0, 3.3, 0.66)
	c.scatola(Vector3(0, 3.38, 0), Vector3(9.0, 0.24, 9.0), K.PIETRA, "")
	# l'androne
	c.scatola(Vector3(0, 1.75, 4.5), Vector3(4.6, 3.5, 1.0), K.PIETRA, "sd")
	c.uscio(0.0, 0.14, 2.5, 2.7, 5.0, 4, 0.34)
	c.torcia(-1.95, 2.2, 5.0)
	c.torcia(1.95, 2.2, 5.0)
	c.qui(Vector3(0, 0, 4.7)).tettuccio(2.8, 1.15, 3.72, 0.75, 0.62)
	c.qui()
	c.quadretto(-0.62, 3.62, 0.62, 4.86, 5.30, K.TIGRE)
	c.scatola(Vector3(0, 4.24, 5.14), Vector3(1.3, 1.3, 0.28), K.PIETRA, "")
	# primo piano: assi, e una fascia di calce sotto la gronda
	c.corpo(4.0, 4.0, 3.5, 5.5, K.ASSI, 0.8, 1.0)
	c.fascia(4.02, 4.02, 5.5, 5.55, 5.55, 3.4, 3.4, 6.25, 1.35, K.CALCE)
	_spigoli_ritti(c, 4.0, 4.0, 3.5, 6.4, 0.32)
	_attorno(c, Vector3.ZERO, 4.0, 4.0, func(k: int, z: float) -> void:
		c.trave(Vector3(-4.1, 5.5, z + 0.05), Vector3(4.1, 5.5, z + 0.05), 0.22, 0.24)
		for x: float in ([-1.55, 1.55] if k > 0 else [-2.55, 2.55]):
			c.finestra(x, 4.05, 1.25, 1.15, z, k % 2 == 0))
	for s in [-1.0, 1.0]:
		c.stendardo(s * 3.55, 6.15, 1.15, 4.1, 4.95, 0 if s < 0.0 else 1)
	c.gonna(5.55, 5.55, 3.4, 3.4, 6.25, 1.35, 0.5)
	# il frontone in mezzo alla prima gonna
	c.qui(Vector3(0, 0, 4.35), PI * 0.5).tettuccio(1.35, 1.95, 6.75, 1.5, 0.0)
	c.qui()
	c.quadro(Vector3(-0.02, 8.12, 5.45), Vector3(0.02, 8.12, 5.45), Vector3(1.72, 6.80, 5.45), Vector3(-1.72, 6.80, 5.45), K.ASSI)
	c.quadretto(-0.44, 6.92, 0.44, 7.80, 5.50, K.TIGRE)
	# secondo piano
	c.corpo(3.35, 3.35, 7.2, 9.0, K.TELAIO, 0.8, 1.0)
	c.fascia(3.37, 3.37, 9.0, 4.7, 4.7, 2.7, 2.7, 9.45, 1.2, K.CALCE)
	_spigoli_ritti(c, 3.35, 3.35, 7.2, 9.6, 0.26)
	_attorno(c, Vector3.ZERO, 3.35, 3.35, func(k: int, z: float) -> void:
		for x: float in [-1.7, 1.7]:
			c.finestra(x, 7.95, 1.2, 1.0, z, k != 2))
	c.gonna(4.7, 4.7, 2.7, 2.7, 9.45, 1.2, 0.45)
	# in cima: la stanza di guardia e il ballatoio
	c.scatola(Vector3(0, 10.42, 0), Vector3(7.0, 0.18, 7.0), K.TRAVE, "")
	c.fascia(2.55, 2.55, 10.3, 4.25, 4.25, 2.5, 0.0, 12.2, 3.3, K.ASSI, 0.45)
	_spigoli_ritti(c, 2.55, 2.55, 10.4, 12.4, 0.26)
	_attorno(c, Vector3.ZERO, 3.35, 3.35, func(_k: int, z: float) -> void:
		c.finestra(0.0, 10.95, 2.6, 1.05, 2.55, true)
		for y: float in [10.92, 11.28]:
			c.trave(Vector3(-3.5, y, z), Vector3(3.5, y, z), 0.10, 0.11)
		for i in 8:
			c.trave(Vector3(-3.35 + i * 0.957, 10.45, z), Vector3(-3.35 + i * 0.957, 11.42 if i % 7 == 0 else 11.28, z), 0.11, 0.11))
	c.tetto_timpani(4.25, 4.25, 12.2, 3.3, 2.5, 0.45, 0.55, 1.05)
	for s in [-1.0, 1.0]:
		c.cesto(Vector3(s * 3.0, 10.5, 3.0), 0.72, 0.5, 8.0)


## La sala grande, dove si fanno le casate: il portico davanti, un tetto più alto delle mura.
func _sala(c: Cantiere) -> void:
	c.scatola(Vector3(0, 0.22, 0), Vector3(9.0, 0.44, 6.0), K.PIETRA, "s", Vector2.ZERO, K.LASTRE)
	c.scatola(Vector3(0, 0.12, 2.85), Vector3(3.0, 0.24, 0.5), K.PIETRA)
	c.qui(Vector3(0, 0, -0.5))
	c.corpo(4.1, 2.3, 0.44, 2.75, K.TELAIO, 0.75, 1.0)
	c.fascia(4.12, 2.32, 2.75, 5.8, 4.3, 3.4, 0.0, 3.55, 3.9, K.CALCE, 0.42, 0.4, -0.5)
	_spigoli_ritti(c, 4.1, 2.3, 0.44, 3.6, 0.3)
	c.trave(Vector3(-4.2, 2.75, 2.34), Vector3(4.2, 2.75, 2.34), 0.22, 0.26)
	c.uscio(0.0, 0.46, 2.1, 2.05, 2.3, 4, 0.26)
	for s in [-1.0, 1.0]:
		c.finestra(s * 2.65, 1.15, 1.7, 1.25, 2.3)
	c.qui()
	for x in [-4.15, -1.65, 1.65, 4.15]:
		c.prisma(Vector3(x, 0, 2.6), 0.36, 0.28, 0.42, 0.66, K.PIETRA, 8)
		c.palo(Vector3(x, 0.6, 2.6), Vector3(x, 3.5, 2.6), 0.20, 0.17, K.TRAVE, 8)
		c.trave(Vector3(x, 3.32, -1.0), Vector3(x, 3.32, 3.35), 0.22, 0.28)
		c.quadretto(x - 0.24, 2.62, x + 0.24, 3.10, 2.83, K.TIGRE)
	c.trave(Vector3(-4.9, 3.42, 2.6), Vector3(4.9, 3.42, 2.6), 0.30, 0.36)
	c.tetto_timpani(5.8, 4.3, 3.55, 3.9, 3.4, 0.42, 0.55, 1.05)
	for s in [-1.0, 1.0]:
		c.stendardo(s * 2.9, 3.18, 1.2, 1.9, 2.72, 2 if s < 0.0 else 3)
		c.lanterna_carta(Vector3(s * 1.0, 3.22, 3.1), ROSSA, 1.25)
	c.lumi.append([c._t * Vector3(0, 2.3, 3.9), 2.6, 8.5, Color(1.0, 0.60, 0.36)])


## La fucina: tre muri di mattoni, la bocca del forno, il camino che butta fiamme.
func _fucina(c: Cantiere) -> void:
	c.scatola(Vector3(0, 0.08, 0), Vector3(8.0, 0.16, 6.0), K.PIETRA, "s", Vector2.ZERO, K.LASTRE)
	c.scatola(Vector3(0, 2.0, -2.72), Vector3(7.9, 3.9, 0.5), K.MATTONE)
	c.scatola(Vector3(-3.7, 2.0, -0.7), Vector3(0.5, 3.9, 3.6), K.MATTONE, "")
	c.scatola(Vector3(3.72, 0.7, -0.7), Vector3(0.4, 1.3, 3.6), K.MATTONE, "")
	# il forno e il suo camino
	c.scatola(Vector3(-1.7, 1.5, -1.75), Vector3(3.4, 2.9, 1.9), K.SECCO, "s")
	c.scatola(Vector3(-1.7, 3.0, -1.75), Vector3(3.6, 0.24, 2.1), K.PIETRA, "")
	c.qui(Vector3(-1.7, 0, -0.80))
	c.arco(0.72, 1.05, 0.55, 2.15, 0.42, 0.0, K.PIETRA, K.MATTONE)
	for s in [-1.0, 1.0]:
		c.scatola(Vector3(s * 0.98, 1.08, 0.21), Vector3(0.52, 2.15, 0.42), K.PIETRA)
	c.scatola(Vector3(0, 0.36, 0.30), Vector3(1.5, 0.6, 0.62), K.PIETRA, "s", Vector2.ZERO, K.BRACE)
	c.quadretto(-0.72, 0.62, 0.72, 1.62, 0.03, K.BRACE)
	c.fiamma(Vector3(-0.28, 0.62, 0.20), 0.8, 0.0)
	c.fiamma(Vector3(0.24, 0.62, 0.24), 1.0, 0.0)
	c.lumi.append([c._t * Vector3(0.9, 1.5, 1.9), 3.6, 11.0, Color(1.0, 0.56, 0.28)])
	c.qui()
	c.prisma(Vector3(-1.7, 0, -1.9), 1.35, 0.80, 3.1, 8.4, K.MATTONE, 4)
	c.prisma(Vector3(-1.7, 0, -1.9), 1.02, 1.02, 8.3, 8.62, K.PIETRA, 4, 0.0, K.BRACE, true)
	c.fiamma(Vector3(-1.7, 8.55, -1.9), 1.7, 0.6, 9.0)
	# il tetto, su quattro pali
	for x in [-3.7, 3.7]:
		c.palo(Vector3(x, 0.1, 2.65), Vector3(x, 3.5, 2.65), 0.19, 0.16, K.TRAVE, 8)
	c.palo(Vector3(3.72, 1.3, -2.4), Vector3(3.72, 3.5, -2.4), 0.16, 0.16, K.TRAVE, 6)
	c.trave(Vector3(-4.4, 3.46, 2.65), Vector3(4.4, 3.46, 2.65), 0.26, 0.32)
	c.tetto(5.1, 4.1, 3.5, 2.7, 2.7, 0.45, K.TEGOLE, 0.85)
	# l'incudine sul ceppo, la botte dell'acqua, le lame finite e quelle da finire
	c.palo(Vector3(0.9, 0.1, 1.35), Vector3(0.9, 0.72, 1.35), 0.40, 0.36, K.CORTECCIA, 8)
	c.quadro(Vector3(0.6, 0.73, 1.05), Vector3(1.2, 0.73, 1.05), Vector3(1.2, 0.73, 1.65), Vector3(0.6, 0.73, 1.65), K.CEPPI, PackedVector2Array([Vector2(0.02, 0.02), Vector2(0.15, 0.02), Vector2(0.15, 0.15), Vector2(0.02, 0.15)]))
	c.scatola(Vector3(0.9, 0.82, 1.35), Vector3(0.34, 0.18, 0.26), K.FERRO, "")
	c.scatola(Vector3(0.94, 1.0, 1.35), Vector3(0.78, 0.18, 0.24), K.FERRO, "")
	c.palo(Vector3(0.58, 1.0, 1.35), Vector3(0.22, 1.05, 1.35), 0.10, 0.01, K.FERRO, 6)
	c.trave(Vector3(0.80, 1.115, 1.33), Vector3(1.42, 1.115, 1.45), 0.05, 0.03, K.BRACE)
	c.botte(Vector3(3.0, 0.16, 2.1), 0.42, 0.95)
	c.botte(Vector3(2.95, 0.16, -1.9), 0.42, 1.0)
	_lame(c.qui(Vector3(1.9, 0.16, -2.35)), 1.9, 5)
	c.qui()
	c.cassa(Vector3(-3.0, 0.16, 1.5), Vector3(0.9, 0.7, 0.7), 0.2)
	for k in 4:
		c.catena(Vector3(0.3 + k * 0.7, 3.4, 0.4), Vector3(0.3 + k * 0.7, 2.3 + 0.2 * (k % 2), 0.4), 0.2)
		c.trave(Vector3(0.3 + k * 0.7, 2.3 + 0.2 * (k % 2), 0.4), Vector3(0.3 + k * 0.7, 1.75 + 0.1 * k, 0.4), 0.05, 0.16, K.FERRO)
	c.quadretto(-0.55, 3.62, 0.55, 4.72, 4.02, K.TIGRE)
	c.scatola(Vector3(0, 4.17, 3.86), Vector3(1.16, 1.16, 0.28), K.PIETRA, "")


## Una rastrelliera di lame e lance, larga `l`.
func _lame(c: Cantiere, l: float, quante: int) -> void:
	for s in [-1.0, 1.0]:
		c.trave(Vector3(s * l * 0.5, 0, 0), Vector3(s * l * 0.5, 1.5, -0.12), 0.10, 0.10)
	for y in [0.45, 1.3]:
		c.trave(Vector3(-l * 0.5 - 0.1, y, 0.02 - y * 0.08), Vector3(l * 0.5 + 0.1, y, 0.02 - y * 0.08), 0.08, 0.09)
	for k in quante:
		var x := lerpf(-l * 0.40, l * 0.40, float(k) / maxi(quante - 1, 1))
		if k % 3 == 1:
			c.palo(Vector3(x, 0.02, 0.18), Vector3(x + 0.05, 1.9, -0.10), 0.026, 0.026, K.TRAVE, 5)
			c.trave(Vector3(x + 0.05, 1.88, -0.10), Vector3(x + 0.06, 2.35, -0.17), 0.10, 0.02, K.PIETRA)
		else:
			c.trave(Vector3(x, 0.08, 0.17), Vector3(x + 0.02, 1.10, 0.0), 0.075, 0.022, K.PIETRA)
			c.trave(Vector3(x - 0.10, 1.11, 0.0), Vector3(x + 0.14, 1.11, 0.0), 0.05, 0.05, K.FERRO)
			c.palo(Vector3(x + 0.02, 1.12, 0.0), Vector3(x + 0.025, 1.40, -0.04), 0.028, 0.026, K.TENDONE, 5)


## Le quattro case: il cacciatore (paglia e pelli), l'armaiolo (due piani), la speziale (canne e scaffali), il conciatore.
func _casa(c: Cantiere, w: float, d: float, quale: int) -> void:
	match quale % 4:
		0, 3:
			var s := 1.0 if quale % 4 == 0 else -1.0
			c.scarpa(w - 0.75, d - 0.65, 0.0, 1.0, 0.28, K.SECCO, false, 2)
			c.fascia(w - 0.8, d - 0.7, 1.0, w + 0.65, d + 0.75, 2.3, 0.0, 2.85, 4.3, K.ASSI if s > 0.0 else K.TELAIO)
			_spigoli_ritti(c, w - 0.8, d - 0.7, 0.9, 3.1, 0.30)
			var z := d - 0.7
			c.uscio(-1.5 * s, 0.10, 1.5, 2.15, z + 0.30, 3, 0.26)
			c.finestra(1.35 * s, 1.35, 1.8, 1.1, z)
			c.finestra(-3.35 * s, 1.35, 0.9, 1.1, z, false)
			c.tetto(w + 0.65, d + 0.75, 2.85, 4.3, 2.3, 0.0, K.PAGLIA)
			c.trave(Vector3(-w - 0.2, 2.86, z + 0.2), Vector3(w + 0.2, 2.86, z + 0.2), 0.24, 0.26)
			c.torcia(-0.25 * s, 2.0, z, 1.0)
			# le corna sopra la porta, le pelli tese ad asciugare, la legna
			c.teschio(_ossa.teschio_corvo, Vector3(-1.5 * s, 2.72, z + 0.62), 0.0, 1.9, 0.25)
			for q in [-1.0, 1.0]:
				c.curva([Vector3(-1.5 * s + q * 0.10, 2.86, z + 0.50), Vector3(-1.5 * s + q * 0.55, 3.10, z + 0.55), Vector3(-1.5 * s + q * 0.80, 3.62, z + 0.72)], [0.06, 0.05, 0.008], K.OSSO, 5)
			c.legna(3.55 * s, 1.35, 1.15, z + 0.05, 0.62)
			_attorno(c, Vector3.ZERO, w - 0.8, d - 0.7, func(k: int, q: float) -> void:
				if k == 1 or k == 3:
					c.finestra(0.0, 1.35, 1.4, 1.1, q, k == 1))
			c.qui(Vector3(s * (w - 0.42), 0, 0.2), s * PI * 0.5)
			c.stendardo(0.0, 2.55, 1.7, 1.75, 0.22, 3 if s > 0.0 else 2)
			c.qui()
		1:
			c.scatola(Vector3(0, 0.18, 0), Vector3(w * 2.0 - 0.6, 0.36, d * 2.0 - 0.6), K.PIETRA, "s")
			c.corpo(w - 0.6, d - 0.6, 0.36, 2.75, K.TELAIO, 0.72, 0.6)
			_spigoli_ritti(c, w - 0.6, d - 0.6, 0.3, 2.8, 0.30)
			_attorno(c, Vector3.ZERO, w - 0.6, d - 0.6, func(k: int, q: float) -> void:
				var l := (w if k % 2 == 0 else d) - 0.6
				for i in int(l * 2.0 / 1.05) + 1:
					var x := lerpf(-l, l, i / float(int(l * 2.0 / 1.05)))
					c.trave(Vector3(x, 2.86, q - 0.4), Vector3(x, 2.86, q + 0.42), 0.20, 0.22))
			c.fascia(w - 0.25, d - 0.25, 2.98, w + 1.0, d + 1.0, 3.2, 0.0, 5.15, 3.3, K.ASSI, 0.45)
			c.scatola(Vector3(0, 2.99, 0), Vector3(w * 2.0 - 0.4, 0.10, d * 2.0 - 0.4), K.TRAVE, "")
			_spigoli_ritti(c, w - 0.25, d - 0.25, 2.98, 5.25, 0.28)
			_attorno(c, Vector3.ZERO, w - 0.25, d - 0.25, func(k: int, q: float) -> void:
				for x: float in ([-3.0, 0.0, 3.0] if k % 2 == 0 else [-1.5, 1.5]):
					c.finestra(x, 3.65, 1.45, 1.05, q, (k + int(x)) % 3 != 1))
			c.tetto_timpani(w + 1.0, d + 1.0, 5.15, 3.3, 3.2, 0.45, 0.5, 0.95, K.ASSI)
			c.uscio(1.4, 0.36, 1.6, 2.05, d - 0.6, 4, 0.26)
			c.finestra(-2.2, 1.05, 2.2, 1.15, d - 0.6, true)
			c.torcia(3.2, 2.0, d - 0.6, 1.0)
			c.botte(Vector3(-4.35, 0.0, d - 0.15), 0.38, 0.95)
			_lame(c.qui(Vector3(-2.2, 0.0, d - 0.12)), 1.8, 0)
			c.qui()
			c.stendardo(-0.15, 5.0, 1.15, 3.0, d + 0.18, 1)
		_:
			c.scarpa(w - 0.7, d - 0.6, 0.0, 0.7, 0.2, K.SECCO, false, 1)
			c.corpo(w - 0.75, d - 0.65, 0.7, 2.3, K.CANNE, 0.7, 1.0)
			c.fascia(w - 0.73, d - 0.63, 2.3, w + 0.85, d + 0.9, 3.0, 0.0, 2.95, 3.0, K.CALCE)
			_spigoli_ritti(c, w - 0.75, d - 0.65, 0.6, 3.1, 0.28)
			var z := d - 0.65
			c.trave(Vector3(-w + 0.6, 2.3, z + 0.05), Vector3(w - 0.6, 2.3, z + 0.05), 0.20, 0.22)
			c.uscio(1.9, 0.10, 1.5, 2.1, z + 0.22, 3, 0.26)
			# la bottega aperta: gli scaffali dentro, l'imposta alzata
			c.quadretto(-3.5, 0.95, 0.1, 2.25, z + 0.03, K.SCAFFALE, Rect2(0, 0, 1.0, 0.68))
			for x in [-3.6, -1.7, 0.2]:
				c.trave(Vector3(x, 0.75, z + 0.06), Vector3(x, 2.4, z + 0.06), 0.16, 0.16)
			c.scatola(Vector3(-1.7, 0.86, z + 0.30), Vector3(4.0, 0.12, 0.6), K.TRAVE, "")
			c.quadro(Vector3(-3.7, 2.42, z + 0.08), Vector3(0.3, 2.42, z + 0.08), Vector3(0.3, 2.62, z + 1.05), Vector3(-3.7, 2.62, z + 1.05), K.RITTE)
			c.quadro(Vector3(0.3, 2.38, z + 0.08), Vector3(-3.7, 2.38, z + 0.08), Vector3(-3.7, 2.58, z + 1.05), Vector3(0.3, 2.58, z + 1.05), K.RITTE)
			c.tetto(w + 0.85, d + 0.9, 2.95, 3.0, 3.0, 0.45, K.TEGOLE, 0.8)
			for k in 7:
				_mazzo(c, Vector3(-3.4 + k * 0.58, 2.55, z + 0.72), 0.55 + 0.12 * (k % 3))
			c.lanterna_carta(Vector3(3.2, 2.85, z + 0.75), ROSSA, 1.2)
			c.lumi.append([c._t * Vector3(0.6, 1.9, z + 1.5), 2.6, 8.5, Color(1.0, 0.66, 0.38)])
			for k in 3:
				c.prisma(Vector3(-3.2 + k * 0.62, 0, z + 0.30), 0.10, 0.17, 0.92, 1.10, [K.BRONZO, K.PIETRA, K.TENDONE][k], 7, 0.0, K.FERRO)
			c.cassa(Vector3(-4.2, 0.0, d - 0.1), Vector3(0.7, 0.6, 0.6), 0.1)


## Un mazzo d'erbe a testa in giù.
func _mazzo(c: Cantiere, p: Vector3, h: float) -> void:
	c.palo(p, p - Vector3(0, h * 0.3, 0), 0.02, 0.035, K.CORDA, 4)
	c.fronda(p - Vector3(0, h * 0.18, 0), h * 0.9, p.x * 3.0, 0.0)


# ------------------------------------------------------------------ la piazza e i banchi
## La lastra dell'artigliata: chi ha fondato la Rocca l'ha drizzata dov'era caduta la Bestia.
func _piazza(c: Cantiere) -> void:
	c.prisma(Vector3.ZERO, 1.28, 1.16, 0.0, 0.32, K.PIETRA, 10, 0.0, K.LASTRE)
	c.prisma(Vector3.ZERO, 0.98, 0.90, 0.32, 0.60, K.PIETRA, 10, 0.0, K.LASTRE)
	c.qui(Vector3(0, 0.55, 0), 0.0, Vector3(-0.05, 0, 0.035))
	var w := 0.86
	var h := 5.6
	for lato in 2:
		var t := c._t
		c._t = t * Transform3D(Basis(Vector3.UP, 0.0 if lato == 0 else PI), Vector3.ZERO)
		c.quadretto(-w, 0.0, w, 3.44, 0.32, K.GRAFFI)
		c.quadretto(-w, 3.44, w, h - 0.6, 0.32, K.SECCO, Rect2(0.1, 0.1, 0.43, 0.39))
		c.quadro(Vector3(-w * 0.35, h, 0.10), Vector3(w * 0.75, h - 0.18, 0.10), Vector3(w, h - 0.6, 0.32), Vector3(-w, h - 0.6, 0.32), K.PIETRA)
		c._t = t
	for s in [-1.0, 1.0]:
		c.quadro(Vector3(s * w, h - 0.6, 0.32 * s), Vector3(s * w, h - 0.6, -0.32 * s), Vector3(s * w, 0, -0.32 * s), Vector3(s * w, 0, 0.32 * s), K.SECCO)
	# la fune coi segni di carta, quella dei luoghi che non si toccano
	var giro := []
	for k in 13:
		var a := TAU * k / 12.0
		giro.append(Vector3(sin(a) * 0.98, 3.75 + 0.04 * sin(k * 2.0), cos(a) * 0.50))
	for k in 12:
		c.palo(giro[k], giro[k + 1], 0.085, 0.085, K.CORDA, 6)
	for k in 5:
		c.carta(Vector3(-0.64 + k * 0.32, 3.68, 0.52), 0.18, 0.74, k)
	c.qui()
	for k in 9:
		var a := TAU * (k + 0.5) / 9.0
		c.candela(Vector3(sin(a) * 1.05, 0.32, cos(a) * 1.05), 0.16 + 0.07 * (k % 3))
	for k in 3:
		c.teschio(_ossa.teschio_rado, Vector3(-0.55 + k * 0.55, 0.78, 0.60), (k - 1) * 0.3, 1.0)
	c.lumi.append([c._t * Vector3(0, 1.9, 2.0), 2.8, 9.0, Color(1.0, 0.64, 0.36)])


func _banco(c: Cantiere, ruolo: String) -> void:
	for x in [-1.95, 1.95]:
		c.palo(Vector3(x, 0, 0.72), Vector3(x, 2.95, 0.72), 0.075, 0.065, K.CANNE, 6, 1)
		c.palo(Vector3(x, 0, -0.70), Vector3(x, 3.39, -0.70), 0.075, 0.065, K.CANNE, 6, 3)
		c.trave(Vector3(x, 3.36, -0.85), Vector3(x, 2.90, 0.95), 0.09, 0.10)
	c.trave(Vector3(-2.15, 2.94, 0.72), Vector3(2.15, 2.94, 0.72), 0.10, 0.12)
	c.trave(Vector3(-2.15, 3.38, -0.70), Vector3(2.15, 3.38, -0.70), 0.10, 0.12)
	# il telo, coi rattoppi, che si muove sull'orlo (alto: con le figure di due metri e venti e la visuale dall'alto, un orlo sotto i due metri e mezzo copre la testa di chi vende)
	for i in 6:
		var x0 := lerpf(-2.2, 2.2, i / 6.0)
		var x1 := lerpf(-2.2, 2.2, (i + 1) / 6.0)
		var u0 := i / 6.0
		var u1 := (i + 1) / 6.0
		c.quadro(Vector3(x0, 3.50, -1.0), Vector3(x1, 3.50, -1.0), Vector3(x1, 2.98, 1.05), Vector3(x0, 2.98, 1.05), K.TENDONE, PackedVector2Array([Vector2(u0, 0), Vector2(u1, 0), Vector2(u1, 0.55), Vector2(u0, 0.55)]))
		c.quadro(Vector3(x1, 3.47, -1.0), Vector3(x0, 3.47, -1.0), Vector3(x0, 2.95, 1.05), Vector3(x1, 2.95, 1.05), K.TENDONE, PackedVector2Array([Vector2(u1, 0), Vector2(u0, 0), Vector2(u0, 0.55), Vector2(u1, 0.55)]))
		c.ombra(0.6, 0.6, 0.7, 0.7)
		var orlo := 0.30 + 0.09 * (i % 2)
		c.quadro(Vector3(x0, 2.98, 1.06), Vector3(x1, 2.98, 1.06), Vector3(x1, 2.98 - orlo, 1.08), Vector3(x0, 2.98 - orlo, 1.08), K.TENDONE, PackedVector2Array([Vector2(u0, 0.55), Vector2(u1, 0.55), Vector2(u1, 0.64), Vector2(u0, 0.64)]))
		c.appeso(0.0, 0.0, 0.4, 0.4)
	# il banco
	c.scatola(Vector3(0, 0.45, 0.42), Vector3(4.0, 0.9, 0.62), K.RITTE, "s", Vector2.ZERO, K.TRAVE)
	c.scatola(Vector3(0, 0.95, 0.42), Vector3(4.15, 0.10, 0.76), K.TRAVE, "")
	for s in [-1.0, 1.0]:                                    # le lanterne stanno fuori dai pali, su un braccio: appese davanti al banco coprivano la faccia di chi vende
		c.trave(Vector3(s * 1.95, 2.70, 0.72), Vector3(s * 2.52, 2.76, 0.80), 0.045, 0.045, K.FERRO)
		c.trave(Vector3(s * 1.95, 2.36, 0.72), Vector3(s * 2.32, 2.74, 0.77), 0.032, 0.032, K.FERRO)
		c.lanterna_carta(Vector3(s * 2.47, 2.75, 0.79), ROSSA, 0.95)
	c.lumi.append([c._t * Vector3(0, 2.0, 1.5), 2.3, 7.5, Color(1.0, 0.62, 0.38)])
	if ruolo == "armi":
		for k in 4:
			var x := -1.55 + k * 0.62
			c.trave(Vector3(x, 1.03, 0.62), Vector3(x + 0.24, 1.03, 0.20), 0.075, 0.03, K.PIETRA)
			c.palo(Vector3(x + 0.24, 1.03, 0.20), Vector3(x + 0.32, 1.03, 0.06), 0.028, 0.028, K.TENDONE, 5)
		c.prisma(Vector3(1.35, 0, 0.40), 0.26, 0.20, 1.0, 1.30, K.FERRO, 8, 0.0, K.FERRO)
		c.prisma(Vector3(1.35, 0, 0.40), 0.34, 0.22, 0.98, 1.06, K.FERRO, 8)
		for x in [-1.2, 0.0, 1.2]:
			c.trave(Vector3(x, 3.30, -0.62), Vector3(x + 0.05, 2.10, -0.62), 0.09, 0.03, K.PIETRA)
			c.trave(Vector3(x - 0.14, 2.97, -0.62), Vector3(x + 0.16, 2.97, -0.62), 0.05, 0.05, K.FERRO)
	else:
		for k in 5:
			c.prisma(Vector3(-1.6 + k * 0.52, 0, 0.42), 0.11, 0.16 - 0.02 * (k % 2), 1.0, 1.22 + 0.08 * (k % 3), [K.BRONZO, K.TENDONE, K.MATTONE, K.PIETRA, K.BRONZO][k], 7, 0.0, K.FERRO)
		c.teschio(_ossa.teschio_rado, Vector3(1.35, 1.22, 0.42), -0.3, 1.0)
		for k in 6:
			_mazzo(c, Vector3(-1.6 + k * 0.64, 3.29, -0.62), 0.6 + 0.1 * (k % 2))


## Tre canne legate e un cesto di brace.
func _lampione(c: Cantiere, quale: int) -> void:
	for k in 3:
		var a := TAU * k / 3.0 + quale * 0.7
		var via := Vector3(sin(a), 0, cos(a))
		c.palo(via * 0.62, via * -0.20 + Vector3(0, 2.75, 0), 0.055, 0.045, K.CANNE, 5, (quale + k * 3) % 8)
	c.palo(Vector3(0, 1.92, 0), Vector3(0, 2.14, 0), 0.10, 0.10, K.CORDA, 6)
	c.cesto(Vector3(0, 2.18, 0), 0.72, 0.9, 10.0)


# ------------------------------------------------------------------ altarino, campana, albero
func _elemento(c: Cantiere, tipo: String) -> void:
	match tipo:
		"altarino":
			c.scatola(Vector3(0, 0.14, 0), Vector3(2.4, 0.28, 2.0), K.PIETRA, "s", Vector2.ZERO, K.LASTRE)
			c.scatola(Vector3(0, 0.40, -0.15), Vector3(1.8, 0.26, 1.4), K.PIETRA, "s", Vector2.ZERO, K.LASTRE)
			c.scatola(Vector3(0, 0.86, -0.35), Vector3(1.4, 0.68, 0.8), K.TESCHI, "s", Vector2(0.3, 0.6), K.PIETRA)
			for s in [-1.0, 1.0]:
				c.trave(Vector3(s * 0.62, 1.2, -0.05), Vector3(s * 0.62, 2.35, -0.05), 0.12, 0.12)
				c.scatola(Vector3(s * 0.62, 1.75, -0.40), Vector3(0.10, 1.15, 0.62), K.ASSI)
			c.quadretto(-0.6, 1.2, 0.6, 2.35, -0.66, K.TIGRE)
			c.scatola(Vector3(0, 1.78, -0.74), Vector3(1.34, 1.2, 0.12), K.ASSI)
			c.qui(Vector3(0, 0, -0.32)).tettuccio(1.05, 0.95, 2.34, 0.62, 0.42)
			c.qui()
			for k in 6:
				c.candela(Vector3(-0.75 + k * 0.30, 0.53 if k % 2 == 0 else 0.28, 0.38 + 0.36 * (k % 2)), 0.14 + 0.05 * (k % 3))
			c.teschio(_ossa.teschio_rado, Vector3(0, 1.38, -0.12), 0.0, 0.95)
			for k in 3:
				c.carta(Vector3(-0.42 + k * 0.42, 2.26, 0.06), 0.16, 0.5, k + 2)
			c.lumi.append([c._t * Vector3(0, 1.6, 1.3), 2.0, 6.5, Color(1.0, 0.62, 0.34)])
		"campana":
			c.scatola(Vector3(0, 0.10, 0), Vector3(3.1, 0.20, 3.1), K.PIETRA, "s", Vector2.ZERO, K.LASTRE)
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					c.palo(Vector3(sx * 1.40, 0.2, sz * 1.40), Vector3(sx * 1.10, 4.5, sz * 1.10), 0.17, 0.14, K.TRAVE, 8)
			for y in [3.95, 4.42]:
				for s in [-1.0, 1.0]:
					c.trave(Vector3(-1.5, y, s * 1.12), Vector3(1.5, y, s * 1.12), 0.18, 0.22)
					c.trave(Vector3(s * 1.12, y, -1.5), Vector3(s * 1.12, y, 1.5), 0.18, 0.22)
			c.trave(Vector3(-1.3, 4.40, 0), Vector3(1.3, 4.40, 0), 0.24, 0.28)
			c.tetto(2.5, 2.5, 4.55, 1.9, 0.5, 0.42, K.TEGOLE, 0.62)
			# la campana: bronzo verde, il labbro largo, le borchie; la corda pende dalla bocca
			var prof := [[2.62, 0.74], [2.74, 0.72], [2.95, 0.64], [3.45, 0.60], [3.78, 0.54], [3.96, 0.34], [4.02, 0.10]]
			for j in prof.size() - 1:
				c.prisma(Vector3.ZERO, prof[j][1], prof[j + 1][1], prof[j][0], prof[j + 1][0], K.BRONZO, 12, 3.0)
			c.prisma(Vector3.ZERO, 0.0, 0.70, 3.2, 2.63, K.FERRO, 12)
			c.prisma(Vector3.ZERO, 0.655, 0.655, 3.06, 3.14, K.FERRO, 12)
			c.palo(Vector3(-0.18, 4.0, 0), Vector3(-0.10, 4.30, 0), 0.05, 0.05, K.FERRO, 5)
			c.palo(Vector3(0.18, 4.0, 0), Vector3(0.10, 4.30, 0), 0.05, 0.05, K.FERRO, 5)
			for s in [-1.0, 1.0]:
				c.lanterna_carta(Vector3(s * 1.12, 3.80, 1.25), ROSSA, 0.9)
			c.lumi.append([c._t * Vector3(0, 3.0, 2.2), 2.3, 7.5, Color(1.0, 0.60, 0.36)])
		"desideri":
			c.prisma(Vector3.ZERO, 1.32, 1.22, 0.0, 0.42, K.SECCO, 9, 0.0, K.TERRA)
			c.curva([Vector3(0, 0.2, 0), Vector3(0.18, 1.4, 0.05), Vector3(-0.12, 2.7, -0.05), Vector3(0.22, 4.1, 0.10), Vector3(0.05, 5.6, 0.0)], [0.46, 0.33, 0.28, 0.20, 0.03], K.CORTECCIA, 8, 3)
			var rami := [[1.9, 0.2, 2.3, 1.5], [2.5, 2.5, 2.4, 1.3], [2.9, 4.3, 2.2, 1.5], [3.4, 1.2, 1.9, 1.3], [3.8, 3.4, 1.8, 1.2], [4.3, 5.4, 1.5, 1.0]]
			for r: Array in rami:
				var via := Vector3(sin(r[1]), 0, cos(r[1]))
				var p := Vector3(0, r[0], 0)
				var q := p + via * float(r[2]) + Vector3(0, r[3], 0)
				c.curva([p, p + via * float(r[2]) * 0.45 + Vector3(0, float(r[3]) * 0.25, 0), q], [0.17, 0.10, 0.015], K.CORTECCIA, 6, 3)
				c.curva([p.lerp(q, 0.55), p.lerp(q, 0.7) + via.cross(Vector3.UP) * 0.5, p.lerp(q, 0.9) + via.cross(Vector3.UP) * 0.9 + Vector3(0, 0.5, 0)], [0.07, 0.045, 0.01], K.CORTECCIA, 5, 2)
				for k in 4:
					var d := p.lerp(q, 0.42 + 0.15 * k) - Vector3(0, 0.10 + 0.12 * (1 - absi(k - 1)), 0)
					c.palo(d + Vector3(0, 0.12, 0), d, 0.012, 0.012, K.CORDA, 4)
					var g := c._t
					c._t = g * Transform3D(Basis(Vector3.UP, c.caso.randf() * TAU), d)
					c.carta(Vector3.ZERO, 0.17, 0.55 + 0.14 * (k % 3), k * 3 + int(r[0] * 5.0))
					c._t = g
			var giro := []
			for k in 11:
				giro.append(Vector3(0.13 + sin(TAU * k / 10.0) * 0.40, 1.45, 0.05 + cos(TAU * k / 10.0) * 0.40))
			for k in 10:
				c.palo(giro[k], giro[k + 1], 0.07, 0.07, K.CORDA, 6)
			for k in 7:
				var a := TAU * k / 7.0
				c.candela(Vector3(sin(a) * 1.02, 0.42, cos(a) * 1.02), 0.13 + 0.06 * (k % 3))
			c.lumi.append([c._t * Vector3(0, 1.6, 1.6), 2.1, 7.0, Color(1.0, 0.64, 0.36)])


# ------------------------------------------------------------------ le mura
## Pietra a secco fino a due metri e mezzo, sopra le assi con la fascia di calce e la loro tettoia; fuori i bambù appuntiti.
func _tratto(c: Cantiere, l: float, quale: int) -> void:
	var y := 2.55
	for lato in 2:
		var t := c._t
		c._t = t * Transform3D(Basis(Vector3.UP, PI * lato), Vector3.ZERO)
		var fuori := 0.55 if lato == 0 else 0.30
		c.quadro(Vector3(-l, y * 0.5, 0.85 + fuori * 0.28), Vector3(l, y * 0.5, 0.85 + fuori * 0.28), Vector3(l, 0, 0.85 + fuori), Vector3(-l, 0, 0.85 + fuori), K.SECCO)
		c.ombra(1.0, 1.0, 0.6, 0.6)
		c.quadro(Vector3(-l, y, 0.85), Vector3(l, y, 0.85), Vector3(l, y * 0.5, 0.85 + fuori * 0.28), Vector3(-l, y * 0.5, 0.85 + fuori * 0.28), K.SECCO)
		c.quadro(Vector3(-l, y, 0.0), Vector3(l, y, 0.0), Vector3(l, y, 0.86), Vector3(-l, y, 0.86), K.LASTRE)
		c.muro(-l, y, l, 3.75, 0.34, K.ASSI, 0.85, 1.0)
		c.muro(-l, 3.75, l, 4.45, 0.36, K.CALCE, 1.0, 0.5)
		c.trave(Vector3(-l, 3.75, 0.40), Vector3(l, 3.75, 0.40), 0.14, 0.16)
		c._t = t
	c.trave(Vector3(-l + 0.1, y, 0.44), Vector3(-l + 0.1, 4.4, 0.44), 0.24, 0.22)
	c.trave(Vector3(-l + 0.1, y, -1.0), Vector3(-l + 0.1, 4.1, -0.42), 0.18, 0.18)
	c.tettuccio(l, 1.05, 4.38, 0.72)
	match quale % 4:
		0:
			for k in 6:
				var x := lerpf(-l * 0.85, l * 0.85, k / 5.0) + c.caso.randf_range(-0.12, 0.12)
				var p := Vector3(x, 0.0, 1.45)
				var q := Vector3(x + c.caso.randf_range(-0.25, 0.25), 2.3 + c.caso.randf_range(-0.3, 0.4), 2.15)
				c.palo(p, q, 0.065, 0.058, K.CANNE, 5, (k * 3 + quale) % 8)
				c.palo(q, q + (q - p).normalized() * 0.42, 0.058, 0.004, K.OSSO, 5)
		1:
			c.finestra(0.0, 2.95, 0.9, 0.55, 0.36, false)
		2:
			c.stendardo(0.0, 4.15, 1.3, 2.6, 1.10, quale % 3)
			c.trave(Vector3(0, 4.22, 0.3), Vector3(0, 4.22, 1.14), 0.10, 0.10)


func _torre(c: Cantiere, alta: float, quale: int) -> void:
	var y := alta - 3.7
	c.scarpa(1.62, 1.62, 0.0, y, 0.55)
	c.scatola(Vector3(0, y + 0.10, 0), Vector3(3.6, 0.24, 3.6), K.PIETRA, "")
	_attorno(c, Vector3.ZERO, 1.62, 1.62, func(_k: int, z: float) -> void:
		for x: float in [-1.6, -0.55, 0.55, 1.6]:
			c.trave(Vector3(x, y + 0.34, z - 0.5), Vector3(x, y + 0.34, z + 0.62), 0.20, 0.24))
	c.scatola(Vector3(0, y + 0.50, 0), Vector3(4.2, 0.12, 4.2), K.TRAVE, "")
	c.corpo(1.98, 1.98, y + 0.55, y + 2.1, K.ASSI, 0.9, 1.0)
	c.fascia(2.0, 2.0, y + 2.1, 3.05, 3.05, 0.55, 0.0, y + 2.65, 2.0, K.CALCE)
	_spigoli_ritti(c, 1.98, 1.98, y + 0.5, y + 2.8, 0.26)
	_attorno(c, Vector3.ZERO, 1.98, 1.98, func(k: int, z: float) -> void:
		c.trave(Vector3(-2.05, y + 2.1, z + 0.05), Vector3(2.05, y + 2.1, z + 0.05), 0.16, 0.18)
		c.finestra(0.0, y + 0.95, 1.5, 0.85, z, k % 2 == 0))
	c.tetto(3.05, 3.05, y + 2.65, 2.0, 0.55, 0.42, K.TEGOLE, 0.72)
	for lato in 2:
		c.qui(Vector3.ZERO, PI * lato)
		c.stendardo(0.0, y - 0.05, 1.35, 3.1, 2.12, (quale + lato) % 2)
	c.qui()


## La porta grande: due pilastri di travi, la casa di guardia di traverso, e davanti il teschio della Bestia. Le altre due sono una trave sola con la sua tettoia.
func _porta(c: Cantiere, l: float, quale: int) -> void:
	var x := l + 1.0
	for s in [-1.0, 1.0]:
		for z in [-0.95, 0.95]:
			c.trave(Vector3(s * x, 0, z), Vector3(s * x, 5.2, z), 0.62, 0.62)
			c.scatola(Vector3(s * x, 0.35, z), Vector3(0.80, 0.70, 0.80), K.FERRO)
			c.trave(Vector3(s * x, 3.6, z), Vector3(s * (x - 1.5), 5.0, z), 0.34, 0.34)
		c.trave(Vector3(s * x, 4.2, -1.3), Vector3(s * x, 4.2, 1.3), 0.30, 0.36)
		c.quadretto(s * x - 0.31, 2.6, s * x + 0.31, 3.22, 1.29, K.TIGRE)
		c.prisma(Vector3(s * (x + 0.75), 0, 2.0), 0.46, 0.38, 0.0, 1.9, K.SECCO, 6, 0.0, K.PIETRA)
		c.cesto(Vector3(s * (x + 0.75), 1.88, 2.0), 0.95, 1.0, 12.0)
	c.grande = true
	for z in [-0.95, 0.95]:
		c.trave(Vector3(-x - 0.9, 5.30, z), Vector3(x + 0.9, 5.30, z), 0.56, 0.72)
	c.grande = false
	if quale > 0:
		c.grande = true
		for k in 9:
			var q := lerpf(-x, x, k / 8.0)
			c.trave(Vector3(q, 5.78, -1.5), Vector3(q, 5.78, 1.5), 0.24, 0.26)
		c.grande = false
		c.tettuccio(x + 1.4, 1.9, 6.0, 1.25, 0.95)
		for lato in 2:
			c.qui(Vector3.ZERO, PI * lato)
			c.scatola(Vector3(0, 5.35, 1.40), Vector3(1.9, 1.9, 0.30), K.PIETRA, "")
			c.quadretto(-0.92, 4.43, 0.92, 6.27, 1.57, K.TIGRE)
			for s in [-1.0, 1.0]:
				c.curva([Vector3(s * 0.8, 6.0, 1.45), Vector3(s * 1.7, 6.35, 1.75), Vector3(s * 2.2, 7.2, 2.1), Vector3(s * 2.1, 8.0, 2.2)], [0.24, 0.20, 0.13, 0.015], K.OSSO, 7, 3)
				c.stendardo(s * 4.2, 4.95, 1.4, 2.1, 1.35, 0 if s < 0.0 else 1)
		c.qui()
		return
	# il soffitto del passaggio, la saracinesca alzata, la stanza di guardia
	c.grande = true
	c.quadro(Vector3(x, 5.66, -1.5), Vector3(-x, 5.66, -1.5), Vector3(-x, 5.66, 1.5), Vector3(x, 5.66, 1.5), K.ASSI)
	for k in 13:
		var q := lerpf(-x + 0.6, x - 0.6, k / 12.0)
		c.trave(Vector3(q, 5.6, 0.0), Vector3(q, 4.45, 0.0), 0.12, 0.12, K.FERRO)
		c.palo(Vector3(q, 4.45, 0), Vector3(q, 4.10, 0), 0.10, 0.004, K.FERRO, 4)
	c.trave(Vector3(-x + 0.3, 4.75, 0), Vector3(x - 0.3, 4.75, 0), 0.10, 0.16, K.FERRO)
	c.grande = false
	c.corpo(x + 0.75, 1.55, 5.66, 7.75, K.ASSI, 0.9, 1.0)
	c.fascia(x + 0.77, 1.57, 7.75, x + 2.3, 3.4, x - 0.9, 0.0, 8.55, 3.2, K.CALCE, 0.42)
	_spigoli_ritti(c, x + 0.75, 1.55, 5.6, 8.7, 0.34)
	for lato in 2:
		c.qui(Vector3.ZERO, PI * lato)
		c.trave(Vector3(-x - 0.8, 7.75, 1.60), Vector3(x + 0.8, 7.75, 1.60), 0.20, 0.24)
		for q in [-6.6, -4.4, 4.4, 6.6]:
			c.finestra(q, 6.25, 1.35, 1.05, 1.55)
		for s in [-1.0, 1.0]:
			c.stendardo(s * 5.5, 5.55, 1.35, 1.35, 1.72, 0 if s < 0.0 else 1, false)
	c.qui()
	c.tetto_timpani(x + 2.3, 3.4, 8.55, 3.2, x - 0.9, 0.42, 0.75, 1.25)
	# il teschio, più largo di una casa; nelle orbite c'è chi tiene acceso il fuoco
	var t := Transform3D(Basis(Vector3.RIGHT, 0.34) * Basis.from_scale(Vector3.ONE * 8.8), Vector3(0, 8.1, 4.1))
	c.scolpito(_bestia.cranio, t, K.OSSO, 4.0, 0.06)
	for s in [-1.0, 1.0]:
		c.fiamma(t * Vector3(s * 0.176, 0.000, 0.190), 1.15, 0.0)
		c.catena(Vector3(s * 5.0, 8.4, 1.7), t * Vector3(s * 0.36, 0.02, 0.02), 0.34)
		c.curva([t * Vector3(s * 0.37, -0.02, 0.00), Vector3(s * 4.7, 6.2, 2.8), Vector3(s * 5.8, 5.55, 1.4)], [0.11, 0.11, 0.11], K.CORDA, 6, 3)
	c.lumi.append([c._t * Vector3(0, 6.6, 9.2), 3.4, 12.0, Color(1.0, 0.60, 0.32)])
	# la fune coi segni, tesa sotto i canini
	var fila := c.corda(Vector3(-x + 0.4, 5.0, 1.7), Vector3(x - 0.4, 5.0, 1.7), 0.35, 0.11, K.CORDA, 10)
	for k in range(1, 10):
		c.carta((fila[k] as Vector3) - Vector3(0, 0.08, 0), 0.26, 0.80 + 0.14 * (k % 2), k)
	# il collo, dietro: le prime vertebre escono dal muro
	for k in 3:
		c.scolpito(_bestia.vertebra, Transform3D(Basis(Vector3.UP, PI) * Basis.from_scale(Vector3.ONE * 2.9), Vector3(0, 9.0 + 0.05 * k, -2.6 - k * 1.0)), K.OSSO, 2.2, 0.2)


# ------------------------------------------------------------------ sopra la strada del mercato
## La carcassa: cinque paia di costole, i piedi dietro i banchi, e la spina a nove metri. Le lanterne del mercato pendono da lì.
func _mercato(c: Cantiere) -> void:
	c.grande = true
	var alto := 9.1
	for k in 25:
		if k in [9, 17]:                                      # due mancano: ci passa una catena
			c.catena(Vector3(0, alto, 34.6 - k + 0.6), Vector3(0, alto, 34.6 - k - 0.6), 0.3, 0.12)
			continue
		var p := Vector3(0, alto + 0.35 * sin(k * 0.22), 34.6 - k)
		c.scolpito(_bestia.vertebra, Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, 0.06 * sin(k * 1.7)) * Basis.from_scale(Vector3.ONE * 2.9), p), K.OSSO, 2.2, 0.2)
	var dove := [31.8, 27.6, 22.8, 18.0, 13.2]
	for k in 5:
		for s in [-1.0, 1.0]:
			var z: float = dove[k]
			var m: float = [0.92, 1.0, 1.02, 0.96, 0.84][k]
			if k == 3 and s > 0.0:                            # una è spezzata: il moncone in alto, l'altra metà legata al suo posto
				c.curva([Vector3(0.5, alto + 0.1, z), Vector3(4.6, 9.0, z - 0.2), Vector3(7.9, 7.9, z - 0.3)], [0.26, 0.34, 0.24], K.OSSO, 7, 4)
				c.curva([Vector3(10.9, 0.0, z), Vector3(12.0, 2.6, z), Vector3(11.7, 5.2, z + 0.1), Vector3(10.6, 6.7, z + 0.2)], [0.20, 0.27, 0.32, 0.22], K.OSSO, 7, 3)
				c.catena(Vector3(10.5, 6.6, z + 0.2), Vector3(8.0, 7.85, z - 0.3), 0.3, 0.1)
				continue
			c.curva([Vector3(s * 10.9, 0.0, z), Vector3(s * 12.1 * m, 2.7, z + 0.1), Vector3(s * 11.9 * m, 5.4, z + 0.1), Vector3(s * 9.6 * m, 7.7, z), Vector3(s * 5.2 * m, 9.05, z - 0.1), Vector3(s * 0.5, alto + 0.1, z)],
					[0.16, 0.25, 0.32, 0.36, 0.34, 0.24], K.OSSO, 7, 3)
	c.grande = false
	# le lanterne, su due file, e le corde coi segni da una costola all'altra
	for k in 4:
		var z0: float = dove[k]
		var z1: float = dove[k + 1]
		for s in [-1.0, 1.0]:
			var a := Vector3(s * 7.0, 8.0, z0)
			var b := Vector3(s * 7.0, 8.0, z1)
			var fila := c.corda(a, b, 0.75, 0.035, K.CORDA, 6)
			for j in [1, 3, 5]:
				var p: Vector3 = fila[j]
				var giu: float = 0.5 + 0.35 * ((j + k) % 3)
				c.palo(p, p - Vector3(0, giu, 0), 0.014, 0.014, K.CORDA, 4)
				c.lanterna_carta(p - Vector3(0, giu, 0), ROSSA if (j + k) % 3 else Color(1.0, 0.72, 0.34), 1.45)
		var t := c.corda(Vector3(-7.0, 7.27, (z0 + z1) * 0.5), Vector3(7.0, 7.27, (z0 + z1) * 0.5), 0.55, 0.04, K.CORDA, 9)
		for j in range(1, 9):
			c.carta((t[j] as Vector3) - Vector3(0, 0.03, 0), 0.24, 0.75 + 0.18 * (j % 2), j + k)
	for z in [29.0, 20.4, 13.6]:
		c.lumi.append([Vector3(0, 5.4, z), 3.0, 13.0, Color(1.0, 0.52, 0.30)])


# ------------------------------------------------------------------ contro le mura, e fra le case
func _vita(c: Cantiere) -> void:
	var k := 0
	for a in [0.5, -0.5, 1.0, -1.0, 2.05, -2.05, 2.7, -2.7, 2.85, -2.85]:
		c.qui(Vector3(sin(a), 0, cos(a)) * 38.55, a + PI)
		match k % 4:
			0:
				c.cassa(Vector3(-0.6, 0, 0), Vector3(0.95, 0.75, 0.75), 0.15)
				c.cassa(Vector3(-0.5, 0.77, 0), Vector3(0.7, 0.55, 0.6), -0.3)
				c.botte(Vector3(0.55, 0, 0.05), 0.42, 1.0)
			1:
				c.legna(0.0, 2.2, 1.35, -0.55, 0.75)
			2:
				_lame(c, 2.0, 6)
				c.qui()
			_:
				c.botte(Vector3(-0.5, 0.42, -0.4), 0.42, 0.95, true)
				c.botte(Vector3(0.45, 0.42, -0.4), 0.42, 0.95, true)
				c.botte(Vector3(0.0, 1.15, -0.4), 0.42, 0.95, true)
		k += 1
	c.qui()
	# il bambù: a macchie dentro, contro le mura, e un bosco fuori che le passa
	var angoli := [0.36, -0.36, 0.86, -0.86, 1.2, -1.2, 1.85, -1.85, 2.25, -2.25, 2.55, -2.55, 3.0, -3.0]
	for i in angoli.size():
		var a: float = angoli[i]
		c.bambu(Vector3(sin(a), 0, cos(a)) * 38.5, 4, 6.6, 0.55)
		if i % 2 == 0:
			c.bambu(Vector3(sin(a + 0.06), 0, cos(a + 0.06)) * 41.9, 5, 8.6, 0.7)
	# gli stendardi alti ai lati di chi entra
	for s in [-1.0, 1.0]:
		c.palo(Vector3(s * 10.5, 0, 36.6), Vector3(s * 10.5, 7.4, 36.6), 0.10, 0.07, K.CANNE, 6, 3)
		c.trave(Vector3(s * 10.6, 7.1, 36.6), Vector3(s * 8.9, 7.1, 36.6), 0.09, 0.09)
		c.qui(Vector3(s * 9.75, 0, 36.6), PI)
		c.stendardo(0.0, 7.0, 1.5, 4.4, 0.0, 0 if s < 0.0 else 1, false)
		c.qui()
	# le corde fra le gronde, con quello che i cacciatori ci appendono
	for z in [14.0, -11.0]:                                   # da un tetto all'altro, alte: più in basso passerebbero davanti agli occhi di chi gioca
		var fila := c.corda(Vector3(-21.2, 7.3, z), Vector3(21.2, 7.3, z), 1.2, 0.045, K.CORDA, 22)
		for j in range(3, 20):
			var p: Vector3 = fila[j]
			if j % 5 == 2 and absf(p.x) > 3.0:
				c.palo(p, p - Vector3(0, 0.4, 0), 0.012, 0.012, K.CORDA, 4)
				c.teschio(_ossa.teschio_rado, p - Vector3(0, 0.56, 0), PI * (0.0 if z < 0.0 else 1.0) + j, 1.25)
			else:
				c.carta(p, 0.20, 0.5 + 0.16 * (j % 3), j)


## Per terra: le lastre della strada e della piazza, coi margini mangiati.
func _strade(c: Cantiere) -> void:
	var y := 0.03
	var z := 41.0
	while z > -0.2:
		var w := 2.5 + c.caso.randf_range(-0.25, 0.25)
		_steso(c, [Vector3(-w, y, z - 2.0), Vector3(w, y, z - 2.0), Vector3(w + c.caso.randf_range(-0.2, 0.2), y, z), Vector3(-w - c.caso.randf_range(-0.2, 0.2), y, z)], K.LASTRE)
		z -= 2.0
	c.prisma(Vector3(0, 0, -7), 6.6, 6.5, 0.0, 0.045, K.PIETRA, 16)
	for k in 16:
		var a := TAU * (k - 0.5) / 16.0
		var b := TAU * (k + 0.5) / 16.0
		var o := Vector3(0, 0.045, -7)
		for g: Array in [[6.5, 5.9, K.PIETRA], [5.9, 3.0, K.LASTRE], [3.0, 1.0, K.CIOTTOLI]]:
			var da := Vector3(sin(a), 0, cos(a))
			var fa := Vector3(sin(b), 0, cos(b))
			_steso(c, [o + da * float(g[1]), o + fa * float(g[1]), o + fa * float(g[0]), o + da * float(g[0])], g[2])


## Un pezzo di selciato: il disegno è quello del villaggio visto da sopra, così le pietre passano da un pezzo all'altro. Due metri e settanta per disegno invece di quattro: lastre a misura di piede.
func _steso(c: Cantiere, p: Array, strato: int) -> void:
	c.quadro(p[0], p[1], p[2], p[3], strato, PackedVector2Array(p.map(func(q: Vector3) -> Vector2: return Vector2(q.x, q.z) / 2.7)))
