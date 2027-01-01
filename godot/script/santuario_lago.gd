extends RefCounted
## L'isola del santuario sul Lago del Cielo Capovolto (lago.gd, `_isola`), coi mattoni dei villaggi (`Cantiere`). Prima c'erano la pagoda e la campana dei villaggi vecchi, con le finestre gialle e le lanterne
## a palla, una ciambella di plastica attorno al grande albero e sei ceri azzurri sull'altare.
##
## Qui le cose stanno a rovescio, o aspettano qualcuno. Nella sala aperta una ruota tiene avvolti cinque fili rossi, uno per dito: passano dove hanno segato una colonna, scavalcano un cavalletto sul cordolo ed
## entrano in acqua verso la mano di pietra (shared/incontri.js, `fili`). Gira da sola, a strappi, e si svolge: dall'altra parte qualcuno tira (lago.gd, `_process`). Alle travi pendono i calzari di chi è andato
## sull'acqua e non è tornato a riprenderli. La campana è appesa a testa in giù, piena fino all'orlo, e dentro c'è il cielo; del suo tetto resta metà. L'altare l'ha spaccato
## da sotto un braccio di pietra, che tiene sul palmo la conca della cenere: è lì che arriva la fiamma dei pellegrini (`fiamma`, `FUOCO`).
##
## I posti e gli ingombri sono quelli di MAPPE.lago.urti (shared/mappe.js): la sala 8,4 x 8,4 in (-15, 6), la campana un cerchio di 2,6 in (15, 4), l'albero di 3,4 in (0, 9), i leoni di 1,3 in (±5,5, -22).

const K := preload("res://script/cantiere.gd")
const FILO := Color(0.80, 0.125, 0.095)
const LACCA := Color(0.70, 0.60, 0.58)
const SASSO := Color(1.08, 1.0, 0.875)                 # la pietra di queste parti: la tinta di K.PIETRA è fredda, e accanto alle selci pareva ardesia
const TETTO := Color(0.80, 0.78, 0.74)
const VERDERAME := Color(0.74, 0.68, 0.63)
const AMBRA := Color(1.0, 0.60, 0.30)
const CALDO := Color(1.0, 0.76, 0.50)
const PIANO := 1.16                                    # il pavimento della sala
const MOZZO := Vector3(0.0, 2.98, 0.85)                # il mozzo della ruota, nella sala
const CAVALLETTO := Vector3(-15.6, 3.44, -0.70)        # dove i fili scavalcano il cordolo, sempre visto dalla sala
const ORLO := 26.7                                     # il cordolo
const LABBRO := 2.70                                   # la campana: fin dove arriva il labbro, e quanto è larga la bocca
const CONCA := 0.93
const FUOCO := 1.80                                    # dove brucia la fiamma nella conca sull'altare, da terra (ci arriva quella dei pellegrini: incontri.gd)
## I conci interi di K.PIETRA (senza le fughe): un blocco tagliato da uno di questi è una pietra sola, non un muretto.
const CONCI := [Rect2(0.05, 0.012, 0.25, 0.245), Rect2(0.342, 0.012, 0.318, 0.245), Rect2(0.695, 0.012, 0.295, 0.245), Rect2(0.290, 0.302, 0.375, 0.178), Rect2(0.706, 0.302, 0.285, 0.178),
	Rect2(0.010, 0.517, 0.340, 0.240), Rect2(0.390, 0.517, 0.288, 0.240), Rect2(0.722, 0.517, 0.248, 0.240), Rect2(0.122, 0.797, 0.216, 0.180), Rect2(0.380, 0.797, 0.224, 0.180)]


## Restituisce quello che si muove: la ruota e l'acqua della campana.
static func costruisci(radice: Node3D, passerelle: Array, suolo: Callable) -> Dictionary:
	var aperti: Array = []
	var apri := func(x: float, z: float, giro: float, seme: int, ombra := true, vista := 0.0) -> Cantiere:
		var c := Cantiere.new()
		c.casa = Transform3D(Basis(Vector3.UP, giro), Vector3(x, float(suolo.call(x, z)), z))
		c.caso.seed = seme
		c.muso = K.DRAGO
		c.qui()
		aperti.append([c, vista, ombra])
		return c
	var sala: Cantiere = apri.call(-15.0, 6.0, PI * 0.5, 94201)
	_sala(sala)
	_fili(sala)
	var bell: Cantiere = apri.call(15.0, 4.0, -PI * 0.5, 94202)
	_campana(bell)
	_albero(apri.call(0.0, 9.0, 0.0, 94203))
	_altare(apri.call(0.0, 2.6, PI, 94204))
	var terra: Cantiere = apri.call(0.0, 0.0, 0.0, 94205)
	_via(terra)
	_orlo(terra, passerelle, suolo)
	for sx: float in [-1.0, 1.0]:                             # i piedistalli dei leoni (le statue le mette lago.gd)
		_concio(terra, Vector3(sx * 5.5, 0.25, -22.0), Vector3(2.15, 0.62, 2.85), sx * 0.03)
		_concio(terra, Vector3(sx * 5.5, 0.96, -22.0), Vector3(1.72, 0.90, 2.42), -sx * 0.02)
		_concio(terra, Vector3(sx * 5.5, 1.47, -22.0), Vector3(1.98, 0.20, 2.64))
	# il braccio che ha spaccato l'altare: una delle colonne del Tempio dei Giuramenti (luogo_tempio.glb), la mano aperta che non regge più niente
	preload("res://script/luogo_tempio.gd").forme()
	Scolpiti.crea("tempio_vuota", radice, Vector3(-0.09, float(suolo.call(0.0, 2.6)) - 0.47, 2.72), PI, 0.262, {"muschio": 0.16, "licheni": 0.35, "colore": Color(0.60, 0.565, 0.510)}, 110.0)
	# la ruota sta per conto suo, perché gira
	var ruota := Cantiere.new()
	ruota.caso.seed = 94206
	ruota.qui()
	_ruota(ruota)
	var perno := ruota.nodo(radice, Antico.villaggio(), 0.0, true)
	perno.name = "ruota"
	perno.transform = sala.casa * Transform3D(Basis(), MOZZO)
	# l'acqua nella campana
	var conca := ShaderMaterial.new()
	conca.shader = preload("res://shader/antico_conca.gdshader")
	conca.set_shader_parameter("conca_raggio", CONCA)
	var pelo := MeshInstance3D.new()
	var disco := CylinderMesh.new()
	disco.top_radius = CONCA - 0.01
	disco.bottom_radius = CONCA - 0.01
	disco.height = 0.02
	disco.radial_segments = 24
	disco.rings = 0
	disco.cap_bottom = false
	pelo.mesh = disco
	pelo.material_override = conca
	pelo.position = bell.casa * Vector3(0, LABBRO - 0.10, 0)
	pelo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pelo.visibility_range_end = 90.0
	radice.add_child(pelo)
	Cantiere.ombra_unica(aperti, radice, Antico.villaggio(true), 0.0, 60.0)
	var fuochi: Array = []
	for a: Array in aperti:
		var c: Cantiere = a[0]
		fuochi.append_array(c.fuochi)
		for l: Array in c.lumi:
			Edifici.luce_notte(l[0], l[3], l[1], l[2], radice)
		c.nodo(radice, Antico.villaggio(), a[1], a[2])
	Cantiere.accendi(fuochi, radice)
	return {"ruota": perno, "conca": conca}


# ------------------------------------------------------------------ attrezzi
## Lo stesso pezzo sui quattro fianchi: `fai` riceve il fianco (0 davanti).
static func _attorno(c: Cantiere, fai: Callable) -> void:
	for k in 4:
		c.qui(Vector3.ZERO, k * PI * 0.5)
		fai.call(k)
	c.qui()


## Il pezzo di un concio grande quanto serve a una faccia di `w` per `h` metri.
static func _pelle(c: Cantiere, w: float, h: float) -> PackedVector2Array:
	var r: Rect2 = CONCI[c.caso.randi() % CONCI.size()]
	var m := Vector2(minf(r.size.x, w * 0.25), minf(r.size.y, h * 0.25))
	var p := r.position + (r.size - m) * Vector2(c.caso.randf(), c.caso.randf())
	return PackedVector2Array([p, p + Vector2(m.x, 0), p + m, p + Vector2(0, m.y)])


## Un blocco di pietra solo: `o` il centro, ogni faccia tagliata da un concio, ognuno della sua tinta.
static func _concio(c: Cantiere, o: Vector3, m: Vector3, giro := 0.0, piega := Vector3.ZERO, chiaro := 1.0) -> void:
	c.qui(o, giro, piega)
	var era := c.tinta
	var t := chiaro * c.caso.randf_range(0.84, 1.10)
	c.tinta = Color(era.r * SASSO.r * t, era.g * SASSO.g * t, era.b * SASSO.b * t, era.a)
	var a := m * 0.5
	c.quadro(Vector3(-a.x, a.y, -a.z), Vector3(a.x, a.y, -a.z), Vector3(a.x, a.y, a.z), Vector3(-a.x, a.y, a.z), K.PIETRA, _pelle(c, m.x, m.z))
	for k in 4:
		var g := Basis(Vector3.UP, k * PI * 0.5)
		var l := a.x if k % 2 == 0 else a.z
		var z := a.z if k % 2 == 0 else a.x
		c.quadro(g * Vector3(-l, a.y, z), g * Vector3(l, a.y, z), g * Vector3(l, -a.y, z), g * Vector3(-l, -a.y, z), K.PIETRA, _pelle(c, l * 2.0, m.y))
		c.ombra(1.0, 1.0, 0.62, 0.62)
	c.tinta = era
	c.qui()


## Un fusto tornito da `a` ad `b` (in piedi, o appena storto) con la vena che corre per il lungo: `Cantiere.palo` sulla lacca la mette di traverso, ad anelli.
static func _fusto(c: Cantiere, a: Vector3, b: Vector3, ra: float, rb: float, strato: int, lati := 8) -> void:
	var z := (b - a).normalized()
	var x := Vector3.BACK.cross(z).normalized()
	var y := z.cross(x)
	var v := a.distance_to(b) * 0.25
	var da := fposmod(a.x * 0.31 + a.z * 0.47, 1.0)
	for k in lati:
		var g := TAU * k / lati
		var h := TAU * (k + 1) / lati
		var p := x * cos(g) + y * sin(g)
		var q := x * cos(h) + y * sin(h)
		var u0 := da + ra * g * 0.25
		var u1 := da + ra * h * 0.25
		c.quadro(b + p * rb, b + q * rb, a + q * ra, a + p * ra, strato, PackedVector2Array([Vector2(u0, 0), Vector2(u1, 0), Vector2(u1, v), Vector2(u0, v)]))


## Un corpo tornito: `prof` = [[altezza, raggio, quanto si è in giù nella texture], …] dal basso; `giri`: quante volte la texture gli gira attorno.
static func _tornito(c: Cantiere, prof: Array, strato: int, lati: int, giri: float, dentro := false) -> void:
	for j in prof.size() - 1:
		var sotto: Array = prof[j]
		var sopra: Array = prof[j + 1]
		for k in lati:
			var a := (k - 0.5) * TAU / lati
			var b := (k + 0.5) * TAU / lati
			var da := Vector3(sin(a), 0, cos(a))
			var db := Vector3(sin(b), 0, cos(b))
			var u0 := giri * k / lati
			var u1 := giri * (k + 1) / lati
			var p := [da * float(sopra[1]) + Vector3(0, sopra[0], 0), db * float(sopra[1]) + Vector3(0, sopra[0], 0), db * float(sotto[1]) + Vector3(0, sotto[0], 0), da * float(sotto[1]) + Vector3(0, sotto[0], 0)]
			if dentro:
				c.quadro(p[1], p[0], p[3], p[2], strato, PackedVector2Array([Vector2(u1, sopra[2]), Vector2(u0, sopra[2]), Vector2(u0, sotto[2]), Vector2(u1, sotto[2])]))
			else:
				c.quadro(p[0], p[1], p[2], p[3], strato, PackedVector2Array([Vector2(u0, sopra[2]), Vector2(u1, sopra[2]), Vector2(u1, sotto[2]), Vector2(u0, sotto[2])]))


## Una fune ritorta lungo `punti`: `capi` cordoni di paglia avvolti uno sull'altro, scuri dove si toccano. `grossa`: il raggio della fune a ogni punto; `giri`: quante volte si avvolge in un metro.
static func _treccia(c: Cantiere, punti: Array, grossa: Array, giri := 0.85, capi := 2, strato := K.PAGLIA) -> void:
	const LATI := 7
	var n := punti.size()
	var lungo := 0.0
	var anelli: Array = []          # per ogni punto: [centro, lato, su, metri fin qui]
	for j in n:
		var t: Vector3 = (punti[mini(j + 1, n - 1)] - punti[maxi(j - 1, 0)]).normalized()
		var x := (Vector3.UP if absf(t.y) < 0.9 else Vector3.BACK).cross(t).normalized()
		if j > 0:
			lungo += (punti[j] as Vector3).distance_to(punti[j - 1])
			var prima: Vector3 = anelli[j - 1][1]          # non si torce da sola: il lato segue quello di prima
			x = (prima - t * prima.dot(t)).normalized()
		anelli.append([punti[j], x, t.cross(x), lungo])
	var era := c.tinta
	for s in capi:
		for j in n - 1:
			for k in LATI:
				var v: Array = []
				var buio: Array = []
				for q: Array in [[j + 1, k], [j + 1, k + 1], [j, k + 1], [j, k]]:
					var a: Array = anelli[q[0]]
					var r: float = grossa[q[0]]
					var g := TAU * (giri * float(a[3]) + float(s) / capi)
					var m: Vector3 = (a[1] as Vector3) * cos(g) + (a[2] as Vector3) * sin(g)
					var f := TAU * float(q[1]) / LATI + g
					var d: Vector3 = (a[1] as Vector3) * cos(f) + (a[2] as Vector3) * sin(f)
					v.append((a[0] as Vector3) + m * r * 0.52 + d * r * 0.56)
					buio.append(lerpf(0.34, 1.08, clampf((m * 0.52 + d * 0.56).length() * 1.15 - 0.10, 0.0, 1.0)))
				var u0 := (k + s * 3.3) * 0.055
				c.quadro(v[0], v[1], v[2], v[3], strato, PackedVector2Array([Vector2(u0, float(anelli[j + 1][3]) * 0.25), Vector2(u0 + 0.055, float(anelli[j + 1][3]) * 0.25),
						Vector2(u0 + 0.055, float(anelli[j][3]) * 0.25), Vector2(u0, float(anelli[j][3]) * 0.25)]))
				c.ombra(buio[0], buio[1], buio[2], buio[3])
	c.tinta = era


## Un calzare di paglia: la suola, e il laccio (`laccio` falso per quelli appesi a mazzi, che si vedono da lontano).
static func _calzare(c: Cantiere, dove: Transform3D, laccio := true, m := 1.3) -> void:
	var t := c._t
	c._t = t * dove * Transform3D(Basis.from_scale(Vector3.ONE * m), Vector3.ZERO)
	var era := c.tinta
	var q := c.caso.randf_range(0.70, 1.15)
	c.tinta = Color(q, q * 0.94, q * 0.80, 1.0)
	var fila := [[-0.15, 0.040], [-0.09, 0.056], [0.05, 0.062], [0.13, 0.056], [0.18, 0.026]]          # dal tallone alla punta: quanto avanti, mezza larghezza
	for j in fila.size() - 1:
		var za: float = fila[j][0]
		var zb: float = fila[j + 1][0]
		var xa: float = fila[j][1]
		var xb: float = fila[j + 1][1]
		var uv := PackedVector2Array([Vector2(0.10 - xb, zb), Vector2(0.10 + xb, zb), Vector2(0.10 + xa, za), Vector2(0.10 - xa, za)])
		c.quadro(Vector3(-xa, 0.022, za), Vector3(xa, 0.022, za), Vector3(xb, 0.022, zb), Vector3(-xb, 0.022, zb), K.PAGLIA, uv)
		c.quadro(Vector3(-xb, 0.0, zb), Vector3(xb, 0.0, zb), Vector3(xa, 0.0, za), Vector3(-xa, 0.0, za), K.PAGLIA, uv)
		c.ombra(0.6, 0.6, 0.6, 0.6)
	if laccio:
		c.tinta = Color(0.55, 0.50, 0.44)
		for s: float in [-1.0, 1.0]:
			c.trave(Vector3(0, 0.025, 0.10), Vector3(s * 0.050, 0.062, 0.0), 0.014, 0.014, K.CORDA)
			c.trave(Vector3(s * 0.050, 0.062, 0.0), Vector3(s * 0.052, 0.02, -0.06), 0.014, 0.014, K.CORDA)
	c.tinta = era
	c._t = t


## Un paio lasciato per terra, voltato verso l'acqua come lo lascia chi torna fra poco.
static func _paio(c: Cantiere, o: Vector3, giro: float) -> void:
	for s: float in [-1.0, 1.0]:
		var storto := c.caso.randf_range(-0.14, 0.14)
		_calzare(c, Transform3D(Basis(Vector3.UP, giro + storto), o + Basis(Vector3.UP, giro) * Vector3(s * 0.095, 0, c.caso.randf_range(-0.05, 0.05))))


## Una fila di calzari legati uno sotto l'altro, che pende da `p`.
static func _mazzo(c: Cantiere, p: Vector3, lunga: float) -> void:
	var giu := p - Vector3(0, lunga, 0)
	c.tinta = Color(0.62, 0.56, 0.48)
	c.palo(p, giu, 0.014, 0.014, K.CORDA, 3)
	c.tinta = Color.WHITE
	var n := int(lunga / 0.20)
	for k in n:
		var g := c.caso.randf() * TAU
		var q := p.lerp(giu, (k + 0.8) / n)
		_calzare(c, Transform3D(Basis(Vector3.UP, g) * Basis(Vector3.RIGHT, PI * 0.5 - 0.22), q + Basis(Vector3.UP, g) * Vector3(0, 0, 0.045)), false, 1.45)


# ------------------------------------------------------------------ la sala
static func _sala(c: Cantiere) -> void:
	# il podio, di massi a secco, con la scala intagliata dentro (fuori dall'ingombro ci si passerebbe attraverso)
	c.scatola(Vector3(0, 0.38, -0.65), Vector3(8.1, 1.34, 6.8), K.SECCO, "s", Vector2.ZERO, K.LASTRE)
	for s: float in [-1.0, 1.0]:
		c.scatola(Vector3(s * 2.925, 0.38, 3.40), Vector3(2.25, 1.34, 1.30), K.SECCO, "sd", Vector2.ZERO, K.LASTRE)
	for k in 4:
		for s: float in [-1.0, 1.0]:
			_concio(c, Vector3(s * 0.90, 0.21 * (k + 1) - 0.20, 3.40 - 0.1625 * k), Vector3(1.78, 0.40, 1.30 - 0.325 * k), 0.0, Vector3.ZERO, 0.96)
	for s: float in [-1.0, 1.0]:
		_concio(c, Vector3(s * 0.90, 0.98, 2.64), Vector3(1.78, 0.30, 0.50))
	_attorno(c, func(k: int) -> void:
		for s: float in [-1.0, 1.0]:
			c.scatola(Vector3(s * 4.02, 0.42, 4.02), Vector3(0.50, 1.44, 0.50), K.PIETRA, "s")
		if k == 0:
			for s: float in [-1.0, 1.0]:
				_orlatura(c, k, s * 2.95, 2.3)
		else:
			for s: float in [-1.0, 1.0]:
				_orlatura(c, k, s * 2.05, 4.1))
	c.scatola(Vector3(0, PIANO - 0.06, -0.35), Vector3(6.9, 0.12, 6.1), K.PONTILE, "s")
	# le colonne di lacca: dodici, e una l'hanno segata perché i fili passassero
	for s: float in [-1.0, 1.0]:
		for p: Vector3 in [Vector3(s * 3.45, 0, -3.45), Vector3(s * 3.45, 0, -1.15), Vector3(s * 3.45, 0, 1.15), Vector3(s * 3.45, 0, 3.45), Vector3(s * 2.1, 0, 3.45), Vector3(s * 1.15, 0, -3.45)]:
			_colonna(c, p, s < 0.0 and is_equal_approx(p.z, 1.15))
	_attorno(c, func(k: int) -> void:
		var su := 0.02 * (k % 2)
		c.trave(Vector3(-4.05, 4.22 + su, 3.45), Vector3(4.05, 4.22 + su, 3.45), 0.24, 0.34)
		c.trave(Vector3(-4.30, 4.74 + su, 3.45), Vector3(4.30, 4.74 + su, 3.45), 0.28, 0.26)
		for i in 9:
			c.trave(Vector3(-3.2 + i * 0.8, 4.38, 3.45), Vector3(-3.2 + i * 0.8, 4.63, 3.45), 0.10, 0.12)
		for x: float in [-3.45, -1.15, 1.15, 3.45]:            # le mensole che portano la gronda
			c.trave(Vector3(x, 4.62, 3.1), Vector3(x, 4.76, 4.95), 0.17, 0.20)
			c.scatola(Vector3(x, 4.90, 4.72), Vector3(0.32, 0.14, 0.32), K.TRAVE, "")
		c.trave(Vector3(-5.05, 4.99 + su, 4.72), Vector3(5.05, 4.99 + su, 4.72), 0.15, 0.13))
	c.scatola(Vector3(0, 5.02, 0), Vector3(6.9, 0.12, 6.9), K.ASSI, "")
	# il tetto basso, il piano di sopra chiuso, il tetto grande
	c.tinta = TETTO
	c.gonna(5.65, 5.65, 3.0, 3.0, 4.96, 1.55, 0.78)
	c.tinta = LACCA
	c.corpo(2.85, 2.85, 6.2, 7.65, K.LACCA, 0.5, 0.75)
	c.tinta = Color.WHITE
	c.fascia(2.87, 2.87, 7.65, 4.85, 4.70, 2.25, 0.0, 7.72, 3.35, K.ASSI, 0.46, 0.30)
	_attorno(c, func(k: int) -> void:
		for s: float in [-1.0, 1.0]:
			c.trave(Vector3(s * 2.86, 6.2, 2.86), Vector3(s * 2.86, 8.1, 2.86), 0.26, 0.26)
		c.trave(Vector3(-3.0, 7.66, 2.90), Vector3(3.0, 7.66, 2.90), 0.20, 0.22)
		c.trave(Vector3(-3.0, 6.56, 2.90), Vector3(3.0, 6.56, 2.90), 0.16, 0.16)
		for x: float in [-1.7, 0.0, 1.7]:
			c.finestra(x, 6.78, 1.05, 0.62, 2.86, x == 0.0 and k % 2 == 0))
	c.tinta = TETTO
	c.tetto_timpani(4.85, 4.70, 7.72, 3.35, 2.25, 0.46, 0.95, 0.95, K.ASSI)
	c.tinta = Color.WHITE
	_buco(c, 4.85, 4.70, 2.25, 0.0, 7.72, 3.35, 0.95, Vector2(-0.62, -0.14), Vector2(0.10, 0.52))
	_buco(c, 5.65, 5.65, 3.0, 3.0, 4.96, 1.55, 0.78, Vector2(0.44, 0.80), Vector2(0.16, 0.90))
	for k in 9:                                         # le tegole venute giù
		var a := c.caso.randf_range(-0.9, 0.9)
		c.qui(Vector3(2.6 + a, 0.03, 4.75 + c.caso.randf_range(-0.3, 0.8)), c.caso.randf() * TAU, Vector3(c.caso.randf_range(-0.3, 0.3), 0, c.caso.randf_range(-0.3, 0.3)))
		c.scatola(Vector3.ZERO, Vector3(0.24, 0.05, 0.36), K.TEGOLE)
	c.qui()
	# i sostegni della ruota: due cavalletti, e i ceppi di ferro su cui gira
	c.tinta = Color(1.42, 1.25, 1.06)
	for z: float in [MOZZO.z - 0.62, MOZZO.z + 1.80]:
		for s: float in [-1.0, 1.0]:
			c.trave(Vector3(s * 0.95, PIANO, z), Vector3(s * 0.10, MOZZO.y + 0.24, z), 0.19, 0.19)
		c.trave(Vector3(-0.80, 1.78, z), Vector3(0.80, 1.78, z), 0.13, 0.15)
		c.scatola(Vector3(0, MOZZO.y, z), Vector3(0.46, 0.44, 0.17), K.FERRO, "")
	for s: float in [-1.0, 1.0]:
		c.trave(Vector3(s * 0.88, PIANO + 0.10, MOZZO.z - 0.75), Vector3(s * 0.88, PIANO + 0.10, MOZZO.z + 1.90), 0.20, 0.20)
	c.tinta = Color.WHITE
	_arredi_sala(c)


static func _orlatura(c: Cantiere, k: int, x: float, larga: float) -> void:
	c.scatola(Vector3(x, 1.07 + 0.008 * (k % 2), 3.98), Vector3(larga - 0.03, 0.15, 0.46), K.PIETRA, "", Vector2(x * 0.7 + k, 0.3))


static func _colonna(c: Cantiere, p: Vector3, segata: bool) -> void:
	c.prisma(p, 0.50, 0.44, 1.02, 1.30, K.PIETRA, 10, 1.0, K.PIETRA)
	c.tinta = LACCA
	if segata:
		c.prisma(p, 0.33, 0.33, 1.28, 1.66, K.LACCA, 10, 1.0)
		c.prisma(p, 0.31, 0.29, 3.98, 4.48, K.LACCA, 10, 1.0)
		c.tinta = Color(1.25, 1.10, 0.92)              # il taglio, di legno vivo
		c.prisma(p, 0.33, 0.33, 1.655, 1.665, K.CEPPI, 10, 0.0, K.TRAVE)
		c.prisma(p, 0.31, 0.31, 3.97, 3.985, K.TRAVE, 10, 0.0, -1, true)
		c.tinta = Color.WHITE
		return
	c.prisma(p, 0.33, 0.29, 1.28, 4.48, K.LACCA, 10, 1.0)
	c.tinta = VERDERAME
	for y: float in [1.30, 3.84]:
		c.prisma(p, 0.365, 0.355, y, y + 0.20, K.RAME, 10, 1.0, K.RAME, true)
	c.tinta = Color.WHITE


## Dove le tegole hanno ceduto: il buio sotto, l'orlo a denti e i travicelli nudi. `u` lungo la gronda e `t` in salita, come in `Cantiere.falda`.
static func _buco(c: Cantiere, w0: float, d0: float, w1: float, d1: float, y0: float, h: float, alza: float, u: Vector2, t: Vector2) -> void:
	const NU := 6
	const NT := 4
	var su := Vector3(0, 0.07, 0.05)
	c.grande = true
	c.tinta = Color(0.10, 0.09, 0.08, 1.0)
	for i in NU:
		var da := 1 if i == 0 or c.caso.randf() < 0.30 else 0
		var fino := NT - (2 if i == 0 or i == NU - 1 else (1 if c.caso.randf() < 0.55 else 0))
		for j in range(da, fino):
			var u0 := lerpf(u.x, u.y, float(i) / NU)
			var u1 := lerpf(u.x, u.y, float(i + 1) / NU)
			var t0 := lerpf(t.x, t.y, float(j) / NT)
			var t1 := lerpf(t.x, t.y, float(j + 1) / NT)
			c.quadro(Cantiere._su_falda(w0, d0, w1, d1, y0, h, alza, u0, t1) + su, Cantiere._su_falda(w0, d0, w1, d1, y0, h, alza, u1, t1) + su,
					Cantiere._su_falda(w0, d0, w1, d1, y0, h, alza, u1, t0) + su, Cantiere._su_falda(w0, d0, w1, d1, y0, h, alza, u0, t0) + su, K.CARBONE)
	c.tinta = Color(0.95, 0.88, 0.80)
	for i in 4:
		var v := lerpf(u.x, u.y, (i + 0.6) / 4.2)
		c.trave(Cantiere._su_falda(w0, d0, w1, d1, y0, h, alza, v, t.x - 0.02) + su, Cantiere._su_falda(w0, d0, w1, d1, y0, h, alza, v, t.y - 0.04 * i) + su, 0.10, 0.10)
	c.tinta = Color.WHITE
	c.grande = false


## Quello che c'è nella sala: i calzari appesi e quelli lasciati in fila, le carte alle colonne, i ceri, le lanterne.
static func _arredi_sala(c: Cantiere) -> void:
	for i in 13:                                        # una cortina di mazzi sulla trave di fondo
		var x := -3.0 + i * 0.5
		if absf(absf(x) - 1.15) > 0.28:
			_mazzo(c, Vector3(x, 4.06, -3.42 + 0.05 * sin(i * 2.3)), c.caso.randf_range(0.7, 1.9))
	for z: float in [-3.0, -2.5, -2.0, -1.65, 1.75, 2.3, 2.85]:
		_mazzo(c, Vector3(3.42, 4.06, z), c.caso.randf_range(0.7, 1.6))
	for z: float in [-2.9, -2.35, -1.8]:
		_mazzo(c, Vector3(-3.42, 4.06, z), c.caso.randf_range(0.7, 1.6))
	for x: float in [-3.05, -2.62, 2.62, 3.05]:
		_mazzo(c, Vector3(x, 4.06, 3.45), c.caso.randf_range(0.45, 0.95))
	# a terra: quelli in ordine davanti, e il mucchio di chi è passato dopo
	for k in 9:
		var s := -1.0 if k % 2 == 0 else 1.0
		_paio(c, Vector3(s * (2.35 + 0.42 * (k / 2)), 1.15, 3.92), PI + c.caso.randf_range(-0.08, 0.08))
	for k in 5:
		_paio(c, Vector3(-0.95 + k * 0.45, 0.215 + 0.21 * (k % 3), 3.90 - 0.325 * (k % 3)), PI + c.caso.randf_range(-0.2, 0.2))
	for k in 46:
		var a := c.caso.randf() * TAU
		var r := 1.25 * sqrt(c.caso.randf())
		_calzare(c, Transform3D(Basis(Vector3.UP, c.caso.randf() * TAU) * Basis.from_euler(Vector3(c.caso.randf_range(-0.9, 0.9), 0, c.caso.randf_range(-0.9, 0.9))),
				Vector3(1.95 + sin(a) * r, PIANO + 0.05 + 0.75 * maxf(0.0, 1.0 - r / 1.25) * c.caso.randf(), -2.0 + cos(a) * r * 0.9)), false, 1.35)
	# le carte sulle colonne davanti e sulla trave
	for s: float in [-1.0, 1.0]:
		for q: Array in [[2.1, 3.82, 0.9], [3.45, 3.62, 1.1], [3.45, 2.70, 0.7]]:
			c.qui(Vector3(s * float(q[0]), 0, 3.45), c.caso.randf_range(-0.25, 0.25))
			c.carta(Vector3(0, q[1], 0.37), 0.24, q[2], c.caso.randi() % 8)
	c.qui()
	for k in 7:
		c.carta(Vector3(-1.5 + k * 0.5, 4.05, 3.59), 0.22, c.caso.randf_range(0.45, 0.85), k)
	# i ceri ai piedi della ruota
	for k in 11:
		var x := -1.9 + k * 0.38
		c.candela(Vector3(x, PIANO, 2.30 + 0.18 * sin(k * 2.7)), 0.14 + 0.05 * (k * 3 % 4))
	for s: float in [-1.0, 1.0]:
		c.lanterna_carta(Vector3(s * 4.02, 4.90, 4.02), AMBRA, 1.55)
	c.lanterna_carta(Vector3(-1.9, 4.96, -1.6), AMBRA, 1.35)
	c.lanterna_carta(Vector3(1.9, 4.96, 0.4), AMBRA, 1.35)
	c.lumi.append([c._t * Vector3(0, 2.7, 4.5), 3.2, 10.5, CALDO])
	c.lumi.append([c._t * Vector3(0, 2.7, -1.4), 2.6, 8.0, Color(1.0, 0.70, 0.42)])


# ------------------------------------------------------------------ la ruota e i fili
## La ruota, col mozzo nell'origine e l'asse lungo z: due cerchi uniti dai pioli, sei raggi, e davanti il tamburo col filo.
static func _ruota(c: Cantiere) -> void:
	const R := 1.46
	var legno := Color(1.55, 1.36, 1.14)
	c.tinta = legno
	for z: float in [-0.24, 0.16]:
		for k in 16:
			var a := TAU * k / 16.0
			var b := TAU * (k + 1) / 16.0
			c.trave(Vector3(sin(a) * R, cos(a) * R, z), Vector3(sin(b) * R, cos(b) * R, z), 0.12, 0.19)
		for k in 6:
			var a := TAU * k / 6.0 + 0.1
			c.trave(Vector3(sin(a) * 0.2, cos(a) * 0.2, z), Vector3(sin(a) * (R - 0.06), cos(a) * (R - 0.06), z), 0.13, 0.11)
	for k in 12:
		var a := TAU * (k + 0.5) / 12.0
		var fuori := Vector3(sin(a), cos(a), 0) * R
		c.palo(fuori + Vector3(0, 0, -0.34), fuori + Vector3(0, 0, 0.44), 0.045, 0.045, K.TRAVE, 5, -1, true)
	c.palo(Vector3(0, 0, -0.80), Vector3(0, 0, 1.95), 0.10, 0.10, K.FERRO, 8, -1, true)
	c.palo(Vector3(0, 0, -0.40), Vector3(0, 0, 0.34), 0.28, 0.28, K.TRAVE, 8, -1, true)
	# i giri di filo: non sono tutti uguali, e di uno si vede ancora il legno sotto
	for i in 17:
		var z := 0.34 + i * 0.080
		var r := 0.53 + 0.035 * (i % 2) + 0.05 * sin(i * 1.3)
		var q := c.caso.randf_range(0.72, 1.06)
		c.tinta = Color(FILO.r * q, FILO.g * q, FILO.b * q) if i != 12 else Color(0.8, 0.74, 0.7)
		if i == 12:
			r = 0.40
		c.palo(Vector3(0, 0, z), Vector3(0, 0, z + 0.082), r, r, K.CORDA if i != 12 else K.TRAVE, 12)
	# dietro il tamburo lo chiude una tavola; davanti un cerchio e tre stecche, e fra l'una e l'altra si vede la spirale del filo
	c.tinta = legno
	c.palo(Vector3(0, 0, 0.28), Vector3(0, 0, 0.36), 0.84, 0.84, K.TRAVE, 12, -1, true)
	c.palo(Vector3(0, 0, 0.36), Vector3(0, 0, 0.28), 0.84, 0.84, K.TRAVE, 12, -1, true)
	for k in 16:
		var a := TAU * k / 16.0
		var b := TAU * (k + 1) / 16.0
		var da := Vector3(sin(a), cos(a), 0)
		var db := Vector3(sin(b), cos(b), 0)
		for giro in 7:
			var r0 := 0.10 + 0.075 * giro
			var q := 0.80 + 0.28 * absf(sin(giro * 2.3))
			c.tinta = Color(FILO.r * q, FILO.g * q, FILO.b * q)
			var davanti := Vector3(0, 0, 1.71)
			c.quadro(da * (r0 + 0.075) + davanti, db * (r0 + 0.075) + davanti, db * r0 + davanti, da * r0 + davanti, K.CORDA,
					PackedVector2Array([Vector2(a * r0 * 0.25, 0.13 * giro), Vector2(b * r0 * 0.25, 0.13 * giro), Vector2(b * r0 * 0.25, 0.13 * giro + 0.13), Vector2(a * r0 * 0.25, 0.13 * giro + 0.13)]))
			c.ombra(1.15, 1.15, 0.42, 0.42)
		c.tinta = legno
		c.trave(da * 0.76 + Vector3(0, 0, 1.74), db * 0.76 + Vector3(0, 0, 1.74), 0.10, 0.19)
	for k in 3:
		var a := PI * k / 3.0 + 0.25
		c.trave(Vector3(sin(a), cos(a), 0) * 0.80 + Vector3(0, 0, 1.765), Vector3(sin(a), cos(a), 0) * -0.80 + Vector3(0, 0, 1.765), 0.13, 0.08)
	c.tinta = Color.WHITE
	# nei giri è rimasta presa qualche carta
	for k in 5:
		var a := k * 1.31
		c.qui(Vector3(0, 0, 0.5 + k * 0.24), 0.0, Vector3(0, 0, -a))
		c.qui(c._t.origin, 0.0)
		c._t = Transform3D(Basis(Vector3(0, 0, 1), -a) * Basis(Vector3.RIGHT, -PI * 0.5), Vector3(sin(a) * 0.62, cos(a) * 0.62, 0.5 + k * 0.24))
		c.carta(Vector3(0, 0.25, 0), 0.20, 0.50, k * 3 + 1, false)
	c.qui()


## I cinque fili: dal tamburo al cavalletto sul cordolo, e giù nell'acqua. Alle corde sono legate le carte.
static func _fili(c: Cantiere) -> void:
	var giu := Vector3(-21.6, -1.45, -1.70)
	for i in 5:
		var da := MOZZO + Vector3(-0.10, 0.56, 0.48 + i * 0.29)
		var su := CAVALLETTO + Vector3(0, 0.16, (i - 2) * 0.46)
		var q := c.caso.randf_range(0.82, 1.08)
		c.tinta = Color(FILO.r * q, FILO.g * q, FILO.b * q)
		var fila := c.corda(da, su, 0.16 + 0.05 * (i * 3 % 4), 0.052, K.CORDA, 10)
		c.corda(su, giu + Vector3(0.5 * sin(i * 2.0), 0, (i - 2) * 0.95), 0.10, 0.052, K.CORDA, 4)
		c.tinta = Color.WHITE
		for k in range(3, 10):
			if (k * 3 + i * 5) % 4 == 1:
				continue
			var p: Vector3 = (fila[k] as Vector3).lerp(fila[k + 1], c.caso.randf())
			var lunga := c.caso.randf_range(0.40, 0.85)
			c.qui(p, PI * 0.5 + c.caso.randf_range(-0.5, 0.5))
			c.carta(Vector3(0, -0.04, 0), 0.20, lunga, c.caso.randi() % 8)
		c.qui()
	# il cavalletto: due ritti piantati nel cordolo, la traversa coi pioli che tengono divisi i fili, i puntelli verso l'acqua
	for s: float in [-1.0, 1.0]:
		var z := CAVALLETTO.z + s * 1.55
		c.palo(Vector3(CAVALLETTO.x, -0.6, z + s * 0.25), Vector3(CAVALLETTO.x, CAVALLETTO.y + 0.45, z), 0.17, 0.13, K.TRAVE, 7, -1, true)
		c.trave(Vector3(CAVALLETTO.x - 0.05, CAVALLETTO.y - 0.7, z), Vector3(CAVALLETTO.x - 2.3, -1.3, z + s * 0.35), 0.15, 0.17)
		c.tinta = Color(FILO.r, FILO.g, FILO.b)
		c.prisma(Vector3(CAVALLETTO.x, 0, z + s * 0.05), 0.175, 0.175, CAVALLETTO.y - 0.62, CAVALLETTO.y - 0.34, K.CORDA, 7, 1.0, -1, true)
		c.tinta = Color.WHITE
	c.trave(CAVALLETTO + Vector3(0, 0, -2.15), CAVALLETTO + Vector3(0, 0, 2.15), 0.24, 0.24)
	for i in 6:
		var p := CAVALLETTO + Vector3(0, 0, (i - 2.5) * 0.46)
		c.trave(p, p + Vector3(0, 0.40, 0), 0.07, 0.07, K.FERRO)


# ------------------------------------------------------------------ la campana
## Appesa a testa in giù nel suo castello, come la si vede specchiata nel lago: tre catene alla bocca, e nella bocca l'acqua (il disco lo mette `costruisci`). Il martello è legato col filo rosso.
static func _campana(c: Cantiere) -> void:
	_concio(c, Vector3(0, 0.04, 0), Vector3(3.9, 0.42, 3.9), 0.02)
	for s: float in [-1.0, 1.0]:
		_concio(c, Vector3(s * 0.79, 0.30, 0), Vector3(1.56, 0.26, 3.1), 0.01 * s)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			c.tinta = LACCA
			_fusto(c, Vector3(sx * 1.62, 0.2, sz * 1.62), Vector3(sx * 1.34, 5.05, sz * 1.34), 0.20, 0.16, K.LACCA, 9)
			c.tinta = VERDERAME
			c.prisma(Vector3(sx * 1.61, 0, sz * 1.61), 0.26, 0.245, 0.2, 0.52, K.RAME, 8, 1.0, K.RAME)
			c.tinta = Color.WHITE
	_attorno(c, func(k: int) -> void:
		var su := 0.02 * (k % 2)
		c.trave(Vector3(-1.85, 4.30 + su, 1.38), Vector3(1.85, 4.30 + su, 1.38), 0.19, 0.24)
		c.trave(Vector3(-2.0, 4.92 + su, 1.34), Vector3(2.0, 4.92 + su, 1.34), 0.20, 0.22)
		for x: float in [-0.7, 0.0, 0.7]:
			c.trave(Vector3(x, 4.40, 1.36), Vector3(x, 4.84, 1.36), 0.10, 0.12))
	c.trave(Vector3(-1.7, 4.90, 0), Vector3(1.7, 4.90, 0), 0.32, 0.36)
	# il tetto: dietro ci sono ancora le tegole, davanti i travicelli (e ne manca qualcuno)
	c.qui(Vector3.ZERO, PI)
	c.tinta = TETTO
	c.falda(2.55, 2.35, 2.30, 0.0, 4.98, 1.55, 0.50)
	c.tinta = Color.WHITE
	c.qui()
	for i in 7:
		var x := -2.15 + i * 0.717
		var fine: float = [1.0, 0.62, 1.0, 0.0, 0.86, 1.0, 0.45][i]
		if fine > 0.0:
			c.trave(Vector3(x, 6.50, 0.0), Vector3(x, 6.50 - 1.52 * fine, 2.30 * fine), 0.11, 0.13)
	for s: float in [-1.0, 1.0]:
		c.trave(Vector3(s * 1.45, 4.95, 0), Vector3(s * 1.45, 6.45, 0), 0.18, 0.18)
	c.tinta = TETTO
	c.colmo([Vector3(-2.45, 6.50, 0), Vector3(-0.6, 6.47, 0), Vector3(0.9, 6.46, 0), Vector3(2.42, 6.56, 0)], 0.34, 0.32)
	c.tinta = Color.WHITE
	# la campana: la corona sotto, il labbro largo sopra; due file di riquadri, e fra l'una e l'altra le fasce
	c.tinta = Color(0.98, 0.90, 0.80)
	_tornito(c, [[0.66, 0.10, 0.50], [0.69, 0.42, 0.42], [0.84, 0.70, 0.30], [1.06, 0.81, 0.50], [1.90, 0.86, 0.02], [2.02, 0.875, 0.98], [2.44, 0.94, 0.52], [2.58, 1.06, 0.50], [LABBRO, 1.06, 0.48]], K.BRONZO, 16, 3.0)
	for q: Array in [[1.06, 0.84], [1.90, 0.89], [2.02, 0.905], [2.46, 0.975]]:
		_tornito(c, [[float(q[0]) - 0.035, float(q[1]) - 0.03, 0.30], [float(q[0]) - 0.02, q[1], 0.29], [float(q[0]) + 0.02, q[1], 0.28], [float(q[0]) + 0.035, float(q[1]) - 0.03, 0.27]], K.RAME, 16, 2.0)
	_tornito(c, [[LABBRO, 1.06, 0.30], [LABBRO, CONCA, 0.26]], K.RAME, 16, 2.0)
	_tornito(c, [[LABBRO - 0.30, CONCA - 0.04, 0.50], [LABBRO, CONCA, 0.42]], K.RAME, 16, 2.0, true)
	c.curva([Vector3(-0.27, 0.94, 0), Vector3(-0.33, 0.74, 0), Vector3(-0.20, 0.58, 0), Vector3(0, 0.53, 0), Vector3(0.20, 0.58, 0), Vector3(0.33, 0.74, 0), Vector3(0.27, 0.94, 0)], [0.06, 0.08, 0.09, 0.10, 0.09, 0.08, 0.06], K.RAME, 6, 3)
	c.tinta = Color.WHITE
	for k in 4:                                         # le catene, dalla bocca all'anello sotto la trave
		var a := TAU * (k + 0.5) / 4.0
		var p := Vector3(sin(a) * 1.06, LABBRO - 0.04, cos(a) * 1.06)
		c.scatola(p + Vector3(0, 0.02, 0), Vector3(0.16, 0.26, 0.16), K.FERRO, "")
		c.catena(p + Vector3(0, 0.12, 0), Vector3(sin(a) * 0.10, 4.38, cos(a) * 0.10), 0.20)
	c.catena(Vector3(0, 4.36, 0), Vector3(0, 4.76, 0), 0.20)
	c.prisma(Vector3.ZERO, 0.17, 0.17, 4.30, 4.42, K.FERRO, 8, 0.0, K.FERRO, true)
	# sotto la corona l'acqua ha fatto la sua pozza
	c.tinta = Color(0.80, 0.88, 0.56)
	c.prisma(Vector3(0.05, 0, 0.1), 0.62, 0.58, 0.42, 0.445, K.ACQUA, 9, 0.0, K.ACQUA)
	c.tinta = Color.WHITE
	# il martello, legato perché nessuno la suoni; e le carte
	var m := Vector3(1.10, 1.48, 0.0)
	c.palo(m, m + Vector3(1.55, 0.05, 0), 0.135, 0.135, K.TRAVE, 7, -1, true)
	for x: float in [0.28, 1.28]:
		c.corda(m + Vector3(x, 0.10, 0), Vector3(1.38, 4.20, 0.30 if x > 1.0 else -0.30), 0.0, 0.028, K.CORDA, 2)
	c.tinta = Color(FILO.r, FILO.g, FILO.b)
	for i in 6:
		var z := 0.50 + i * 0.085
		c.palo(m + Vector3(z, 0.016, 0), m + Vector3(z + 0.088, 0.019, 0), 0.165 + 0.02 * (i % 2), 0.165 + 0.02 * (i % 2), K.CORDA, 8)
	c.corda(m + Vector3(0.75, -0.1, 0), Vector3(1.60, 0.5, 1.60), 0.10, 0.028, K.CORDA, 5)
	c.corda(m + Vector3(0.75, -0.1, 0), Vector3(1.60, 0.5, -1.60), 0.10, 0.028, K.CORDA, 5)
	c.tinta = Color.WHITE
	for k in 9:
		var x := -1.45 + k * 0.36
		if k != 4:
			c.carta(Vector3(x, 4.20, 1.50), 0.21, c.caso.randf_range(0.45, 0.95), k * 5 + 2)
	for s: float in [-1.0, 1.0]:
		_paio(c, Vector3(s * 0.7, 0.435, 1.33), PI + 0.1 * s)
	for k in 6:
		c.candela(Vector3(-1.30 + k * 0.21, 0.43, 1.22 - 0.10 * (k % 2)), 0.13 + 0.05 * (k * 2 % 3))
	c.lanterna_carta(Vector3(-1.94, 4.86, 1.34), AMBRA, 1.45)
	c.lumi.append([c._t * Vector3(-1.2, 3.0, 2.5), 2.4, 8.0, CALDO])
	c.lumi.append([c._t * Vector3(0, 3.5, 0), 1.7, 6.0, Color(0.94, 0.90, 0.78)])


# ------------------------------------------------------------------ l'albero e l'altare
## La corda dei voti: due capi ritorti davvero, un nodo sul davanti (-z, da dove si arriva), nappe di paglia e carte; nel cavo la lanterna. L'origine è il piede dell'albero (`tronco_sacro`).
static func _albero(c: Cantiere) -> void:
	var mezzo := Vector3(0.28, 4.92, -0.11)
	var giro := func(a: float) -> Vector3:              # il mezzo della corda, che davanti cede un po'
		return mezzo + Vector3(sin(a) * 2.38, 0.10 * cos(a * 2.0) - 0.16 * maxf(0.0, -cos(a)), cos(a) * 2.38)
	const N := 132
	var punti: Array = []
	var grossa: Array = []
	for k in N + 1:
		var a := TAU * k / N + PI
		punti.append(giro.call(a))
		grossa.append(lerpf(0.17, 0.31, pow(0.5 - 0.5 * cos(a), 0.8)))          # grossa sul davanti, e si assottiglia dietro l'albero
	c.tinta = Color(1.20, 1.06, 0.84)
	_treccia(c, punti, grossa, 0.72)
	# il nodo: tre giri attorno alla corda, e i due capi che pendono ai lati del cavo
	var nodo: Vector3 = giro.call(PI)
	for k in 3:
		var giro_n: Array = []
		for q in 11:
			var b := TAU * q / 10.0
			giro_n.append(nodo + Vector3((k - 1) * 0.19 + 0.05 * sin(b), 0.37 * cos(b), 0.37 * sin(b)))
		_treccia(c, giro_n, [0.085, 0.085, 0.085, 0.085, 0.085, 0.085, 0.085, 0.085, 0.085, 0.085, 0.085], 1.5)
	for s: float in [-1.0, 1.0]:
		var capo: Array = []
		var fine: Array = []
		for q in 11:
			var f := q / 10.0
			capo.append(nodo + Vector3(s * (0.22 + 0.62 * sqrt(f)), -0.12 - 1.72 * f, -0.20 - 0.20 * f))
			fine.append(0.17 - 0.05 * f)
		_treccia(c, capo, fine, 1.3)
		c.prisma(nodo + Vector3(s * 0.845, -2.48, -0.40), 0.24, 0.11, 0.0, 0.72, K.PAGLIA, 8, 1.0)
		c.prisma(nodo + Vector3(s * 0.845, -1.84, -0.40), 0.135, 0.135, 0.0, 0.10, K.CORDA, 8, 1.0, K.CORDA, true)
	c.tinta = Color.WHITE
	for k in 15:
		var a := PI + TAU * (k + 0.5) / 15.0
		var p: Vector3 = giro.call(a)
		c.qui(p + Vector3(sin(a), 0, cos(a)) * 0.14, a)
		if k % 3 == 1:
			c.tinta = Color(1.10, 0.98, 0.80)
			c.prisma(Vector3(0, -1.06, 0.06), 0.20, 0.09, 0.0, 0.84, K.PAGLIA, 8, 1.0)
			c.prisma(Vector3(0, -0.34, 0.06), 0.12, 0.12, 0.0, 0.09, K.CORDA, 8, 1.0, K.CORDA, true)
			c.tinta = Color.WHITE
		else:
			c.carta(Vector3(-0.16, -0.16, 0.10), 0.24, c.caso.randf_range(0.7, 1.25), k * 3)
			c.carta(Vector3(0.17, -0.14, 0.12), 0.22, c.caso.randf_range(0.5, 0.95), k * 3 + 1)
	c.qui()
	c.palo(Vector3(0.35, 4.3, -1.5), Vector3(0.35, 3.30, -1.60), 0.018, 0.018, K.CORDA, 4)
	c.lanterna_carta(Vector3(0.35, 3.32, -1.60), AMBRA, 1.55)
	c.lumi.append([c._t * Vector3(0.35, 2.7, -2.6), 1.9, 8.0, CALDO])
	# fra le radici: ceri, sassi uno sull'altro, calzari lasciati qui invece che nella sala
	for k in 16:
		var a := PI + (k - 7.5) * 0.17
		var r := 3.45 + 0.35 * sin(k * 2.9)
		if absf(k - 7.5) < 1.0:
			continue
		var p := Vector3(sin(a) * r, 0.0, cos(a) * r)
		match k % 4:
			0, 2:
				c.candela(p, 0.16 + 0.06 * (k % 3))
				c.candela(p + Vector3(0.13, 0, 0.05), 0.11)
			1:
				for j in 4:
					_concio(c, p + Vector3(0.02 * sin(j * 2.0), 0.06 + 0.11 * j, 0), Vector3(0.36 - 0.07 * j, 0.11, 0.30 - 0.06 * j), j * 0.8 + k)
			_:
				_paio(c, p, a)


## L'altare: un braccio di pietra l'ha spaccato da sotto, e adesso la conca la regge lui. Attorno, quello che ha lasciato chi è arrivato fin qui. La conca è vuota: la fiamma ce la porta chi gioca.
static func _altare(c: Cantiere) -> void:
	_concio(c, Vector3(-1.01, 0.06, 0), Vector3(1.94, 0.34, 2.15), 0.015)
	_concio(c, Vector3(1.02, 0.05, 0.02), Vector3(1.96, 0.34, 2.15), -0.02)
	_concio(c, Vector3(-0.83, 0.53, 0), Vector3(1.36, 0.72, 1.15), -0.02, Vector3(0, 0, 0.030))
	_concio(c, Vector3(0.82, 0.53, 0.02), Vector3(1.34, 0.72, 1.15), 0.04, Vector3(0, 0, -0.035))
	_concio(c, Vector3(-1.00, 0.99, 0.0), Vector3(1.66, 0.20, 1.50), 0.02, Vector3(0, 0, 0.042))
	_concio(c, Vector3(1.01, 0.98, 0.0), Vector3(1.64, 0.20, 1.50), -0.035, Vector3(0.010, 0, -0.050))
	for k in 9:                                         # le schegge, dove il braccio è passato
		var a := k * 2.4
		_concio(c, Vector3(0.05 + 0.24 * sin(a), 1.13 + 0.02 * (k % 2), -0.14 + 0.30 * cos(a)), Vector3(0.11 + 0.05 * (k % 3), 0.07, 0.09 + 0.03 * (k % 2)), a, Vector3(0.3 * sin(k * 1.7), 0, 0.35 * cos(k * 2.3)), 1.05)
	# la conca di bronzo, con la cenere, sul palmo
	var era := c._t
	c._t = era * Transform3D(Basis(Vector3.RIGHT, 0.03) * Basis(Vector3.BACK, -0.035), Vector3(0, 0.30, 0.03))
	c.tinta = Color(0.96, 0.84, 0.70)
	_tornito(c, [[1.285, 0.02, 0.50], [1.29, 0.11, 0.42], [1.33, 0.21, 0.30], [1.42, 0.295, 0.16], [1.50, 0.33, 0.02]], K.BRONZO, 14, 2.0)
	_tornito(c, [[1.475, 0.33, 0.30], [1.485, 0.362, 0.29], [1.52, 0.362, 0.27], [1.525, 0.29, 0.25], [1.49, 0.27, 0.24]], K.RAME, 14, 1.0)
	c.tinta = Color.WHITE
	c.prisma(Vector3.ZERO, 0.30, 0.21, 1.47, 1.505, K.CENERE, 10, 0.0, K.CENERE)
	c._t = era
	# i ceri, colati uno sull'altro
	for q: Array in [[-1.52, 0.34, 0.30], [-1.38, 0.50, 0.18], [-1.24, 0.28, 0.24], [-1.42, 0.12, 0.13], [1.22, 0.42, 0.26], [1.38, 0.26, 0.34], [1.52, 0.46, 0.16], [1.30, 0.05, 0.12], [-1.55, -0.30, 0.20], [1.50, -0.35, 0.22]]:
		c.candela(Vector3(q[0], 1.085, q[1]), q[2])
		c.prisma(Vector3(q[0], 0, q[1]), 0.095, 0.05, 1.08, 1.105, K.OSSO, 6, 0.0, K.OSSO)
	# offerte: ciotole, rotoli legati col filo, un paio di calzari da bambino
	for q: Array in [[-1.10, 0.60, 0.085], [1.06, 0.62, 0.075], [1.00, -0.50, 0.06]]:
		c.prisma(Vector3(q[0], 0, q[1]), float(q[2]) * 0.55, q[2], 1.085, 1.085 + float(q[2]), K.OSSO, 8, 0.0, K.PAGLIA)
	for k in 3:
		var p := Vector3(-1.06 + 0.10 * k, 1.13 + (0.085 if k == 1 else 0.0), -0.56 + 0.06 * k)
		c.palo(p, p + Vector3(0.34, 0, 0.05 * (k - 1)), 0.05, 0.05, K.CARTE, 6, -1, true)
		c.tinta = Color(FILO.r, FILO.g, FILO.b)
		c.palo(p + Vector3(0.14, 0, 0.02 * (k - 1)), p + Vector3(0.19, 0, 0.027 * (k - 1)), 0.060, 0.060, K.CORDA, 6)
		c.tinta = Color.WHITE
	for s: float in [-1.0, 1.0]:
		_calzare(c, Transform3D(Basis(Vector3.UP, PI + 0.12 * s), Vector3(1.66 + s * 0.055, 1.085, 0.10)), true, 0.72)
	# le carte sotto la tavola: chi è arrivato fin qui ha lasciato scritto che cosa ha promesso
	for k in 8:
		if k != 2 and k != 5:
			c.carta(Vector3(-1.52 + k * 0.43 + c.caso.randf_range(-0.09, 0.09), 0.90, 0.765 + 0.02 * (k % 2)), 0.22, c.caso.randf_range(0.26, 0.66), k * 3)
	c.lumi.append([c._t * Vector3(0, 2.1, 1.5), 1.9, 6.5, CALDO])


# ------------------------------------------------------------------ per terra
## La via di chi arriva: lastre grandi dai leoni all'altare, posate sulle selci; qualcuna ha ceduto, qualcuna manca.
static func _via(c: Cantiere) -> void:
	var z := -25.3
	while z < 0.6:
		var d := c.caso.randf_range(1.05, 1.45)
		var taglio := c.caso.randf_range(-0.55, 0.55)
		for s: float in [-1.0, 1.0]:
			if c.caso.randf() < 0.07:
				continue
			var x0: float = -2.05 if s < 0.0 else taglio + 0.03
			var x1: float = taglio - 0.03 if s < 0.0 else 2.05
			_concio(c, Vector3((x0 + x1) * 0.5 + c.caso.randf_range(-0.05, 0.05), c.caso.randf_range(-0.055, -0.025), z + d * 0.5), Vector3(x1 - x0, 0.20, d - 0.06), c.caso.randf_range(-0.025, 0.025),
					Vector3(c.caso.randf_range(-0.014, 0.014), 0, c.caso.randf_range(-0.012, 0.012)), 1.06)
		z += d


## Il cordolo dell'isola, a blocchi, coi gradini dove arriva una passerella. Nessuno lo ripara: qualche blocco è sceso in acqua.
static func _orlo(c: Cantiere, passerelle: Array, suolo: Callable) -> void:
	var qui := float(suolo.call(0.0, 0.0))
	var uscite: Array = []                              # [dove la passerella incontra l'isola, in che verso va, mezza larghezza]
	for ps in passerelle:
		var a := Vector2(float(ps[0]), float(ps[1]))
		var b := Vector2(float(ps[2]), float(ps[3]))
		var larga := 2.6
		if b.length() < a.length():
			var q := a
			a = b
			b = q
		if absf(a.x) < 0.5 and a.y < 0.0:
			larga = 4.1                                    # quella grande, da dove si arriva
		uscite.append([a, (b - a).normalized(), larga])
	for u: Array in uscite:
		var a: Vector2 = u[0]
		var v: Vector2 = u[1]
		var d := -a.dot(v) + sqrt(maxf(0.0, a.dot(v) * a.dot(v) - a.length_squared() + 26.0 * 26.0))           # dove esce dal disco
		var verso := atan2(v.x, v.y)
		for k in 6:
			var s := d - 0.15 + 0.80 * k
			var p := a + v * (s + 0.41)
			var su := float(suolo.call(a.x + v.x * s, a.y + v.y * s)) - qui + 0.045
			var n := maxi(2, roundi(float(u[2]) / 0.95))
			var l := 2.0 * float(u[2]) / n
			for i in n:
				var fuori := (i + 0.5) * l - float(u[2])
				_concio(c, Vector3(p.x + v.y * fuori, su - 0.20 + c.caso.randf_range(-0.03, 0.01), p.y - v.x * fuori), Vector3(l - 0.03, 0.40, 0.86), verso + c.caso.randf_range(-0.02, 0.02),
						Vector3(c.caso.randf_range(-0.02, 0.02), 0, c.caso.randf_range(-0.02, 0.02)), 1.02)
	for k in 47:
		var a := TAU * (k + 0.3) / 47.0
		var p := Vector2(sin(a), cos(a)) * ORLO
		var libero := true
		for u: Array in uscite:
			var w: Vector2 = p - (u[0] as Vector2)
			var v: Vector2 = u[1]
			if w.dot(v) > -3.0 and absf(w.cross(v)) < float(u[2]) + 1.55:
				libero = false
		if not libero:
			continue
		if c.caso.randf() < 0.13:                          # questo è scivolato giù
			var q := Vector2(sin(a), cos(a)) * (ORLO + 2.5)
			_concio(c, Vector3(q.x, -0.98, q.y), Vector3(3.3, 1.1, 1.0), a + c.caso.randf_range(-0.5, 0.5), Vector3(c.caso.randf_range(0.2, 0.5), 0, c.caso.randf_range(-0.25, 0.25)), 0.80)
			continue
		var alto := c.caso.randf_range(-0.10, 0.12)
		_concio(c, Vector3(p.x, -0.40 + alto, p.y), Vector3(3.52, 1.30, 1.0), a + c.caso.randf_range(-0.02, 0.02), Vector3(c.caso.randf_range(-0.03, 0.05), 0, c.caso.randf_range(-0.02, 0.02)), 0.94)


## La lanterna grande nel palmo delle mani di pietra (lago.gd, `_mani`): piede di pietra, gabbia di ferro, carta accesa, un tetto a quattro spioventi. Alta due metri e mezzo; `dove` è il palmo.
static func lanterna_del_palmo(genitore: Node3D, dove: Vector3) -> void:
	var c := Cantiere.new()
	c.caso.seed = 94207
	c.qui()
	c.prisma(Vector3.ZERO, 0.95, 0.72, -0.30, 0.32, K.PIETRA, 6, 1.0, K.PIETRA)
	c.prisma(Vector3.ZERO, 0.62, 0.78, 0.32, 0.52, K.PIETRA, 6, 1.0, K.PIETRA)
	c.tinta = Color(1.0, 0.72, 0.42, 1.25)
	_attorno(c, func(_k: int) -> void: c.quadretto(-0.50, 0.54, 0.50, 1.66, 0.50, K.FINESTRA, Rect2(0.02, 0.03, 0.46, 0.94)))
	c.tinta = Color.WHITE
	_attorno(c, func(k: int) -> void:
		c.trave(Vector3(0.53, 0.50, 0.53), Vector3(0.53, 1.72, 0.53), 0.13, 0.13, K.FERRO)
		for y: float in [0.56, 1.64]:
			c.trave(Vector3(-0.58, y + 0.01 * (k % 2), 0.53), Vector3(0.58, y + 0.01 * (k % 2), 0.53), 0.12, 0.12, K.FERRO))
	c.tinta = TETTO
	c.qui(Vector3.ZERO, PI * 0.25)
	c.prisma(Vector3.ZERO, 1.42, 0.16, 1.70, 2.34, K.TEGOLE, 4, 0.0, -1, true)
	c.qui()
	c.tinta = VERDERAME
	c.prisma(Vector3.ZERO, 0.20, 0.14, 2.30, 2.46, K.RAME, 6, 1.0, K.RAME)
	c.prisma(Vector3.ZERO, 0.14, 0.02, 2.46, 2.78, K.RAME, 6)
	var n := c.nodo(genitore, Antico.villaggio(), 190.0)
	n.position = dove
	n.scale = Vector3.ONE * 1.25
