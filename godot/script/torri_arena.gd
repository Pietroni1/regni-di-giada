extends RefCounted
## Le quattro torri agli angoli dell'Arena del Loto, dietro i petali, coi mattoni dei villaggi (`Cantiere`). Le mette terra_lontana.gd (`_arena`). Prima erano le pagode dei villaggi vecchi, con le travi rosse
## di plastica e le lanterne a palla.
##
## Il piede è di massi, alto quanto le gradinate (dal campo si vede da lì in su); sopra due piani di assi laccate sotto tetti che si stringono, e in cima una stanza aperta col fuoco, più alta dei petali.
## Sui fianchi pendono teli rossi senza stemma, perché qui si combatte senza bandiere. Due catene per torre vanno ai petali vicini, come se fossero loro a tenerli aperti; dove il petalo è spezzato la
## catena penzola. Una torre è bruciata, accanto a un petalo caduto, e il suo fuoco non l'ha riacceso nessuno.

const K := preload("res://script/cantiere.gd")
const LONTANE := 92.0                                  # dal mezzo del campo
const BRUCIATA := 0                                    # quella a 45 gradi
const COTTO := Color(1.28, 0.70, 0.58)                 # le tegole: le stesse dei villaggi, di un rosso spento come quelle delle porte
const LACCA := Color(0.66, 0.56, 0.54)
const VERDERAME := Color(0.78, 0.70, 0.66)          # il rame delle campane, più bruno di quello dei villaggi: quassù la pioggia sa di fumo
const TELI := [K.DRAPPI_ARSI, K.DRAPPI_ARSI]


static func costruisci(radice: Node3D, spezzati: Array, suolo: Callable) -> void:
	var aperti: Array = []
	for q in 4:
		var g := deg_to_rad(q * 90.0 + 45.0)
		var d := Vector3(sin(g), 0, cos(g)) * LONTANE
		var c := Cantiere.new()
		c.casa = Transform3D(Basis(Vector3.UP, g + PI), Vector3(d.x, float(suolo.call(d.x, d.z)) - 0.2, d.z))
		c.caso.seed = 4180 + q
		c.stoffe = TELI
		c.qui()
		_piede(c)
		if q == BRUCIATA:
			_arsa(c)
		else:
			_piani(c)
		for s in [-1.0, 1.0]:
			_catena(c, q * 90.0 + 45.0 + s * 12.0, spezzati)
		aperti.append([c, 0.0, true])
	var st := Cantiere.new()
	st.caso.seed = 4190
	_bandiere(st)
	aperti.append([st, 0.0, true])
	Cantiere.ombra_unica(aperti, radice, Antico.villaggio(true), 0.0, 200.0)
	var fuochi: Array = []
	for a: Array in aperti:
		var c: Cantiere = a[0]
		fuochi.append_array(c.fuochi)
		for l: Array in c.lumi:
			var luce := Edifici.luce_notte(l[0], l[3], l[1], l[2], radice)
			luce.distance_fade_begin = 150.0
			luce.distance_fade_length = 40.0
		var mi := c.nodo(radice, Antico.villaggio(), a[1], a[2])
		mi.name = "torre"
	Cantiere.accendi(fuochi, radice)


## Lo stesso pezzo sui quattro fianchi: `fai` riceve il fianco (0 davanti, verso il campo).
static func _attorno(c: Cantiere, fai: Callable) -> void:
	for k in 4:
		c.qui(Vector3.ZERO, k * PI * 0.5)
		fai.call(k)
	c.qui()


static func _ritti(c: Cantiere, w: float, y0: float, y1: float, g: float, strato: int) -> void:
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			c.trave(Vector3(sx * w, y0, sz * w), Vector3(sx * w, y1, sz * w), g, g, strato)


## Un giro di tetto attorno a un piano (`w` alla gronda, `wi` in cima), di tegole rosse spente, con una campana per angolo.
static func _giro(c: Cantiere, w: float, wi: float, y: float, h: float, alza: float, campane := true) -> void:
	c.tinta = COTTO
	c.gonna(w, w, wi, wi, y, h, alza)
	c.tinta = Color.WHITE
	if not campane:
		return
	c.tinta = VERDERAME
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var p := Vector3(sx * (w - 0.12), y + alza - 0.34, sz * (w - 0.12))
			c.catena(p, p - Vector3(0, 0.36, 0), 0.18)
			c.prisma(p - Vector3(0, 0.98, 0), 0.30, 0.17, 0.0, 0.62, K.RAME, 8, 0.0, K.RAME, true)
	c.tinta = Color.WHITE


# ------------------------------------------------------------------ il piede
static func _piede(c: Cantiere) -> void:
	c.scarpa(3.3, 3.3, -2.0, 6.2, 1.55, K.SECCO, true, 4)
	c.scatola(Vector3(0, 6.33, 0), Vector3(7.3, 0.30, 7.3), K.PIETRA, "")
	c.scatola(Vector3(0, 6.02, 0), Vector3(6.95, 0.34, 6.95), K.PIETRA, "")
	# la porta, in un avancorpo: la scarpa è storta
	c.scatola(Vector3(0, 1.0, 4.35), Vector3(3.9, 5.2, 1.7), K.PIETRA, "sd")
	c.uscio(0.0, 0.10, 2.1, 2.5, 5.2, 4, 0.32)
	c.torcia(-1.66, 1.9, 5.2, 0.8)
	c.torcia(1.66, 1.9, 5.2, 0.8)
	c.tinta = COTTO
	c.qui(Vector3(0, 0, 4.75)).tettuccio(2.35, 1.15, 3.60, 0.80)
	c.tinta = Color.WHITE
	c.qui()
	# feritoie, e le armi di chi è passato di qui piantate fra i massi
	_attorno(c, func(k: int) -> void:
		if k > 0:
			c.scatola(Vector3(0, 3.1, 3.52), Vector3(0.62, 1.7, 0.5), K.PIETRA, "")
			c.quadretto(-0.12, 2.55, 0.12, 3.65, 3.78, K.FINESTRA_BUIA, Rect2(0.30, 0.30, 0.12, 0.40))
		for i in 3:
			var x := c.caso.randf_range(-2.9, 2.9)
			var y := c.caso.randf_range(1.6, 5.0)
			if absf(x) < 1.9 and (k == 0 or absf(x) < 0.7):
				continue
			var z := 3.3 + 1.55 * pow(1.0 - (y + 2.0) / 8.2, 1.8)
			var giu := Vector3(c.caso.randf_range(-0.35, 0.35), c.caso.randf_range(0.10, 0.55), 1.0).normalized()
			var da := Vector3(x, y, z - 0.25)
			c.trave(da, da + giu * 1.15, 0.045, 0.15, K.FERRO)
			c.trave(da + giu * 1.15 - Vector3(0.24, 0, 0), da + giu * 1.15 + Vector3(0.24, 0, 0), 0.07, 0.07, K.BRONZO)
			c.palo(da + giu * 1.15, da + giu * 1.58, 0.035, 0.035, K.CORDA, 5)
			if i == 0:                                   # una striscia di carta legata all'elsa, col nome
				c.carta(da + giu * 1.2 - Vector3(0, 0.03, 0), 0.20, 0.85, k * 3 + i))


# ------------------------------------------------------------------ i piani
static func _piani(c: Cantiere) -> void:
	# il primo: assi laccate, la grata al posto delle finestre, tre teli davanti
	c.tinta = LACCA
	c.corpo(3.0, 3.0, 6.45, 9.0, K.LACCA, 0.55, 0.9)
	c.tinta = Color.WHITE
	c.fascia(3.02, 3.02, 9.0, 4.95, 4.95, 2.5, 2.5, 9.55, 1.5, K.ASSI, 1.0, 0.30)
	_ritti(c, 3.0, 6.45, 10.0, 0.38, K.TRAVE)
	_attorno(c, func(k: int) -> void:
		c.trave(Vector3(-3.25, 9.02, 3.06), Vector3(3.25, 9.02, 3.06), 0.24, 0.28)
		c.trave(Vector3(-3.1, 6.62, 3.08), Vector3(3.1, 6.62, 3.08), 0.20, 0.24)
		if k == 0:
			for i in 3:
				c.stendardo((i - 1) * 2.0, 9.02, 1.55, [5.4, 6.3, 5.0][i], 3.95, i % 2)
			for x: float in [-3.0, -1.0, 1.0, 3.0]:
				c.trave(Vector3(x, 9.10, 3.1), Vector3(x, 9.10, 4.15), 0.14, 0.16)
		else:
			for x: float in [-1.45, 1.45]:
				c.finestra(x, 7.25, 1.35, 1.25, 3.0, (k + int(x > 0.0)) % 2 == 0))
	_giro(c, 4.95, 2.5, 9.55, 1.5, 0.80)
	# il secondo: assi scure e carta accesa
	c.corpo(2.4, 2.4, 10.6, 12.7, K.ASSI, 0.7, 0.9)
	c.fascia(2.42, 2.42, 12.7, 3.95, 3.95, 1.95, 1.95, 13.15, 1.2, K.ASSI, 1.0, 0.30)
	_ritti(c, 2.4, 10.6, 13.5, 0.32, K.TRAVE)
	_attorno(c, func(k: int) -> void:
		c.trave(Vector3(-2.6, 12.70, 2.45), Vector3(2.6, 12.70, 2.45), 0.22, 0.24)
		c.finestra(0.0, 11.35, 2.3, 1.05, 2.4, k != 2))
	_giro(c, 3.95, 1.95, 13.15, 1.2, 0.66)
	# in cima: la stanza del fuoco
	c.scatola(Vector3(0, 14.42, 0), Vector3(4.9, 0.20, 4.9), K.TRAVE, "")
	_ritti(c, 1.85, 14.5, 17.2, 0.30, K.TRAVE)
	_attorno(c, func(_k: int) -> void:
		for y: float in [14.92, 15.26]:
			c.trave(Vector3(-2.35, y, 2.25), Vector3(2.35, y, 2.25), 0.10, 0.12)
		for i in 5:
			c.trave(Vector3(-2.25 + i * 1.125, 14.5, 2.25), Vector3(-2.25 + i * 1.125, 15.42 if i % 4 == 0 else 15.26, 2.25), 0.12, 0.12)
		c.trave(Vector3(-2.1, 17.05, 1.9), Vector3(2.1, 17.05, 1.9), 0.22, 0.26)
		for s in [-1.0, 1.0]:                          # le saette sotto il tetto
			c.trave(Vector3(s * 1.78, 16.25, 1.88), Vector3(s * 1.05, 16.98, 1.88), 0.12, 0.14))
	c.cesto(Vector3(0, 14.52, 0), 1.25, 1.25, 30.0)
	_cuspide(c, 3.35, 17.15, 2.7, 0.85)


## Il tetto a punta, col bocciolo di bronzo infilato su un'asta.
static func _cuspide(c: Cantiere, w: float, y: float, h: float, alza: float) -> void:
	_giro(c, w, 0.16, y, h, alza)
	var p := Vector3(0, y + h, 0)
	c.tinta = VERDERAME
	c.prisma(p, 0.46, 0.34, -0.20, 0.16, K.RAME, 8, 0.0, K.RAME)
	c.prisma(p, 0.20, 0.52, 0.16, 0.52, K.RAME, 8, 0.0, -1, true)
	c.prisma(p, 0.52, 0.40, 0.52, 0.95, K.RAME, 8)
	c.prisma(p, 0.40, 0.05, 0.95, 1.55, K.RAME, 8)
	c.tinta = Color.WHITE
	c.palo(p + Vector3(0, 1.5, 0), p + Vector3(0, 3.1, 0), 0.05, 0.02, K.FERRO, 5)
	c.qui(p + Vector3(0.0, 0, 0))
	c.stendardo(0.55, 2.75, 1.0, 0.85, 0.02, 1, false)
	c.qui()


## Quella bruciata: il primo piano di tavole nere con un fianco aperto, del tetto restano i travicelli, del secondo quattro ritti.
static func _arsa(c: Cantiere) -> void:
	_attorno(c, func(k: int) -> void:
		if k == 1:                                     # di qui è entrato il fuoco: poche assi in piedi
			for i in 6:
				var x := -2.7 + i * 1.02
				c.trave(Vector3(x, 6.4, 3.0), Vector3(x + c.caso.randf_range(-0.2, 0.2), 6.9 + c.caso.randf_range(0.2, 2.0), 3.0), 0.42, 0.07, K.CARBONE)
		else:
			c.muro(-3.0, 6.45, 3.0, 9.0, 3.0, K.CARBONE, 0.9, 0.8)
			c.trave(Vector3(-3.25, 9.02, 3.06), Vector3(3.25, 9.02, 3.06), 0.24, 0.28, K.CARBONE)
			c.finestra(-1.4, 7.25, 1.35, 1.25, 3.0, false)
		for i in 8:                                    # i travicelli della gronda
			if c.caso.randf() < 0.30:
				continue
			var x := -3.6 + i * 1.03
			c.trave(Vector3(x * 0.72, 10.9, 2.5), Vector3(x, 10.9 - c.caso.randf_range(0.75, 1.0) * 1.6, 2.5 + c.caso.randf_range(0.7, 1.0) * 2.4), 0.15, 0.17, K.CARBONE))
	for p: Array in [[-1, -1, 10.9], [1, -1, 11.4], [-1, 1, 13.9], [1, 1, 10.7]]:
		c.trave(Vector3(p[0] * 3.0, 6.45, p[1] * 3.0), Vector3(p[0] * 2.96, p[2], p[1] * 2.97), 0.36, 0.36, K.CARBONE)
	c.scatola(Vector3(0, 10.7, -0.9), Vector3(5.2, 0.16, 3.2), K.CARBONE, "")
	for p: Array in [[-1.0, 1.0, 14.6, 0.2], [1.0, 1.0, 12.2, -0.5], [-1.0, -1.0, 16.4, 0.1], [1.0, -1.0, 15.2, 0.5]]:
		c.trave(Vector3(p[0] * 2.3, 10.6, p[1] * 2.3), Vector3(p[0] * 2.3 + p[3], p[2], p[1] * 2.3 - p[3] * 0.4), 0.30, 0.30, K.CARBONE)
	c.trave(Vector3(-2.3, 13.0, -2.3), Vector3(2.5, 13.4, -2.4), 0.24, 0.26, K.CARBONE)
	c.trave(Vector3(-2.2, 14.4, 2.2), Vector3(0.9, 10.9, 1.2), 0.26, 0.26, K.CARBONE)
	c.trave(Vector3(-2.3, 14.9, -2.2), Vector3(-2.2, 13.9, 2.2), 0.22, 0.24, K.CARBONE)
	# di tre teli ne resta uno, a brandelli
	c.trave(Vector3(-2.0, 9.10, 3.1), Vector3(-2.0, 9.10, 4.15), 0.14, 0.16, K.CARBONE)
	c.stendardo(-1.9, 9.02, 1.5, 3.1, 3.95, 1)
	# il braciere è venuto giù, e pende
	c.catena(Vector3(1.4, 10.6, 3.2), Vector3(1.9, 7.5, 4.3), 0.30)
	c.prisma(Vector3(1.9, 0, 4.35), 0.26, 0.66, 6.6, 7.4, K.FERRO, 7, 0.0, K.CARBONE, true)


# ------------------------------------------------------------------ catene e bandiere
## Dalla torre al rovescio del petalo che sta a `gradi`; se quel petalo è spezzato, la catena è caduta sul tetto.
static func _catena(c: Cantiere, gradi: float, spezzati: Array) -> void:
	var a := deg_to_rad(gradi)
	var la := c.casa.affine_inverse() * (Vector3(sin(a), 0, cos(a)) * 79.55 + Vector3(0, 12.0, 0))
	var s := signf(la.x)
	var di := Vector3(s * 2.55, 12.25, 2.55)
	c.scatola(di + Vector3(0, 0, -0.06), Vector3(0.5, 0.5, 0.42), K.FERRO, "")
	for g: float in spezzati:
		if absf(wrapf(g - gradi, -180.0, 180.0)) < 4.0:
			c.catena(di, Vector3(s * 3.7, 10.85, 3.7), 0.42)
			c.catena(Vector3(s * 3.7, 10.85, 3.7), Vector3(s * 5.15, 9.95, 5.1), 0.42)
			c.catena(Vector3(s * 5.15, 9.95, 5.1), Vector3(s * 5.3, 6.3, 5.25), 0.42)
			return
	c.catena(di, la, 0.52, 1.5)
	var verso := (la - di).normalized()
	c.trave(la - verso * 0.9, la + verso * 0.3, 0.34, 0.34, K.FERRO)


## Gli stendardi sull'ultimo gradone: la Tigre, la Fenice, il Drago, e ogni quattro un telo senza stemma, quello dell'Arena.
static func _bandiere(c: Cantiere) -> void:
	for k in 12:
		var g := deg_to_rad(30.0 * (k + 0.5))
		c.stoffe = [[K.STENDARDI, K.TELE], [K.DRAPPI, K.DRAPPI_ARSI], [K.BANDIERE, K.BANDIERE], TELI][k % 4]
		c.qui(Vector3(sin(g), 0, cos(g)) * 69.35 + Vector3(0, 3.84, 0), g + PI, Vector3(c.caso.randf_range(-0.05, 0.05), 0, c.caso.randf_range(-0.05, 0.05)))
		c.palo(Vector3.ZERO, Vector3(0, 7.2, 0), 0.10, 0.07, K.TRAVE, 6)
		c.prisma(Vector3.ZERO, 0.30, 0.20, 0.0, 0.34, K.FERRO, 7, 0.0, K.FERRO)
		c.prisma(Vector3.ZERO, 0.10, 0.015, 7.2, 7.95, K.FERRO, 4)
		c.stendardo(0.0, 6.75, 1.55, 4.9, 0.16, (k / 4) % 2)
	c.qui()
