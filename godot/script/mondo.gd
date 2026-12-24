class_name Mondo
extends Node3D
## Il mondo statico: terreno, acqua, vegetazione e i tre villaggi. Tutto è ricavato dai dati esportati dal server.
## Non si costruisce da solo: chi lo crea lo mette nella scena e aspetta `costruisci()`, che lavora un pezzo per volta e
## ogni tanto lascia passare un fotogramma (il velo del caricamento si muove).
##   mondo.avanzamento.connect(func(quanto, testo): …)      0-1 e che cosa si sta facendo
##   if not await mondo.costruisci(): …                     falso se intanto qualcuno ha messo `mondo.annulla = true`

signal avanzamento(quanto: float, testo: String)

const CELLE_PER_PEZZO := 50
const RESPIRO := 12000             # microsecondi di lavoro fra un fotogramma e l'altro
const NUOVI := ["terreno", "vegetazione", "villaggio fenice", "altopiano"]      # i passi che portano materiali mai visti: aprono un gruppo

var annulla := false               # chi se ne va a metà: la costruzione si ferma al primo respiro
var tempi := {}                    # passo → millisecondi di lavoro, attese escluse (principale.gd, --tempi=1)
var gruppi: Array = []             # i nodi nati, a gruppi: Gioco li scopre uno per volta
var _mat_terreno: ShaderMaterial
var _da := 0                       # da quando si lavora in questo fotogramma (µs)
var _lavoro := 0
var _passo := Vector2(0.0, 1.0)    # il passo in corso: da dove parte e quanto vale nell'avanzamento
var _testo := ""


## I passi, in ordine: nome, funzione, testo per chi aspetta, peso (millisecondi misurati). L'ordine conta: i luoghi
## aggiungono posatoi e posti cupi a quelli della scenografia, i corvi leggono gli uni e gli altri.
func _passi() -> Array:
	var p := [
		["terreno", _terreno, "I monti si alzano attorno ai tre regni", 170.0],
		["acqua", _acqua, "L'acqua torna nei laghi", 5.0],
		["vegetazione", _vegetazione, "I ciliegi si vestono di petali", 40.0]]
	var testi := {"fenice": "Si accendono le lanterne dei villaggi", "tigre": "Le guardie salgono sulle mura", "drago": "I mercanti aprono i banchi"}
	for kid in Dati.KINGDOMS:
		p.append(["villaggio " + String(kid), _villaggio.bind(kid), testi.get(kid, testi.fenice), 200.0])
	p.append_array([
		["altopiano", _altopiano, "Le spade spezzate tornano al loro posto", 1.0],
		["scenografia", Scenografia.crea.bind(self, respira), "Le spade spezzate tornano al loro posto", 450.0],       # shared/scenografia.js
		["luoghi", Luoghi.crea.bind(self, respira), "Qualcuno ravviva i fuochi dei viandanti", 250.0],                    # shared/luoghi.js
		["corvi", Corvi.crea.bind(self), "I corvi scelgono un ramo", 5.0]])       # stormi, corvi appollaiati, pipistrelli di notte
	return p


## Costruisce tutto. Falso se è stata annullata.
func costruisci() -> bool:
	prepara_strati()
	var passi := _passi()
	var totale := 0.0
	for p in passi:
		totale += float(p[3])
	var fatto := 0.0
	for p in passi:
		_passo = Vector2(fatto, float(p[3])) / totale
		_testo = p[2]
		avanzamento.emit(_passo.x, _testo)
		_lavoro = 0
		_da = Time.get_ticks_usec()
		var prima := get_child_count()
		await (p[1] as Callable).call()
		_lavoro += Time.get_ticks_usec() - _da
		tempi[p[0]] = _lavoro / 1000.0
		if gruppi.is_empty() or p[0] in NUOVI:
			gruppi.append([])
		gruppi[-1].append_array(get_children().slice(prima))
		if annulla:
			return false
		fatto += float(p[3])
	avanzamento.emit(1.0, _testo)
	return true


## Lascia passare un fotogramma se si lavora da un po'. `quota` (0-1) = quanto del passo in corso è fatto (negativa: non
## si sa). Falso quando la costruzione è stata annullata: chi la chiama deve smettere subito.
func respira(quota := -1.0) -> bool:
	var ora := Time.get_ticks_usec()
	if ora - _da >= RESPIRO:
		_lavoro += ora - _da
		if quota >= 0.0:
			avanzamento.emit(_passo.x + _passo.y * minf(quota, 1.0), _testo)
		await get_tree().process_frame
		_da = Time.get_ticks_usec()
	return not annulla


## Aspetta, senza fermare il gioco, che `finito` torni vero (un lavoro in un altro filo).
func _aspetta(finito: Callable) -> bool:
	_lavoro += Time.get_ticks_usec() - _da
	while not finito.call() and not annulla:
		await get_tree().process_frame
	_da = Time.get_ticks_usec()
	return not annulla


# ------------------------------------------------------------------ terreno
func _terreno() -> void:
	_mat_terreno = ShaderMaterial.new()
	_mat_terreno.shader = preload("res://shader/terreno.gdshader")
	await _pezzi_terreno()
	if annulla or not await _aspetta(strati_pronti):
		return
	_mat_terreno.set_shader_parameter("pesi_a", ImageTexture.create_from_image(Dati.pesi_a))
	_mat_terreno.set_shader_parameter("pesi_b", ImageTexture.create_from_image(Dati.pesi_b))
	_mat_terreno.set_shader_parameter("meta", Dati.meta)
	_mat_terreno.set_shader_parameter("confine", 214.0)
	_mat_terreno.set_shader_parameter("quadro", 1.0)
	_mat_terreno.set_shader_parameter("pelo", -0.05)          # quota dell'acqua (_acqua): a riva la terra è bagnata
	_mat_terreno.set_shader_parameter("variazione", _immagine("res://texture/variazione.png"))
	_mat_terreno.set_shader_parameter("strati", strati_terreno())
	if await respira(0.8):
		_mat_terreno.set_shader_parameter("strati_notte", strati_terreno(true))


## La mesh del terreno a pezzi di 100 m (quelli fuori vista non si disegnano). I vertici cadono sui punti della griglia del
## server: le quote si leggono da lì, senza passare da `Dati.altezza_terreno` (cinque interpolazioni a vertice).
func _pezzi_terreno() -> void:
	var n := Dati.lato_h - 1
	var passo := Dati.passo_h
	var h := Dati.altezze
	var lato := Dati.lato_h
	var pezzi := int(ceil(float(n) / CELLE_PER_PEZZO))
	var indici := {}                    # stessa misura del pezzo → stessi triangoli
	for pj in range(pezzi):
		for pi in range(pezzi):
			var i0 := pi * CELLE_PER_PEZZO
			var j0 := pj * CELLE_PER_PEZZO
			var ni := mini(CELLE_PER_PEZZO, n - i0)
			var nj := mini(CELLE_PER_PEZZO, n - j0)
			var vert := PackedVector3Array()
			var norm := PackedVector3Array()
			for j in range(j0, j0 + nj + 1):
				var riga := j * lato
				var su := maxi(j - 1, 0) * lato
				var giu := mini(j + 1, n) * lato
				var z := -Dati.meta + j * passo
				for i in range(i0, i0 + ni + 1):
					vert.append(Vector3(-Dati.meta + i * passo, h[riga + i], z))
					norm.append(Vector3(h[riga + maxi(i - 1, 0)] - h[riga + mini(i + 1, n)], 2.0 * passo, h[su + i] - h[giu + i]).normalized())
			var misura := Vector2i(ni, nj)
			if not indici.has(misura):
				var ind := PackedInt32Array()
				for j in range(nj):
					for i in range(ni):
						var a := j * (ni + 1) + i
						var c := a + ni + 1
						ind.append_array([a, a + 1, c, a + 1, c + 1, c])
				indici[misura] = ind
			var arr := []
			arr.resize(Mesh.ARRAY_MAX)
			arr[Mesh.ARRAY_VERTEX] = vert
			arr[Mesh.ARRAY_NORMAL] = norm
			arr[Mesh.ARRAY_INDEX] = indici[misura]
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			var mi := MeshInstance3D.new()
			mi.name = "Terreno_%d_%d" % [pi, pj]
			mi.mesh = mesh
			mi.material_override = _mat_terreno
			add_child(mi)
			if not await respira(0.7 * (pj * pezzi + pi + 1.0) / (pezzi * pezzi)):
				return


## Legge un'immagine del progetto. Dall'editor (o dai sorgenti) c'è il file PNG e lo si legge direttamente; negli
## eseguibili esportati e nella versione per il browser il PNG non c'è (l'esportazione tiene solo la risorsa importata):
## lì si prende l'immagine dalla risorsa. Senza questo ripiego il terreno esportato restava senza texture.
static func leggi_immagine(percorso: String) -> Image:
	var img := Image.new()
	if FileAccess.file_exists(percorso):
		var dati := FileAccess.get_file_as_bytes(percorso)
		if not dati.is_empty() and img.load_png_from_buffer(dati) == OK:
			return img
	var t := load(percorso) as Texture2D
	if t != null:
		img = t.get_image()
		if img.is_compressed():
			img.decompress()
		if img.has_mipmaps():
			img.clear_mipmaps()
		if img.get_format() != Image.FORMAT_RGBA8:
			img.convert(Image.FORMAT_RGBA8)
	return img


static func _immagine(percorso: String) -> ImageTexture:
	var img := leggi_immagine(percorso)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## Gli 8 materiali dipinti del terreno: l'atlante 4 x 2 di texture/terreno.png diventa una pila di texture con mipmap.
## `di_notte`: l'atlante ridipinto per la notte, texture/terreno_notte.png (riquadri da 1024). Lo shader del terreno ha
## tutte e due le pile e sfuma dall'una all'altra con l'ora (uniform globale `notte`, messa da tenebra.gd).
static var _strati: Dictionary = {}
static func strati_terreno(di_notte := false) -> Texture2DArray:
	if not _strati.has(di_notte):
		_strati[di_notte] = strati_da(["t0", "t1", "t2", "t3", "t4", "t5", "t6", "t7"], di_notte)
	return _strati[di_notte]


## I due atlanti dei regni si leggono, si tagliano e si riducono in un altro filo mentre si costruisce il resto. Negli
## eseguibili esportati il PNG non c'è e l'immagine va chiesta alla scheda video: lì si fa quando serve, nel filo di sempre.
static var _compito_strati := -1
static func prepara_strati() -> void:
	if _compito_strati < 0 and _strati.size() < 2 and FileAccess.file_exists("res://texture/terreno.png"):
		_compito_strati = WorkerThreadPool.add_task(func() -> void:
			_taglia("t", false)
			_taglia("t", true), false, "atlanti del terreno")


static func strati_pronti() -> bool:
	return _compito_strati < 0 or WorkerThreadPool.is_task_completed(_compito_strati)


## Riquadri degli atlanti già tagliati (con mipmap): «t3» = riquadro 3 di terreno.png, «m5» = riquadro 5 di
## terreno_mappe.png (materiali delle mappe lontane, tools/godot/texture_terreno.py). Di notte «t3» viene da
## terreno_notte.png e «m5» da terreno_mappe_notte.png, se ci sono.
static var _riquadri: Dictionary = {}
static func _riquadro(nome: String, di_notte := false) -> Image:
	if _compito_strati >= 0:
		WorkerThreadPool.wait_for_task_completion(_compito_strati)       # l'altro filo sta scrivendo in _riquadri
		_compito_strati = -1
	var chiave := nome + ("n" if di_notte else "")
	if not _riquadri.has(chiave):
		_taglia(nome.substr(0, 1), di_notte)
	return _riquadri[chiave]


## Taglia un atlante («t» o «m») negli 8 riquadri. Se quello della notte non c'è si usano i riquadri del giorno.
static func _taglia(quale: String, di_notte: bool) -> void:
	var file := "res://texture/terreno.png" if quale == "t" else "res://texture/terreno_mappe.png"
	var coda := "n" if di_notte else ""
	if di_notte:
		var fn := file.replace(".png", "_notte.png")
		if FileAccess.file_exists(fn) or ResourceLoader.exists(fn):
			file = fn
		elif _riquadri.has(quale + "0"):
			for k in range(8):
				_riquadri[quale + str(k) + coda] = _riquadri[quale + str(k)]
			return
	if _riquadri.has(quale + "0" + coda):
		return
	var atl := leggi_immagine(file)
	var lato := atl.get_width() / 4
	for k in range(8):
		var im := atl.get_region(Rect2i((k % 4) * lato, (k / 4) * lato, lato, lato))
		im.generate_mipmaps()
		_riquadri[quale + str(k) + coda] = im


## Quali strati di una pila non hanno un verso (erba, terra, muschio, foglie; non le onde della sabbia né i corsi di pietre): un
## bit per strato, per `giranti` in terreno.gdshader. Otto posti più su, un bit per l'arenaria, che è a corsi orizzontali.
static func senza_verso(nomi: Array) -> int:
	var out := 0
	for i in range(nomi.size()):
		if String(nomi[i]) in ["t0", "t1", "t2", "t4", "m0", "m1", "m2", "m6", "m7"]:
			out |= 1 << i
		elif String(nomi[i]) == "m5":
			out |= 256 << i
	return out


## Pila di 8 materiali scelti fra i due atlanti (l'ordine è quello dei pesi in terreno.gdshader).
static func strati_da(nomi: Array, di_notte := false) -> Texture2DArray:
	var lista: Array[Image] = []
	for n in nomi:
		lista.append(_riquadro(String(n), di_notte))
	# i riquadri di una pila devono avere lo stesso lato (l'atlante della notte è a 1024, quello delle mappe a 512)
	var lato := 1 << 30
	for im in lista:
		lato = mini(lato, im.get_width())
	for i in range(lista.size()):
		if lista[i].get_width() != lato:
			var piccola := lista[i].duplicate() as Image
			piccola.clear_mipmaps()
			piccola.resize(lato, lato, Image.INTERPOLATE_LANCZOS)
			piccola.generate_mipmaps()
			lista[i] = piccola
	var t := Texture2DArray.new()
	t.create_from_images(lista)
	return t


static var _onde: NoiseTexture2D


## Dà a uno shader d'acqua (fondale.gdshaderinc) le quote del terreno sotto e la texture delle onde (una per tutti).
static func passa_quote(m: ShaderMaterial, altezze: PackedFloat32Array, lato: int, origine: Vector2, passo: float) -> void:
	if altezze.size() < lato * lato or lato <= 0:
		return
	if _onde == null:
		var fn := FastNoiseLite.new()
		fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		fn.frequency = 0.014
		fn.fractal_octaves = 4
		_onde = NoiseTexture2D.new()
		_onde.width = 256
		_onde.height = 256
		_onde.seamless = true
		_onde.as_normal_map = true
		_onde.bump_strength = 6.0
		_onde.generate_mipmaps = true
		_onde.noise = fn
	m.set_shader_parameter("onde", _onde)
	m.set_shader_parameter("altezze", ImageTexture.create_from_image(Image.create_from_data(lato, lato, false, Image.FORMAT_RF, altezze.to_byte_array())))
	m.set_shader_parameter("quote_origine", origine)
	m.set_shader_parameter("quote_passo", passo)
	m.set_shader_parameter("quote_lato", float(lato))


func _acqua() -> void:
	var mi := MeshInstance3D.new()
	mi.name = "Acqua"
	var p := PlaneMesh.new()
	p.size = Vector2(1400, 1400)
	mi.mesh = p
	var m := ShaderMaterial.new()
	m.shader = preload("res://shader/acqua.gdshader")
	passa_quote(m, Dati.altezze, Dati.lato_h, Vector2(-Dati.meta, -Dati.meta), Dati.passo_h)
	m.render_priority = -10         # prima di tutto ciò che è trasparente: il «fondo» delle figure di luce (Copia, Tecniche.scolpita) ci farebbe un buco
	mi.material_override = m
	mi.position.y = -0.05
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


# ------------------------------------------------------------------ vegetazione
const NATURA := "res://modelli/natura.glb"
const TINTE := {
	"pino": [Color(0.85, 1.0, 0.85), Color(1.0, 1.05, 0.9), Color(0.9, 1.0, 1.0)],
	"ciliegio": [Color(1, 1, 1), Color(1.05, 0.95, 1), Color(0.95, 0.92, 0.98)],
	"acero": [Color(1, 1, 1), Color(1.1, 1.0, 0.8), Color(0.9, 0.85, 0.85)],
	"bambu": [Color(1, 1, 1), Color(0.9, 1.05, 0.9)],
	"cespuglio": [Color(1, 1, 1), Color(1.1, 1.05, 0.85), Color(0.85, 1, 0.95)],
}


func _vegetazione() -> void:
	var scena := load(NATURA) as PackedScene         # (non in un altro filo: vedi Personaggio.prepara)
	if scena == null:
		push_warning("natura.glb non importato: apri il progetto nell'editor una volta.")
		return
	var radice := scena.instantiate()
	var forme := {}
	for n in radice.find_children("*", "MeshInstance3D", true, false):
		forme[String(n.name)] = (n as MeshInstance3D).mesh
	radice.free()
	var chioma := ShaderMaterial.new()
	chioma.shader = preload("res://shader/chioma.gdshader")
	var corteccia := ShaderMaterial.new()
	corteccia.shader = preload("res://shader/corteccia.gdshader")
	var roccia := Rupi.materia("", _mat_terreno, Rupi.MASSI)
	var liste: Dictionary = Dati.gioco.vegetazione
	for specie in TINTE:
		var arr: Array = liste.get(specie, [])
		if arr.is_empty():
			continue
		var vista := 130.0 if specie == "cespuglio" else 240.0
		_semina(forme.get(specie + "_tronco"), corteccia, arr, 1.0, 0.0, [], specie != "cespuglio", minf(vista, 170.0))
		_semina(forme.get(specie + "_chioma"), chioma, arr, 1.0, 0.0, TINTE[specie], true, vista)
		if not await respira():
			return
	var rocce: Array = liste.get("roccia", [])
	for v in range(3):
		var parte := []
		for i in range(rocce.size()):
			if i % 3 == v:
				parte.append(rocce[i])
		_semina(Rupi.forma("masso_%d" % (v + 1)), roccia, parte, 1.1, 0.15, [], true, 190.0)


## Le piante si dividono in zolle di ZOLLA metri: così quelle fuori vista o lontane non vengono disegnate
## (prima ogni specie era un blocco unico, disegnato sempre per intero anche nelle ombre). Usata anche dalle mappe lontane.
const ZOLLA := 64.0

func _semina(forma: Mesh, materiale: Material, tutte: Array, scala: float, alza: float, tinte: Array, ombra: bool, vista := 240.0) -> void:
	semina(self, forma, materiale, tutte, scala, alza, tinte, ombra, vista)


static func semina(genitore: Node3D, forma: Mesh, materiale: Material, tutte: Array, scala: float, alza: float, tinte: Array, ombra: bool, vista := 240.0) -> void:
	if forma == null or tutte.is_empty():
		return
	var zolle := {}
	for e in tutte:
		var chiave := Vector2i(int(floor(float(e[0]) / ZOLLA)), int(floor(float(e[2]) / ZOLLA)))
		if not zolle.has(chiave):
			zolle[chiave] = []
		zolle[chiave].append(e)
	for chiave in zolle:
		_semina_zolla(genitore, forma, materiale, zolle[chiave], scala, alza, tinte, ombra, vista)


static func _semina_zolla(genitore: Node3D, forma: Mesh, materiale: Material, arr: Array, scala: float, alza: float, tinte: Array, ombra: bool, vista: float) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not tinte.is_empty()
	mm.mesh = forma
	mm.instance_count = arr.size()
	for i in range(arr.size()):
		var e: Array = arr[i]
		var s: float = float(e[3]) * scala
		var base := Basis(Vector3.UP, float(e[4])).scaled(Vector3(s, s, s))
		mm.set_instance_transform(i, Transform3D(base, Vector3(e[0], float(e[1]) + alza, e[2])))
		if mm.use_colors:
			mm.set_instance_color(i, tinte[i % tinte.size()])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = materiale
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if ombra else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = vista
	mi.visibility_range_end_margin = 12.0
	genitore.add_child(mi)


# ------------------------------------------------------------------ villaggi
func _villaggio(kid: String) -> void:
	var k: Dictionary = Dati.KINGDOMS[kid]
	var f: Dictionary = Dati.gioco.villaggi[kid]
	var disp: Dictionary = Dati.gioco.VILLAGE_LAYOUT
	var tetto_col := Dati.colore(k.roof)
	var accento := Dati.colore(k.hex)
	var y0 := float(Dati.costanti.VILLAGE_HEIGHT)
	var radice := Node3D.new()
	radice.name = "Villaggio_" + kid
	radice.position = Vector3(f.x, y0, f.z)
	radice.rotation.y = f.a

	# (la radice entra nella scena solo alla fine, già fusa: aggiungere al volo un migliaio di pezzi costa di più)
	for b in disp.buildings:
		var ruotata := absf(absf(float(b.face)) - PI / 2.0) < 0.1
		var w: float = b.d if ruotata else b.w
		var d: float = b.w if ruotata else b.d
		var m: Node3D
		match String(b.kind):
			"pagoda": m = Edifici.pagoda(float(b.w) - 1.0, tetto_col, accento)
			"forge": m = Edifici.fucina(w, d, tetto_col, accento)
			"hall": m = Edifici.casa(w, d, tetto_col, 3.2, 2.8, accento)
			_: m = Edifici.casa(w, d, tetto_col, 2.8, 2.4, accento)
		m.position = Vector3(b.x, 0, b.z)
		m.rotation.y = float(b.face)
		radice.add_child(m)
		if not await respira(0.1):
			radice.free()
			return

	var teli := {"armi": Color(0.62, 0.16, 0.14), "erbe": Color(0.20, 0.46, 0.26)}
	for s in disp.stalls:
		var banco := Edifici.bancarella(teli.get(String(s.role), accento), String(s.role))
		banco.position = Vector3(s.x, 0, s.z)
		radice.add_child(banco)

	# piazza: lastricato con cordolo e, al posto del pozzo (stesso ostacolo), un elemento diverso per regno
	var piazza := Vector3(disp.well.x, 0, disp.well.z)
	Edifici.piazzale(6.5, piazza, radice)
	var cp := Edifici.centro_piazza(kid, accento)
	cp.position = piazza
	radice.add_child(cp)

	for l in disp.lanterns:
		var lan := Edifici.lanterna(true)
		lan.position = Vector3(l[0], 0, l[1])
		radice.add_child(lan)

	# altarino, campana e albero dei desideri (shared/world.js VILLAGE_LAYOUT.elementi): rivolti verso la piazza
	for e in disp.get("elementi", []):
		var el := Edifici.elemento(String(e.tipo), tetto_col, accento)
		if el != null:
			el.position = Vector3(float(e.x), 0, float(e.z))
			el.rotation.y = atan2(-float(e.x), -float(e.z))
			radice.add_child(el)

	# mura: un tratto per ogni angolo esportato (le porte sono i vuoti)
	var R := float(Dati.costanti.WALL_RADIUS)
	var passo_ang := TAU / 64.0
	for a in Dati.gioco.mura:
		var tr := Edifici.tratto_mura(R * passo_ang + 0.25, tetto_col)
		tr.position = Vector3(sin(a) * R, 0, cos(a) * R)
		tr.rotation.y = a
		radice.add_child(tr)
		if not await respira(0.3):
			radice.free()
			return
	for a in disp.gates:
		var luce: float = R * float(disp.gateHalf) * 2.0 + 1.2
		var p := Edifici.porta(luce, tetto_col, accento)
		p.position = Vector3(sin(a) * R, 0, cos(a) * R)
		p.rotation.y = a
		radice.add_child(p)

	_dettagli_villaggio(radice, kid, disp, tetto_col, accento)
	# stendardi del regno ai lati della piazza
	for sx in [-1.0, 1.0]:
		Edifici.gonfalone(Vector3(sx * 10.5, 0, 36.5), 6.4, accento, radice, 1.15, 4.0, 0.06, 1.0, sx)
	# centinaia di pezzi (travi, muri, coppi) diventano poche mesh, una per materiale
	if await respira(0.45):
		await Edifici.fondi(radice, 330.0, respira)
	if annulla:
		radice.free()
	else:
		add_child(radice)


## Torri, lanterne appese, merci e alberi in vaso. Tutto sta sopra ostacoli che il server conosce già (mura, case)
## o in alto: niente di nuovo blocca la vista dove si cammina liberamente.
func _dettagli_villaggio(radice: Node3D, kid: String, disp: Dictionary, tetto_col: Color, accento: Color) -> void:
	var R := float(Dati.costanti.WALL_RADIUS)
	var mura: Array = Dati.gioco.mura
	# torri: ai lati di ogni porta (sui primi tratti di mura) e qualcuna lungo il giro; centrate su un tratto (raggio ≤ 2 m)
	var torri: Array = []
	for g in disp.gates:
		for s in [-1.0, 1.0]:
			torri.append([_angolo_mura(mura, float(g) + s * 0.25), 8.6])
	for a in [0.74, -0.74, 3.09]:
		torri.append([_angolo_mura(mura, a), 7.4])
	for t in torri:
		var a: float = t[0]
		var tr := Edifici.torre(t[1], tetto_col, accento)
		tr.position = Vector3(sin(a) * R, 0, cos(a) * R)
		tr.rotation.y = a
		radice.add_child(tr)
		for lato in [0.0, PI]:
			var faccia := Node3D.new()
			faccia.rotation.y = lato
			tr.add_child(faccia)
			Edifici.stendardo(Vector3(0, float(t[1]) - 1.9, 1.98), 2.6, accento, faccia)
	# fili di lanterne di carta fra le gronde delle case (sopra la testa)
	var colori := [Edifici.CARTA, accento.lerp(Color(1, 0.95, 0.85), 0.35)]
	var case_x := 18.4
	for z in [14.0, -11.0]:
		Edifici.filo_lanterne(Vector3(-case_x + 1.2, 3.35, z), Vector3(case_x - 1.2, 3.35, z), 7, colori, radice, 0.45, 2)
	for sx in [-1.0, 1.0]:
		Edifici.filo_lanterne(Vector3(sx * (case_x - 1.0), 3.35, -5.0), Vector3(sx * (case_x - 1.0), 3.35, 8.0), 4, colori, radice, 0.35, 1)
	# casse, botti e alberi in vaso a ridosso delle mura, dentro l'ostacolo dei tratti (fra 38 e 39,2 m dal centro)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(kid)
	var k := 0
	for a in [0.5, -0.5, 1.0, -1.0, 2.05, -2.05, 2.7, -2.7, 2.85, -2.85]:
		var dir := Vector3(sin(a), 0, cos(a))
		var lat := Vector3(cos(a), 0, -sin(a))
		var c := dir * 38.75
		match k % 3:
			0:
				Edifici.cassa(c - lat * 0.55, 0.8, a + rng.randf_range(-0.2, 0.2), radice)
				Edifici.botte(c + lat * 0.5, radice)
				Edifici.cassa(c - lat * 0.55 + Vector3(0, 0.64, 0), 0.55, a + rng.randf_range(-0.5, 0.5), radice)
			1:
				Edifici.albero_vaso(c, rng.randi(), radice)
			_:
				Edifici.botte(c - lat * 0.45, radice)
				Edifici.botte(c + lat * 0.4, radice)
				Edifici.cassa(c + lat * 1.3, 0.75, a, radice)
		k += 1
	# aiuole di fiori che di notte si accendono, a ridosso delle mura (stessa fascia d'ostacolo), nei colori del regno
	var fiori := MultiMesh.new()
	fiori.transform_format = MultiMesh.TRANSFORM_3D
	fiori.use_colors = true
	fiori.mesh = Tenebra.mesh_fiori()
	var angoli := [0.36, -0.36, 0.86, -0.86, 1.2, -1.2, 1.85, -1.85, 2.25, -2.25, 2.55, -2.55, 3.0, -3.0]
	fiori.instance_count = angoli.size() * 3
	var tinte: Array[Color] = [accento.lerp(Color(1, 0.6, 0.9), 0.35), Color(0.65, 0.45, 1.0), Color(0.5, 0.75, 1.0)]
	for i in range(angoli.size()):
		var a: float = angoli[i]
		for j in range(3):
			var a2: float = a + (j - 1) * 0.021
			var r := 38.6 + 0.35 * sin(float(i * 3 + j) * 2.4)
			var t: Color = tinte[(i + j) % 3]
			fiori.set_instance_transform(i * 3 + j, Transform3D(Basis(Vector3.UP, float(i * 7 + j) * 1.3).scaled(Vector3.ONE * (0.8 + 0.25 * j)), Vector3(sin(a2) * r, -0.04, cos(a2) * r)))
			fiori.set_instance_color(i * 3 + j, Color(t.r, t.g, t.b, 0.35))
	var mi_fiori := MultiMeshInstance3D.new()
	mi_fiori.multimesh = fiori
	mi_fiori.material_override = Tenebra.materia_fiori()
	mi_fiori.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	radice.add_child(mi_fiori)


## L'angolo di un tratto di mura più vicino ad «a» (le torri stanno sugli ostacoli dei tratti).
static func _angolo_mura(mura: Array, a: float) -> float:
	var meglio := a
	var d := INF
	for m in mura:
		var x := absf(angle_difference(float(m), a))
		if x < d:
			d = x
			meglio = float(m)
	return meglio


# ------------------------------------------------------------------ altopiano centrale
func _altopiano() -> void:
	# «Altopiano delle Spade Spezzate»: un cerchio di grandi lame di pietra piantate nel terreno.
	var c: Dictionary = Dati.costanti.CENTER
	var pietra := ShaderMaterial.new()
	pietra.shader = preload("res://shader/roccia.gdshader")
	for i in range(9):
		var a := TAU * i / 9.0 + 0.3
		var r := 22.0 + (i % 3) * 2.5
		var x: float = float(c.x) + cos(a) * r
		var z: float = float(c.z) + sin(a) * r
		var h := 7.0 + (i * 37 % 5) * 1.3
		var lama := MeshInstance3D.new()
		var b := PrismMesh.new()
		b.size = Vector3(1.6, h, 0.5)
		lama.mesh = b
		lama.material_override = pietra
		lama.position = Vector3(x, Dati.altezza(x, z) + h * 0.42, z)
		lama.rotation = Vector3(0.12 * sin(i * 2.1), a, 0.18 * cos(i * 1.7))
		add_child(lama)
