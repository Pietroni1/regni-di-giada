extends Node
## Tabelle del gioco e terreno, letti dai file scritti da `npm run godot:dati` (tools/godot/esporta.mjs).
## Sono gli stessi numeri del server: qui non si decide nulla, si mostra soltanto.

var gioco: Dictionary = {}
var indice: Dictionary = {}
var schiena: Dictionary = {}     # quanto sporgono dietro i capi di ogni corpo (Aspetto.scosta)
var SKILLS: Dictionary
var CLASSES: Dictionary
var VIE: Dictionary
var MOBS: Dictionary
var ITEMS: Dictionary
var BUFFS: Dictionary
var RESOURCES: Dictionary
var KINGDOMS: Dictionary
var costanti: Dictionary

var lato_h := 0
var passo_h := 2.0
var lato_p := 0
var passo_p := 1.0
var meta := 300.0
var altezze: PackedFloat32Array
var _ponti: Array = []           # luoghi con un ponte: sopra l'impalcato si cammina alla sua quota
var pesi_a: Image
var pesi_b: Image


func _ready() -> void:
	gioco = _json("res://dati/gioco.json")
	indice = _json("res://dati/indice.json")
	schiena = _json("res://dati/schiena.json")
	SKILLS = gioco.SKILLS
	CLASSES = gioco.CLASSES
	VIE = gioco.VIE
	MOBS = gioco.MOBS
	ITEMS = gioco.ITEMS
	BUFFS = gioco.BUFFS
	RESOURCES = gioco.RESOURCES
	KINGDOMS = gioco.KINGDOMS
	costanti = gioco.costanti
	for l in gioco.get("LUOGHI", []):
		if l.has("ponte"):
			_ponti.append(l)
	meta = float(costanti.WORLD_HALF)
	_terreno()


func _json(percorso: String) -> Dictionary:
	var testo := FileAccess.get_file_as_string(percorso)
	if testo.is_empty():
		push_error("Manca %s: lancia `npm run godot:dati` nella cartella del progetto." % percorso)
		return {}
	return JSON.parse_string(testo)


func _terreno() -> void:
	var f := FileAccess.open("res://dati/terreno.bin", FileAccess.READ)
	if f == null:
		push_error("Manca res://dati/terreno.bin: lancia `npm run godot:dati`.")
		return
	f.get_buffer(4)
	lato_h = f.get_32()
	passo_h = f.get_float()
	lato_p = f.get_32()
	passo_p = f.get_float()
	altezze = f.get_buffer(lato_h * lato_h * 4).to_float32_array()
	pesi_a = Image.create_from_data(lato_p, lato_p, false, Image.FORMAT_RGBA8, f.get_buffer(lato_p * lato_p * 4))
	pesi_b = Image.create_from_data(lato_p, lato_p, false, Image.FORMAT_RGBA8, f.get_buffer(lato_p * lato_p * 4))


## Altezza del terreno in un punto (interpolazione sulla griglia esportata dal server).
## Quota a cui si cammina: il terreno, oppure l'impalcato di un ponte se ci si sta sopra (shared/luoghi.js).
func altezza(x: float, z: float) -> float:
	var h := altezza_terreno(x, z)
	for l in _ponti:
		var dx := x - float(l.x)
		var dz := z - float(l.z)
		if absf(dx) > 30.0 or absf(dz) > 30.0:
			continue
		var c := cos(float(l.rot))
		var s := sin(float(l.rot))
		var lx := dx * c - dz * s
		var lz := dx * s + dz * c
		var p: Dictionary = l.ponte
		if absf(lx) <= float(p.lung) * 0.5 and absf(lz) <= float(p.larg) * 0.5:
			h = maxf(h, Luoghi.quota_ponte(p, lx))
	return h


## Quota del terreno vero (senza i ponti): la usa chi costruisce la mesh del terreno.
func altezza_terreno(x: float, z: float) -> float:
	if x > float(costanti.DUNGEON_X) or lato_h == 0:
		return Mappe.altezza(x, z) if costanti.has("MAPPE_X") and x > float(costanti.MAPPE_X) else 0.0   # cripta piatta, poi le mappe lontane
	var gx := clampf((x + meta) / passo_h, 0.0, lato_h - 1.001)
	var gz := clampf((z + meta) / passo_h, 0.0, lato_h - 1.001)
	var ix := int(gx)
	var iz := int(gz)
	var fx := gx - ix
	var fz := gz - iz
	var a := altezze[iz * lato_h + ix]
	var b := altezze[iz * lato_h + ix + 1]
	var c := altezze[(iz + 1) * lato_h + ix]
	var d := altezze[(iz + 1) * lato_h + ix + 1]
	return lerpf(lerpf(a, b, fx), lerpf(c, d, fx), fz)


func suolo(x: float, z: float) -> Vector3:
	return Vector3(x, altezza(x, z), z)


## Colore da un numero 0xRRGGBB delle tabelle.
## Il colore delle stoffe di un regno (mantelli, drappi, gualdrappe); quello dell'interfaccia è `hex`.
func stoffa_regno(id: Variant, altrimenti := 0x888888) -> Color:
	var k: Dictionary = KINGDOMS.get(String(id) if id != null else "", {})
	return colore(k.get("stoffa", k.get("hex", altrimenti)))


func colore(v, alfa := 1.0) -> Color:
	if v == null:
		return Color(1, 1, 1, alfa)
	if v is String:
		return Color(v, alfa)
	var n := int(v)
	return Color(((n >> 16) & 255) / 255.0, ((n >> 8) & 255) / 255.0, (n & 255) / 255.0, alfa)


## Dalle coordinate locali di un villaggio a quelle del mondo (come toWorld in shared/world.js).
func nel_villaggio(kid: String, lx: float, lz: float) -> Vector2:
	var f: Dictionary = gioco.villaggi[kid]
	return Vector2(f.x + lx * f.cos + lz * f.sin, f.z - lx * f.sin + lz * f.cos)


## Attorno alle mura di un villaggio (col centro in `c`) da un punto fuori a un altro fuori: [metri, il punto a cui mirare adesso]. Dritti se si può, sennò la tangente.
func _attorno(c: Vector2, da: Vector2, a: Vector2) -> Array:
	var giro := float(costanti.WALL_RADIUS) + 4.0
	var p := da - c
	var q := a - c
	var l := q - p
	var u := -p.dot(l) / maxf(1e-6, l.length_squared())
	if u <= 0.0 or u >= 1.0 or (p + l * u).length() >= giro - 2.0:
		return [l.length(), a]
	var d := maxf(giro, p.length())
	var e := maxf(giro, q.length())
	var alfa := acos(giro / d)
	var beta := acos(giro / e)
	var g := maxf(alfa, 0.35) * (1.0 if p.cross(q) >= 0.0 else -1.0)
	var r := (giro if alfa > 0.35 else giro + 3.0) / p.length()          # rasente al muro si va avanti un pezzetto di cerchio alla volta
	return [sqrt(d * d - giro * giro) + sqrt(e * e - giro * giro) + giro * maxf(0.0, absf(p.angle_to(q)) - alfa - beta), c + p.rotated(g) * r]


## La strada fra due punti contando le mura, come `strada` in shared/world.js: da un villaggio si esce per una delle tre porte e ci si entra per una delle tre; se in
## mezzo c'è un villaggio intero gli si gira attorno. Rende [quanti metri, il punto a cui mirare adesso]; la porta si prende in due tempi, prima davanti e poi oltre.
func strada(da: Vector2, a: Vector2) -> Array:
	var r := float(costanti.WALL_RADIUS)
	var esito: Array = [da.distance_to(a), a]
	for kid: String in gioco.villaggi:
		var c := nel_villaggio(kid, 0.0, 0.0)
		var dentro := da.distance_to(c) < r
		var la := a.distance_to(c) < r
		if dentro and la:
			return [da.distance_to(a), a]
		if not dentro and not la:
			var giro := _attorno(c, da, a)
			if giro[1] != a:
				esito = giro
			continue
		esito[0] = INF
		for g in gioco.VILLAGE_LAYOUT.gates:
			var n := nel_villaggio(kid, sin(float(g)), cos(float(g))) - c
			var fuori := c + n * (r + 5.0)
			var suo := da - c
			var davanti := absf(suo.cross(n)) < 3.5 and suo.dot(n) > 0.0          # già davanti alla porta: si mira dall'altra parte
			var giro := _attorno(c, fuori, a) if dentro else _attorno(c, da, fuori)
			var d: float = giro[0] + (da.distance_to(fuori) if dentro else fuori.distance_to(a))
			if d < float(esito[0]):
				esito = [d, c + n * (r + (5.0 if dentro else -5.0)) if davanti else (c + n * (r - 5.0) if dentro else giro[1])]
		return esito
	return esito


## Gli ostacoli attorno a un punto (tutti quelli col centro entro venti metri, nel loro ordine). Sono settecentocinquanta: chi li guarda a ogni fotogramma, come la
## visuale che li prova sedici volte, scorre solo quelli della sua casella.
const CASELLA := 24.0
var _caselle := {}
func ostacoli_vicini(x: float, z: float) -> Array:
	var k := Vector2i(floori(x / CASELLA), floori(z / CASELLA))
	if _caselle.has(k):
		return _caselle[k]
	var c := (Vector2(k) + Vector2(0.5, 0.5)) * CASELLA
	var r: Array = (gioco.ostacoli as Array).filter(func(o: Dictionary) -> bool: return absf(float(o.x) - c.x) < CASELLA * 0.5 + 24.0 and absf(float(o.z) - c.y) < CASELLA * 0.5 + 24.0)
	_caselle[k] = r
	return r


## Spinge fuori dagli ostacoli (edifici, mura, pozzo): come resolveCollisions in shared/world.js.
func risolvi_urti(x: float, z: float, raggio: float) -> Vector2:
	for c in ostacoli_vicini(x, z):
		var dx: float = x - c.x
		var dz: float = z - c.z
		if dx * dx + dz * dz > 400.0:
			continue
		if c.t == "circle":
			var d := sqrt(dx * dx + dz * dz)
			var m: float = c.r + raggio
			if d < m and d > 1e-6:
				x = c.x + dx / d * m
				z = c.z + dz / d * m
			continue
		var lx: float = dx * c.cos - dz * c.sin
		var lz: float = dx * c.sin + dz * c.cos
		var px := clampf(lx, -c.hw, c.hw)
		var pz := clampf(lz, -c.hd, c.hd)
		var ex := lx - px
		var ez := lz - pz
		var dd := sqrt(ex * ex + ez * ez)
		if dd >= raggio:
			continue
		if dd > 1e-6:
			lx = px + ex / dd * raggio
			lz = pz + ez / dd * raggio
		else:
			var ox: float = c.hw - absf(lx)
			var oz: float = c.hd - absf(lz)
			if ox < oz:
				lx = (1.0 if lx >= 0.0 else -1.0) * (c.hw + raggio)
			else:
				lz = (1.0 if lz >= 0.0 else -1.0) * (c.hd + raggio)
		x = c.x + lx * c.cos + lz * c.sin
		z = c.z - lx * c.sin + lz * c.cos
	return Vector2(x, z)


## La Via di chi è descritto così (`io`, o l'`info` di un'entità): "" finché non l'ha scelta. Il server allora manda null, e String(null) ferma lo script.
func via_di(chi: Dictionary) -> String:
	var v = chi.get("via")
	return String(v) if v != null else ""


## Una tecnica della classe si può usare con questa Via (null o "": senza)? Come `dellaVia` di shared/data.js.
func della_via(sk: Dictionary, via) -> bool:
	var v := String(via) if via != null else ""
	if sk.has("via"):
		return String(sk.via) == v
	return not sk.get("finoVia", false) or v == "" or String(sk.get("resta", "")) == v


## La tecnica di una Via che sta a un posto (colpo, area, finale, mossa, scatto, risveglio, suprema); "" se non c'è.
func al_posto(cls: String, via, posto: String) -> String:
	for sid in SKILLS:
		var sk: Dictionary = SKILLS[sid]
		if String(sk.get("cls", "")) == cls and String(sk.get("posto", "")) == posto and not sk.get("mount", false) and della_via(sk, via):
			return String(sid)
	return ""


## Valore di una tecnica al livello dato: [base, incremento per livello] oppure un numero.
func valore(arr, lvl: int) -> float:
	if arr is Array:
		return float(arr[0]) + float(arr[1]) * (lvl - 1)
	return float(arr)
