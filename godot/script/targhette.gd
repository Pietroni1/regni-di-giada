class_name Targhette
extends Control
## Ciò che sta sopra le teste: nomi, titoli e mestieri, barrette della vita, il lancio in corso, i nomi degli oggetti a terra,
## i numeri dei colpi. Meno scritte possibile: i mostri qualunque mostrano il nome solo da vicino o quando ci si combatte.

const LONTANO := 46.0

var gioco                                     # Gioco
var senza_nomi := false                       # Nanashi si è presa i nomi di tutti (incursione.gd)
var _posti: Array = []                        # rettangoli dei nomi già scritti in questo fotogramma
var _alzate := {}                             # id → di quanto è salito il suo nome per lasciare il posto a un altro (ci scivola, non salta)
var _passo := 1.0                             # quanto di quella strada fa in questo fotogramma
var _cartelli: Array = []                       # gli oggetti a terra di questo fotogramma: [entità, punto, riquadro, col filo, in mira]
var _coperti: Array = []                      # rettangoli dei riquadri fissi: lì sotto i nomi svaniscono
var numeri: Array = []                        # {p: Vector3, t, c: Color, eta, g, lato, l: larghezza}
var catena := {}                              # gli scoppi che corrono da un nemico all'altro, tutti in un numero: {p, v, n, c, eta: dall'ultimo scoppio}


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## `chi` non vuoto: i colpi della stessa specie arrivati quasi insieme (quelli subiti da un branco, il veleno, i compagni) fanno un
## numero solo che cresce, invece di una pioggia di cifre piccole. `tanti`: lo stesso per una parola, «DECAPITATI ×%d».
func numero(pos: Vector3, testo: String, colore: Color, grande := 1.0, chi := "", tanti := "") -> void:
	if not Impostazioni.numeri_danno:
		return
	var nudo := testo.trim_suffix("!")
	if chi != "":
		for n in numeri:
			if n.get("chi", "") == chi and n.eta < 0.55:
				if tanti != "":          # una parola detta di più insieme: una sola, col numero («DECAPITATI ×3»), ferma dove è nata
					n.v = int(n.v) + 1
					n.t = tanti % n.v
					n.l = Pezzi.larga(n.t, n.m, Stile.titoli())
					n.eta = minf(n.eta, 0.09)
					return
				if nudo.is_valid_int() and not nudo.begins_with("+"):
					n.v += int(nudo)
					n.t = Pezzi.migliaia(n.v)
					n.l = Pezzi.larga(n.t, n.m, Stile.titoli())
				n.p = pos
				n.eta = minf(n.eta, 0.09)
				return
	var t := testo
	if nudo.is_valid_int() and not nudo.begins_with("+"):
		t = Pezzi.migliaia(int(nudo)) + ("!" if testo.ends_with("!") else "")
	var mis := 30 if grande > 1.15 else (18 if grande < 0.9 else 23)
	var l := Pezzi.larga(t, mis, Stile.titoli())
	# i numeri recenti sullo stesso punto si mettono uno di qua e uno di là, per quanto sono larghi davvero, tre per fila: non si coprono
	var fila := 0
	var vicini: Array = numeri.filter(func(n: Dictionary) -> bool: return n.eta < 0.6 and (n.p as Vector3).distance_to(pos) < 1.5)
	while vicini.filter(func(n: Dictionary) -> bool: return int(n.get("fila", 0)) == fila).size() >= 3:
		fila += 1
	var da := 0.0
	var a := 0.0
	var primo := true
	for n: Dictionary in vicini:
		if int(n.get("fila", 0)) == fila:
			da = minf(da, float(n.lato) - float(n.l) * 0.5)
			a = maxf(a, float(n.lato) + float(n.l) * 0.5)
			primo = false
	var lato := 0.0 if primo else (a + l * 0.5 + 9.0 if a <= -da else da - l * 0.5 - 9.0)
	numeri.append({"p": pos, "t": t, "c": colore, "eta": 0.0, "g": grande, "m": mis, "l": l, "chi": chi, "v": int(nudo) if nudo.is_valid_int() else (1 if tanti != "" else 0), "lato": lato, "fila": fila, "su": fila * 34.0})
	if numeri.size() > 60:
		numeri.pop_front()


## Una catena di scoppi in un branco (mano.gd): tutti i colpi in un numero solo, fermo dove è cominciata, che cresce a ogni scoppio; sopra, quanti ne sono saltati.
## (Uno per colpo erano sessanta cifre una sull'altra.)
func somma(pos: Vector3, danno: int, quanti: int, colore: Color) -> void:
	if not Impostazioni.numeri_danno:
		return
	if catena.is_empty() or catena.eta > 0.9:
		catena = {"p": pos, "v": 0, "n": 0, "c": colore, "eta": 0.0}
	if danno > 0:
		catena.v += danno
		catena.eta = 0.0
	catena.n = maxi(catena.n, quanti)


## L'esperienza guadagnata: più uccisioni in fila si sommano nella stessa scritta, che riparte.
func esperienza(pos: Vector3, quanta: int) -> void:
	if not Impostazioni.numeri_danno or quanta <= 0:
		return
	var n: Dictionary = {}
	for q in numeri:
		if q.has("esp") and q.eta < 0.85:
			n = q
	if n.is_empty():
		n = {"p": pos, "c": Color(0.78, 0.66, 1.0), "g": 0.8, "m": 20, "lato": 0.0, "esp": 0, "t": "", "l": 0.0, "eta": 0.0}
		numeri.append(n)
	n.esp += quanta
	n.t = "+%s esp" % Pezzi.migliaia(n.esp)
	n.l = Pezzi.larga(n.t, n.m, Stile.titoli())
	n.p = pos
	n.eta = 0.0


func _process(dt: float) -> void:
	_passo = 1.0 - exp(-12.0 * dt)
	for i in range(numeri.size() - 1, -1, -1):
		numeri[i].eta += dt
		if numeri[i].eta > 1.1:
			numeri.remove_at(i)
	if not catena.is_empty():
		catena.eta += dt
		if catena.eta > 1.5:
			catena = {}
	queue_redraw()


func _draw() -> void:
	if gioco == null or gioco.cam == null or gioco.me == null:
		return
	var cam: Camera3D = gioco.cam
	var qui: Vector3 = gioco.me.global_position
	var schermo := Rect2(Vector2.ZERO, size).grow(60.0)
	var tutti: Array = []
	var spalle := cam.global_basis.z
	var occhio := cam.global_position
	if gioco.raccolta != null:
		gioco.raccolta.disegna(self, cam)          # piante, vene e cristalli lì vicino
	if gioco.incontri != null:
		gioco.incontri.disegna(self, cam)
	if gioco.campana != null:
		gioco.campana.disegna(self, cam)
	for e: Entita in gioco.ents.values():
		var d := e.position.distance_to(qui)
		if e == gioco.bersaglio:
			if d < 90.0:
				tutti.append([d, e])
		elif d < LONTANO and not (e.tipo == "m" and e.morto) and (e.position - occhio).dot(spalle) < 6.0:      # chi è alle spalle non ha nome
			tutti.append([d, e])
	# il proprio nome non serve mentre si combatte: copriva quello di chi si ha davanti
	var b: Entita = gioco.bersaglio if is_instance_valid(gioco.bersaglio) else null
	if not gioco.me.morto and (b == null or not gioco.ostile(b)):
		tutti.append([0.0, gioco.me])
	tutti.sort_custom(func(a, c) -> bool: return (-1.0 if a[1] == b else a[0]) < (-1.0 if c[1] == b else c[0]))
	_posti.clear()
	_cartelli.clear()
	_coperti = gioco.hud.coperti()
	for v in tutti:
		var e: Entita = v[1]
		if e.tipo == "d":
			_oggetto(e, v[0], cam)
			continue
		# più la figura è grande, più in alto: corone, creste ed elmi salgono con lei (il nome copriva la corona dei boss)
		var grande := maxf(1.0, e.corpo.scale.y) if e.corpo != null else 1.0
		var p3 := e.cima() + Vector3(0, 0.3 * grande + (0.22 if e.tipo == "m" and QuadroNemico.rango_di(e) == 2 else 0.0), 0)
		if cam.is_position_behind(p3):
			continue
		var p := cam.unproject_position(p3).round()
		if schermo.has_point(p):
			_figura(e, v[0], p)
	_scrivi_cartelli()
	for n in numeri:
		var p3: Vector3 = n.p + Vector3(0, n.eta * 1.6, 0)
		if cam.is_position_behind(p3):
			continue
		var p := cam.unproject_position(p3) + Vector2(float(n.lato), -float(n.get("su", 0.0)))
		# nasce grande e si assesta; i critici di più. Si scala il disegno, non il carattere: un corpo solo da preparare
		var k := 1.0 + (0.75 if n.g > 1.15 else 0.4) * pow(maxf(0.0, 1.0 - n.eta / 0.16), 2.0)
		draw_set_transform(p, 0.0, Vector2(k, k))
		var a := clampf((1.1 - n.eta) / 0.4, 0.0, 1.0)
		draw_string_outline(Stile.titoli(), Vector2(-n.l * 0.5, 0), n.t, HORIZONTAL_ALIGNMENT_LEFT, -1, n.m, 7, Color(0.02, 0.012, 0.03, a * 0.92))
		draw_string(Stile.titoli(), Vector2(-n.l * 0.5, 0), n.t, HORIZONTAL_ALIGNMENT_LEFT, -1, n.m, Color(n.c, a))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if not catena.is_empty() and int(catena.v) > 0:
		_somma(cam)


func _somma(cam: Camera3D) -> void:
	var p3: Vector3 = catena.p + Vector3(0, maxf(0.0, catena.eta - 0.5) * 0.7, 0)
	if cam.is_position_behind(p3):
		return
	var p := cam.unproject_position(p3)
	p = Vector2(clampf(p.x, 160.0, size.x - 160.0), clampf(p.y, 132.0, size.y - 200.0))          # il branco può essere mezzo fuori dallo schermo: il totale no
	var f := Stile.titoli()
	var mis := 34 + mini(int(catena.n), 9) * 2                                                    # più ne saltano, più è grosso
	var a := clampf((1.5 - catena.eta) / 0.5, 0.0, 1.0)
	var k := 1.0 + 0.28 * pow(maxf(0.0, 1.0 - catena.eta / 0.14), 2.0)
	var t := Pezzi.migliaia(int(catena.v))
	var l := Pezzi.larga(t, mis, f)
	draw_set_transform(p, 0.0, Vector2(k, k))
	draw_string_outline(f, Vector2(-l * 0.5, 0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, mis, 9, Color(0.02, 0.012, 0.03, a * 0.92))
	draw_string(f, Vector2(-l * 0.5, 0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, mis, Color(catena.c, a))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if int(catena.n) >= 3:          # sopra il totale: sotto ci sono i numeri dei colpi, e la coprivano
		var s := "A CATENA ×%d" % int(catena.n)
		var q := p + Vector2(-Pezzi.larga(s, 21, f) * 0.5, -mis * 0.86 - 5.0)
		draw_string_outline(f, q, s, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, 7, Color(0.02, 0.012, 0.03, a * 0.92))
		draw_string(f, q, s, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color(1.0, 0.86, 0.46, a))


func _figura(e: Entita, d: float, p: Vector2) -> void:
	var mira: bool = e == gioco.bersaglio
	var f := Stile.titoli()
	match e.tipo:
		"m":
			if e.corpo != null and e.corpo.has_meta("esattore"):
				return                          # il nome e la vita di un colosso stanno già in alto, grandi
			if e.morto:
				return
			var rango := QuadroNemico.rango_di(e)
			var ferito := e.hp < e.mhp
			var a := 1.0
			if not mira:
				a = clampf((([22.0, 38.0, 46.0][rango] + (8.0 if ferito else 0.0)) - d) / 6.0, 0.0, 1.0)
			if a <= 0.0:
				return
			var col := Color(1.0, 0.78, 0.66) if not mira else Color(1.0, 0.92, 0.80)
			var mis := 18 if rango > 0 or mira else 16
			var liv := str(e.lvl)
			var l := Pezzi.larga(e.nome, mis, f)
			var ll := Pezzi.larga(liv, 15)
			var x := p.x - (l + ll + 7.0) * 0.5
			# anche il bersaglio: un boss alto finisce sotto il proprio riquadro, che dice già tutto
			a *= _scoperto(Rect2(x - 20.0, p.y - 15.0, l + ll + 27.0, 28.0))
			if a <= 0.0:
				return
			# in un branco i nomi sono tutti uguali: chi finirebbe sopra un nome già scritto tiene solo la barretta; élite e capi
			# provano prima a salire di una o due righe
			var targa := Rect2(x - 4.0 - (18.0 if rango > 0 else 0.0), p.y - 15.0, l + ll + 15.0 + (18.0 if rango > 0 else 0.0), 19.0)
			if not mira and _occupato(targa):
				var alza := 0.0
				if rango > 0:
					for k in [21.0, 42.0]:
						if not _occupato(Rect2(targa.position - Vector2(0, k), targa.size)):
							alza = k
							break
				if alza == 0.0:
					if ferito:
						_vita(e, p + Vector2(0, 7), 78.0, Pezzi.VITA, false, a)
					return
				p.y -= alza
				targa.position.y -= alza
			_posti.append(targa)
			Pezzi.scrivi(self, Vector2(x, p.y), liv, 15, Color(QuadroNemico.colore_livello(e.lvl, int(gioco.io.get("lvl", 1))), a), -1)
			Pezzi.scrivi(self, Vector2(x + ll + 7.0, p.y), e.nome, mis, Color(col, a), -1, f)
			if rango > 0:
				Pezzi.rango(self, Vector2(x - 13.0, p.y - 6.0), 8.0, rango, Color(1.0, 0.72, 0.36, a))
			if ferito or mira:
				_vita(e, p + Vector2(0, 7), 104.0 if mira or rango > 0 else 78.0, Pezzi.VITA, mira, a)
		"n":
			var a := clampf((30.0 - d) / 6.0, 0.0, 1.0) if not mira else 1.0
			if a <= 0.0:
				return
			var mestiere := String(Dati.gioco.NPC_ROLES.get(String(e.info.get("role", "")), {}).get("title", ""))
			if String(e.info.get("role", "")) in ["banco", "forestiero"] and not mira:          # al mercato sono in tanti e vicini: i nomi solo a pochi passi
				a *= clampf((13.0 - d) / 3.0, 0.0, 1.0)
				if a <= 0.0:
					return
			if String(e.info.get("role", "")) == "banco":          # i banchi del mercato: quello di un forestiero ha già il nome di chi ci sta dietro, uno vuoto lo dice solo da vicino
				var ban = e.info.get("ban")
				if ban is Dictionary and ban.get("f") != null and not mira:
					return
				if not (ban is Dictionary):
					mestiere = "Può essere il tuo"
					a *= 1.0 if mira else clampf((9.0 - d) / 3.0, 0.0, 1.0)
					if a <= 0.0:
						return
			var am := clampf((15.0 - d) / 3.0, 0.0, 1.0)
			var largo := Pezzi.larga(e.nome, 18, f)
			var sotto := Pezzi.larga(mestiere, 15) if am > 0.0 else 0.0
			if not mira:
				var l := maxf(largo, sotto)
				a *= _scoperto(Rect2(p.x - l * 0.5, p.y - 15.0, l, 36.0 if am > 0.0 and mestiere != "" else 19.0))
				if a <= 0.0:
					return
			# in piazza stanno vicini: chi è più lontano sale di una o due righe, e se non c'è posto tace; il mestiere si scrive solo dove non copre nessuno
			var su := _sali(e, Rect2(p.x - largo * 0.5 - 3.0, p.y - 15.0, largo + 6.0, 19.0))
			if is_nan(su):
				if not mira:
					return
				su = 0.0
			p.y -= su
			var riga := Rect2(p.x - sotto * 0.5, p.y + 4.0, sotto, 17.0)
			if sotto > 0.0 and not mira and _occupato(riga):
				am = 0.0
			elif sotto > 0.0:
				_posti.append(riga)
			am *= a
			var fuoco: bool = String(e.info.get("role", "")) in Fuoco.RUOLI
			var col := e.colore_nome if fuoco else Color(0.74, 0.98, 0.80)
			Pezzi.scrivi(self, p, e.nome, 18, Color(col, a), 0, f)
			if mestiere != "" and am > 0.0:
				Pezzi.scrivi(self, p + Vector2(0, 17), mestiere, 15, Color(Stile.TESTO_2, am), 0)
		"p":
			var amico: bool = not gioco.ostile(e)
			var col := Stile.regno(String(e.info.get("kd", "")), true).lightened(0.30)
			if gioco.compagno(e):
				col = Color(0.62, 0.94, 1.0)
			var a := clampf((LONTANO - d) / 6.0, 0.0, 1.0) if not mira else 1.0
			if e.io:
				a = 0.80
			elif not mira:
				var l := Pezzi.larga(e.nome, 18, f)
				a *= _scoperto(Rect2(p.x - l * 0.5, p.y - 15.0, l, 24.0))
				if a <= 0.0:
					return
			var ti := _titolo(e) if not senza_nomi else {}
			var ampio := maxf(Pezzi.larga(e.nome, 18, f), 0.0 if ti.is_empty() else Pezzi.larga(String(ti.nome), 15))
			var alza := _sali(e, Rect2(p.x - ampio * 0.5 - 3.0, p.y - (15.0 if ti.is_empty() else 33.0), ampio + 6.0, 19.0 if ti.is_empty() else 37.0))          # dieci amici addosso a un boss: i nomi a righe, non uno sull'altro
			p.y -= 0.0 if is_nan(alza) else alza
			if not ti.is_empty():
				Pezzi.scrivi(self, p - Vector2(0, 18), ti.nome, 15, Color(Color.html(String(ti.colore)).lightened(0.2), a), 0)
			Pezzi.scrivi(self, p, e.nome if not senza_nomi else "———", 18, Color(col, a), 0, f)
			var c = e.info.get("cas") if not e.io else (gioco.casata.stato if gioco.casata != null else null)          # lo stemma accanto al nome, e da vicino come si chiama la casata
			if c is Dictionary and not senza_nomi:
				var ln := Pezzi.larga(e.nome, 18, f)
				Stemma.disegna(self, Rect2(p + Vector2(-ln * 0.5 - 27.0, -17.0), Vector2(22, 22)), c.s, a)
				if d < 16.0 and not e.io and not mira:
					Pezzi.scrivi(self, p + Vector2(0, 17), String(c.n), 15, Color(Casata.COLORE, a * clampf((16.0 - d) / 3.0, 0.0, 1.0) * 0.9), 0)
			if not e.io and not e.morto and (e.hp < e.mhp or mira):
				_vita(e, p + Vector2(0, 7), 96.0, Pezzi.VITA_AMICA if amico else Pezzi.VITA, mira, a)


## Quanto resta di un nome che si avvicina a un riquadro fisso: niente quando ci finisce sotto.
func _scoperto(r: Rect2) -> float:
	var a := 1.0
	for q: Rect2 in _coperti:
		var stacco := maxf(maxf(q.position.x - r.end.x, r.position.x - q.end.x), maxf(q.position.y - r.end.y, r.position.y - q.end.y))
		a = minf(a, clampf(stacco / 14.0, 0.0, 1.0))
	return a


## Un posto libero per il nome di chi sta in mezzo ad altri: dov'è, o una o due righe più su. NAN: non ce n'è.
func _sali(e: Entita, r: Rect2) -> float:
	for k: float in [0.0, r.size.y, r.size.y * 2.0]:
		var q := Rect2(r.position - Vector2(0, k), r.size)
		if _occupato(q) or _segnato(q, e.id):
			continue
		_posti.append(q)
		if _alzate.size() > 160:
			_alzate.clear()
		_alzate[e.id] = lerpf(float(_alzate.get(e.id, k)), k, _passo)
		return _alzate[e.id]
	_alzate.erase(e.id)
	return NAN


func alzata(id: int) -> float:
	return float(_alzate.get(id, 0.0))


## Sotto il «!» o il «?» di un altro (il proprio sta sopra il nome apposta).
func _segnato(r: Rect2, id: int) -> bool:
	if gioco.missioni == null:
		return false
	for v: Array in gioco.missioni.posti_segni:
		if v[0] != id and (v[1] as Rect2).intersects(r):
			return true
	return false


func _occupato(r: Rect2) -> bool:
	for q: Rect2 in _posti:
		if q.intersects(r):
			return true
	return false


## Il titolo scelto fra le imprese: il proprio arriva a parte (altolivello.gd), quello degli altri con le loro informazioni.
func _titolo(e: Entita) -> Dictionary:
	var id = e.info.get("ti")
	if e.io and gioco.altolivello != null:
		id = gioco.altolivello.titolo_mio()
	return Dati.gioco.get("TITOLI", {}).get(String(id), {}) if id != null else {}


func _vita(e: Entita, p: Vector2, l: float, col: Color, mira: bool, a: float) -> void:
	var r := Rect2(p + Vector2(-l * 0.5, 0), Vector2(l, 8.0 if mira else 7.0))
	_barretta(r, clampf(e.hp / maxf(1.0, e.mhp), 0.0, 1.0), col, a, Color(Stile.ORO_CHIARO, a) if mira else Color(0, 0, 0, 0))
	if e.postura >= 0:
		r.position.y = r.end.y + 2.0
		r.size.y = 4.0
		_barretta(r, 0.0 if e.squilibrato else e.postura / 100.0, Pezzi.POSTURA, a, Color(0, 0, 0, 0))
	var le: Dictionary = gioco.lanci_nemici.get(e.id, {})
	if not le.is_empty() and float(le.fine) > gioco.ora():
		r = Rect2(p + Vector2(-l * 0.5, 0), Vector2(l, 6.0))
		r.position.y += 22.0 if e.postura >= 0 else 14.0
		_barretta(r, 1.0 - (float(le.fine) - gioco.ora()) / maxf(1.0, float(le.durata)), Pezzi.LANCIO, a, Color(1.0, 0.86, 0.5, 0.8 * a))


func _barretta(r: Rect2, q: float, col: Color, a: float, orlo: Color) -> void:
	r.position = r.position.round()
	draw_rect(r.grow(1.6), Color(0.006, 0.008, 0.03, 0.80 * a))
	if q > 0.0:
		var w := maxf(1.0, r.size.x * clampf(q, 0.0, 1.0))
		draw_rect(Rect2(r.position, Vector2(w, r.size.y)), Color(col.darkened(0.12), a))
		draw_rect(Rect2(r.position, Vector2(w, r.size.y * 0.42)), Color(col.lightened(0.34), a))
	if orlo.a > 0.0:
		draw_rect(r.grow(2.0), orlo, false, 1.2)


## Un oggetto a terra: il nome nel colore della rarità quando gli si è vicini (le rarità alte un po' da più lontano), quando è
## il bersaglio o col puntatore sopra.
func _oggetto(e: Entita, d: float, cam: Camera3D) -> void:
	# appeso sotto la lanterna, come un biglietto: la cosa resta scoperta
	var p3 := e.global_position + Vector3(0, e.oggetto.cartello() if e.oggetto != null else 0.62, 0)
	if cam.is_position_behind(p3):
		return
	var p := cam.unproject_position(p3).round() + Vector2(0, 20.0 if e.oggetto != null and e.oggetto.appesa() else 0.0)
	var mira: bool = e == gioco.bersaglio or p.distance_to(get_local_mouse_position()) < 46.0
	if d > 12.0 + 4.0 * e.rarita and not mira:
		return
	# mentre si combatte solo le cose rare hanno un nome: con un branco che cade a catena i cartelli coprivano tutto. Gli altri tornano poco dopo l'ultimo colpo
	if e.rarita < 2 and not mira and gioco.mano != null and gioco.ora() - gioco.mano.ultimo < 2200.0:
		return
	var l := Pezzi.larga(e.nome, 15)
	var r := Rect2(p + Vector2(-l * 0.5 - 8.0, -16.0), Vector2(l + 16.0, 21.0))
	# un mucchio d'oggetti: i nomi si impilano verso l'alto, un filo riporta al proprio
	var salti := 0
	while _occupato(r):
		salti += 1
		if salti > 9:
			return
		r.position.y -= 23.0
	_posti.append(r)
	_cartelli.append([e, p, r, salti > 0, mira])


## Prima tutti i fili, poi i cartelli: scritti uno per volta, il filo di uno tagliava il nome dell'altro.
func _scrivi_cartelli() -> void:
	for v in _cartelli:
		if v[3]:
			var col: Color = v[0].colore_nome
			var piede: Vector2 = v[1] + Vector2(0, 4)
			var capo := Vector2(piede.x, (v[2] as Rect2).end.y)
			draw_line(piede, capo, Color(0.01, 0.015, 0.05, 0.55), 3.0, true)
			draw_line(piede, capo, Color(col, 0.55), 1.2, true)
			draw_circle(piede, 2.4, Color(col, 0.8), true, -1.0, true)
	var rid := get_canvas_item()
	for v in _cartelli:
		var e: Entita = v[0]
		var r: Rect2 = v[2]
		var s := Stile.d_smussi(r, 4.0)
		Stile.d_riempi(rid, s, Color(0.04, 0.05, 0.12, 0.84), Color(0.012, 0.018, 0.055, 0.90))
		if v[4] or e.rarita >= 2:
			Stile.d_linea(rid, s, Color(e.colore_nome, 0.95 if v[4] else 0.55), 1.2, true)
		Pezzi.scrivi(self, Vector2(v[1].x, r.position.y + 16.0), e.nome, 15, e.colore_nome.lightened(0.16), 0)
