class_name Incursione
extends Node3D
## Quello che si vede di uno scontro con un Esattore: le forme che ardono a terra prima del colpo, le mani che calano, i registri che girano come lancette, la candela nel buio, le parole
## di Kotoba, chi c'è e chi è a terra. Non decide niente: esegue i messaggi `inc` di server/incursioni.js. Lo crea gioco.gd quando il server apre un'arena (`dg_start` con `inc`).
## Le coordinate dei messaggi sono quelle dell'arena: questo nodo sta nella sua origine.

const TINTE := {          # colore, cuore, fondo
	"omote": [Color(1.0, 0.24, 0.05), Color(1.0, 0.80, 0.42), Color(0.050, 0.006, 0.004)],
	"nanashi": [Color(0.16, 0.86, 0.30), Color(0.82, 1.0, 0.70), Color(0.002, 0.014, 0.008)],
	"kotoba": [Color(1.0, 0.52, 0.12), Color(1.0, 0.92, 0.62), Color(0.040, 0.018, 0.006)],
	"tegata": [Color(1.0, 0.13, 0.05), Color(1.0, 0.78, 0.56), Color(0.040, 0.004, 0.004)],
	"aghi": [Color(0.86, 0.10, 0.10), Color(1.0, 0.86, 0.80), Color(0.030, 0.004, 0.006)],
	"parola": [Color(0.96, 0.78, 0.36), Color(1.0, 0.96, 0.80), Color(0.030, 0.022, 0.008)],
}
## La Firma di Sangue: chiunque sia, quello che arde a terra è rosso. Restano del loro colore solo gli aghi e il cerchio delle parole.
const TINTA_SANGUE := [Color(1.0, 0.055, 0.045), Color(1.0, 0.62, 0.50), Color(0.055, 0.002, 0.003)]
const FERITO := Color(0.95, 0.20, 0.14)

var gioco                                 # Gioco
var id := "omote"
var sangue := false
var alza := 0.0                           # di quanto la visuale guarda più in alto (gioco._visuale)
var arretra := 0.0                        # … e di quanto sta più indietro
var stato := {}
var dati := {}
var colosso: Esattori
var _corpo: Entita
var _zone := {}                           # numero → {nodo, mat, fiamme, da, ms, m, colpito}
var _pozze: Array = []                    # [nodo, materiale, da, ms]
var _scoppi: Array = []                   # [MultiMeshInstance3D, posti, da, durata, alta]
var _schegge: MultiMeshInstance3D
var _pezzi: Array = []                    # [posizione, velocità, giro, asse, misura, vita]
var _mani: Array = []                     # [nodo, da, ms, x, z, tipo]
var _raggi := {}
var _luce := {}
var _fili := {}                           # chi → [cilindro, id del doppio]
var _bordo: Node3D
var _pioggia: CPUParticles3D = null
var _copione: Array = []                  # il canovaccio di Omote mentre lo mostra: [[maschera, nome], …], da quando e ogni quanto
var _spinta: Array = []
var _strato: CanvasLayer
var _tela: Control
var _ordine := {}                         # la parola di Kotoba: {ordine, dice, bugia, da, ms}
var _grande := {}                         # scritta grande che passa: {t, sotto, da, ms, col}
var _riga := ""                           # che maschera porta, che nome sta leggendo
var _riga_col := Color.WHITE
var _conto := {}                          # quello che sta per finire (la lettura, l'ultimo rintocco): {t, da, ms}
var _occhi := {}                          # lo sguardo: {da, ms}
var _bianco := 0.0
var _finita := false
var _esci: Button
var _pende := {}                          # inchino e barcollii del colosso: {da, ms, d, quanto}
var _prima := Transform3D.IDENTITY
var _t := 0.0
var _piano: PlaneMesh


static func crea(g, quale: String, origine: Vector2, col_sangue := false) -> Incursione:
	var i := Incursione.new()
	i.gioco = g
	i.id = quale
	i.sangue = col_sangue
	i.dati = Dati.gioco.INCURSIONI[quale]
	i.position = Vector3(origine.x, 0, origine.y)
	return i


func _ready() -> void:
	_piano = PlaneMesh.new()
	_piano.size = Vector2(70, 70)
	alza = {"omote": 4.2, "nanashi": 3.4, "kotoba": 5.2, "tegata": 4.8}[id]
	arretra = {"omote": 3.5, "nanashi": 3.0, "kotoba": 4.0, "tegata": 4.0}[id]
	_strato = CanvasLayer.new()
	_strato.layer = 6
	add_child(_strato)
	_tela = Control.new()
	_tela.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tela.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tela.draw.connect(_disegna)
	_strato.add_child(_tela)
	_schegge = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _blocco()
	mm.instance_count = 160
	mm.visible_instance_count = 0
	_schegge.multimesh = mm
	_schegge.material_override = Antico.materia(true)
	_schegge.custom_aabb = AABB(Vector3(-40, -10, -40), Vector3(80, 40, 80))
	add_child(_schegge)
	gioco.yaw = PI
	gioco.pitch = 0.17
	gioco.distanza = maxf(gioco.distanza, 12.0)
	if gioco.me != null:
		gioco.me.r = 0.0
	scritta(String(dati.chi).to_upper(), "hai firmato col sangue: nessuno risponde per te" if sangue else String(dati.soprannome), 4600, _tinta()[0])
	if sangue:
		_piove()
	Suoni.suona("esattore_buio", -4.0)


func _exit_tree() -> void:
	if gioco != null and gioco.hud != null:
		gioco.hud.targhette.senza_nomi = false


func _tinta(st := "") -> Array:
	if sangue and not st in ["aghi", "parola"]:
		return TINTA_SANGUE
	return TINTE.get(st if st != "" else id, TINTE[id])


## L'orologio dello scontro è quello del server, lo stesso di `Gioco.ora`. Non `Gesti.ora`: quello si ferma a ogni colpo pesante (il fermo-immagine rallenta il client, non il server), e in una mossa
## lunga il ritardo si sommava: nella conta di Tegata si veniva visti prima che si voltasse. Nei filmati a passo lo tiene AlPasso.
static func ora() -> float:
	return AlPasso.ora if AlPasso.ora >= 0.0 else float(Time.get_ticks_msec())


func scritta(t: String, sotto: String, ms: int, col: Color) -> void:
	_grande = {"t": t, "sotto": sotto, "da": ora(), "ms": ms, "col": col}


# ------------------------------------------------------------------ messaggi
func messaggio(m: Dictionary) -> void:
	match String(m.k):
		"stato": _su_stato(m)
		"zona": _su_zona(m)
		"pozza": _su_pozza(m)
		"pulisci": _pulisci()
		"fase":
			if String(m.nome) != "":
				scritta(String(m.nome).to_upper(), "", 3000, _tinta()[1])
				Suoni.suona("esattore_" + id, -2.0)
				gioco.fx.scuoti(1.0)
				if colosso != null:
					colosso.parla(3.0)
		"gesto": _su_gesto(m)
		"faccia": _su_faccia(m)
		"canovaccio":
			_copione = [m.v, m.nomi, ora(), float(m.ms)]
			Suoni.suona("esattore_voce", -4.0, 1.25)
		"recita":
			_copione = []
			scritta("A MEMORIA", "le stesse mosse, nello stesso ordine", 1500, Color(1.0, 0.86, 0.72))
			Suoni.suona("esattore_rintocco", -6.0, 1.7)
		"sguardo":
			_occhi = {"da": ora(), "ms": float(m.ms)}
			scritta("GIRATI", "sta per aprire gli occhi", int(m.ms), Color(1.0, 0.86, 0.84))
		"spinta":
			_spinta = [Vector2(gioco.me.x, gioco.me.z), Vector2(float(m.x), float(m.z)), ora(), float(m.ms)]
			gioco.stordito_fino = gioco.ora() + float(m.ms)
			gioco.fx.scuoti(0.7)
		"filo": _su_filo(m)
		"nomi": gioco.hud.targhette.senza_nomi = int(m.v) == 1
		"chiama":
			var mio: bool = gioco.me != null and int(m.s) == gioco.me.id
			scritta(String(m.n).to_upper(), "è il tuo nome: via dagli altri!" if mio else "Nanashi lo sta chiamando: stagli lontano", 2600, _tinta()[1] if mio else _tinta()[0])
			Suoni.suona("esattore_voce", -6.0, 1.0)
		"legge":
			_riga = ""
			_conto = {"t": "Sta leggendo «%s»" % m.n, "da": ora(), "ms": float(m.ms)} if String(m.n) != "" else {}
			_riga_col = _tinta()[1]
			if String(m.n) != "":
				scritta(String(m.n).to_upper(), "spezzate la sua tavoletta, e solo quella", 3200, _tinta()[0])
		"fiato": _conto = {"t": "L'ultimo rintocco: abbattetelo prima", "da": ora(), "ms": float(m.ms)}
		"raggi": _su_raggi(m)
		"luce": _su_luce(m)
		"parola": _su_parola(m)
		"batti":
			if colosso != null:
				colosso.batti()
			Suoni.suona("esattore_rintocco", 0.0, 1.0)
			gioco.fx.scuoti(1.1)
		"bordo": _su_bordo(m)
		"caduto": gioco.detto_caduto = String(m.m)
		"vinta": _su_vinta(m)


## Piove sangue, piano: gocce lunghe che cadono dritte attorno a chi guarda.
func _piove() -> void:
	var c := CPUParticles3D.new()
	c.name = "Pioggia"
	c.amount = 260
	c.lifetime = 1.5
	c.preprocess = 1.5
	c.local_coords = false
	c.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	c.emission_box_extents = Vector3(22, 0.5, 22)
	c.direction = Vector3(0.04, -1, 0.02)
	c.spread = 1.5
	c.gravity = Vector3(0, -6, 0)
	c.initial_velocity_min = 9.0
	c.initial_velocity_max = 12.0
	var q := BoxMesh.new()
	q.size = Vector3(0.018, 0.42, 0.018)
	c.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.50, 0.012, 0.014)
	c.material_override = m
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(c)
	_pioggia = c


func _su_stato(m: Dictionary) -> void:
	stato = m
	if int(m.f) < 2 and _bordo != null:
		_bordo.queue_free()
		_bordo = null


func _pulisci() -> void:
	for k in _zone.keys():
		(_zone[k].nodo as Node3D).queue_free()
	_zone.clear()
	for q in _pozze:
		(q[0] as Node3D).queue_free()
	_pozze.clear()
	for q in _mani:
		(q[0] as Node3D).queue_free()
	_mani.clear()
	_via_raggi()
	_via_luce()
	for k in _fili.keys():
		(_fili[k][0] as Node3D).queue_free()
	_fili.clear()
	_ordine = {}
	_copione = []
	_occhi = {}
	_conto = {}
	_riga = ""
	gioco.hud.targhette.senza_nomi = false
	if _bordo != null:
		_bordo.queue_free()
		_bordo = null


# ------------------------------------------------------------------ le forme a terra
func _materiale(m: Dictionary, st: String) -> ShaderMaterial:
	var q := ShaderMaterial.new()
	q.shader = load("res://shader/antico_zona.gdshader")
	var c := _tinta(st)
	q.set_shader_parameter("colore", c[0])
	q.set_shader_parameter("cuore", c[1])
	q.set_shader_parameter("fondo", c[2])
	var r: Array = gioco.cripta.pianta.stanze[0].r
	q.set_shader_parameter("arena", Vector4(float(r[0]), float(r[1]), float(r[2]), float(r[3])))
	q.set_shader_parameter("tondo", float(gioco.cripta.pianta.get("tondo", 0)))
	_scrivi_forma(q, m)
	return q


func _scrivi_forma(q: ShaderMaterial, m: Dictionary) -> void:
	var x := float(m.get("x", 0))
	var z := float(m.get("z", 0))
	match String(m.f):
		"cerchio", "anello":
			q.set_shader_parameter("forma", 0)
			q.set_shader_parameter("dove", Vector4(x, z, 0, 0))
			q.set_shader_parameter("raggi", Vector2(float(m.get("da", 0)), float(m.r)))
		"settore":
			q.set_shader_parameter("forma", 1)
			q.set_shader_parameter("dove", Vector4(x, z, float(m.a), float(m.ap)))
			q.set_shader_parameter("raggi", Vector2(float(m.get("da", 0)), float(m.r)))
		"striscia":
			q.set_shader_parameter("forma", 2)
			q.set_shader_parameter("dove", Vector4(x, z, float(m.get("a", 0)), float(m.w)))
			q.set_shader_parameter("raggi", Vector2(0, float(m.l)))
		"mano":
			q.set_shader_parameter("forma", 4)
			q.set_shader_parameter("dove", Vector4(x, z, float(m.a), float(m.get("s", 1))))
			q.set_shader_parameter("raggi", Vector2(0, float(m.r)))
		"salvo":
			q.set_shader_parameter("forma", 3)
			var p := PackedVector4Array()
			for i in range(4):
				var l: Array = m.punti
				p.append(Vector4(float(l[i][0]), float(l[i][1]), float(l[i][2]), 1.0) if i < l.size() else Vector4.ZERO)
			q.set_shader_parameter("punti", p)


## Come `dentroForma` di shared/incursioni.js: per sapere dove far saltare il pavimento.
static func dentro(m: Dictionary, x: float, z: float) -> bool:
	if String(m.f) == "salvo":
		for q in m.punti:
			if Vector2(x - float(q[0]), z - float(q[1])).length() < float(q[2]):
				return false
		return true
	var dx := x - float(m.x)
	var dz := z - float(m.z)
	if String(m.f) == "mano":
		return da_mano(m, x, z) < 0.0
	if String(m.f) == "striscia":
		var s := sin(float(m.get("a", 0)))
		var c := cos(float(m.get("a", 0)))
		return absf(dx * s + dz * c) < float(m.l) and absf(dx * c - dz * s) < float(m.w)
	var d := Vector2(dx, dz).length()
	if d > float(m.r) or d < float(m.get("da", 0)):
		return false
	return String(m.f) != "settore" or absf(angle_difference(float(m.a), atan2(dx, dz))) < float(m.ap)


## Quanto è brutto stare lì nei prossimi due secondi (0 = niente): i segni a terra che stanno per cadere, con un po' di margine. Lo usa chi combatte da sé nelle prove (principale.gd).
func pericolo(x: float, z: float) -> float:
	var v := 0.0
	for q: Dictionary in _zone.values():
		var resta := float(q.ms) - (ora() - float(q.da))
		if resta < -60.0 or resta > 2200.0 or int((q.m as Dictionary).get("chi", 0)) != 0:
			continue
		for d: Vector2 in [Vector2.ZERO, Vector2(0.8, 0), Vector2(-0.8, 0), Vector2(0, 0.8), Vector2(0, -0.8)]:
			if dentro(q.m, x + d.x, z + d.y):
				v += 1.0 + (1.0 if resta < 900.0 else 0.0)
				break
	return v


## Quanto manca al bordo dell'impronta di una mano, in metri (negativo dentro): come `daMano` di shared/incursioni.js.
const DITA := [[-0.30, 0.30, -0.42, 0.98, 0.115], [-0.09, 0.36, -0.10, 1.12, 0.12], [0.13, 0.34, 0.20, 1.04, 0.115], [0.33, 0.24, 0.47, 0.80, 0.10], [-0.36, -0.10, -0.82, 0.28, 0.13]]
static func da_mano(m: Dictionary, x: float, z: float) -> float:
	var s := sin(float(m.get("a", 0)))
	var c := cos(float(m.get("a", 0)))
	var dx := x - float(m.x)
	var dz := z - float(m.z)
	var p := Vector2((dx * c - dz * s) * float(m.get("s", 1)), dx * s + dz * c) / float(m.r)
	var d := (Vector2(p.x / 0.46, (p.y + 0.02) / 0.50).length() - 1.0) * 0.46
	for q: Array in DITA:
		d = minf(d, Geometry2D.get_closest_point_to_segment(p, Vector2(q[0], q[1]), Vector2(q[2], q[3])).distance_to(p) - float(q[4]))
	return d * float(m.r)


func _nel_pavimento(x: float, z: float) -> bool:
	return gioco.cripta.calpestabile(position.x + x, position.z + z, 0.2)


## I punti lungo il bordo di una forma, uno ogni `passo` metri: lì stanno le fiamme.
func _orlo(m: Dictionary, passo := 1.25) -> Array:
	var out := []
	var tondo := func(cx: float, cz: float, r: float, da: float, a: float) -> void:
		var n := maxi(3, int(absf(a - da) * r / passo))
		for i in range(n):
			var g := lerpf(da, a, (i + 0.5) / n)
			out.append(Vector2(cx + sin(g) * r, cz + cos(g) * r))
	match String(m.f):
		"cerchio": tondo.call(float(m.x), float(m.z), float(m.r), 0.0, TAU)
		"mano":                                    # dal centro verso fuori, finché si esce: il contorno del palmo e delle dita
			for i in range(46):
				var g := TAU * i / 46.0
				var l := 0.4
				while l < float(m.r) * 1.35 and da_mano(m, float(m.x) + sin(g) * l, float(m.z) + cos(g) * l) < 0.0:
					l += 0.3
				out.append(Vector2(float(m.x) + sin(g) * l, float(m.z) + cos(g) * l))
		"anello":
			tondo.call(float(m.x), float(m.z), float(m.r), 0.0, TAU)
			tondo.call(float(m.x), float(m.z), float(m.da), 0.0, TAU)
		"settore":
			var a := float(m.a)
			var ap := float(m.ap)
			tondo.call(float(m.x), float(m.z), float(m.r), a - ap, a + ap)
			for s: float in [-1.0, 1.0]:
				var v := Vector2(sin(a + ap * s), cos(a + ap * s))
				for i in range(int(float(m.r) / passo)):
					out.append(Vector2(float(m.x), float(m.z)) + v * (i + 0.5) * passo)
		"striscia":
			var s := sin(float(m.get("a", 0)))
			var c := cos(float(m.get("a", 0)))
			var l := float(m.l)
			var w := float(m.w)
			for i in range(int(l * 2.0 / passo)):
				for q: float in [-w, w]:
					var k := -l + (i + 0.5) * passo
					out.append(Vector2(float(m.x) + s * k + c * q, float(m.z) + c * k - s * q))
			for i in range(int(w * 2.0 / passo)):
				for q: float in [-l, l]:
					var k := -w + (i + 0.5) * passo
					out.append(Vector2(float(m.x) + s * q + c * k, float(m.z) + c * q - s * k))
		"salvo":
			for q in m.punti:
				tondo.call(float(q[0]), float(q[1]), float(q[2]), 0.0, TAU)
	return out.filter(func(p: Vector2) -> bool: return _nel_pavimento(p.x, p.y))


func _fiamme(posti: Array, tinta: Color, alta: float, dove: Node3D) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = QuadMesh.new()
	mm.instance_count = posti.size()
	for i in range(posti.size()):
		var p: Vector2 = posti[i]
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * alta * (0.65 + 0.7 * fposmod(i * 0.618, 1.0))), Vector3(p.x, 0.02, p.y)))
		mm.set_instance_color(i, tinta)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = Antico.fiamma()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dove.add_child(mi)
	return mi


func _colore_fiamma(st: String) -> Color:
	return Color(1, 0.7, 0.4, 0.0) if st in ["omote", "kotoba", "tegata", "macerie"] else Color(_tinta(st)[0], 1.0)


func _su_zona(m: Dictionary) -> void:
	var st := String(m.get("st", id))
	var n := Node3D.new()
	add_child(n)
	var mi := MeshInstance3D.new()
	mi.mesh = _piano
	var mat := _materiale(m, st)
	mi.material_override = mat
	mi.position.y = 0.035 + 0.0015 * (int(m.id) % 12)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)
	var fi: MultiMeshInstance3D = null
	if int(m.get("chi", 0)) == 0:
		fi = _fiamme(_orlo(m), Color(1.0, 0.86, 0.45, 1.0) if String(m.f) == "salvo" else _colore_fiamma(st), 0.55, n)
	else:                                                      # quella che segue qualcuno: le fiamme girano con lei
		var giro := m.duplicate()
		giro["x"] = 0.0
		giro["z"] = 0.0
		var posti := []
		for i in range(26):
			posti.append(Vector2(sin(TAU * i / 26.0), cos(TAU * i / 26.0)) * float(m.r))
		fi = _fiamme(posti, _colore_fiamma(st), 0.55, n)
	_zone[int(m.id)] = {"nodo": n, "mat": mat, "fiamme": fi, "da": ora(), "ms": float(m.ms), "m": m, "colpito": 0.0}
	if st != "parola":
		Suoni.qui("esattore_buio", global_position + Vector3(float(m.get("x", 0)), 1, float(m.get("z", 0))), -13.0, 1.5, 1)


func _muovi_zone() -> void:
	for k in _zone.keys():
		var z: Dictionary = _zone[k]
		var t: float = (ora() - float(z.da)) / float(z.ms)
		var mat: ShaderMaterial = z.mat
		if int(z.m.get("chi", 0)) != 0 and t < 1.0:
			var e := _chi(int(z.m.chi))
			if e != null:
				z.m["x"] = e.x - position.x
				z.m["z"] = e.z - position.z
				_scrivi_forma(mat, z.m)
				if z.fiamme != null:
					(z.fiamme as Node3D).position = Vector3(float(z.m.x), 0, float(z.m.z))
		if t < 1.0:
			mat.set_shader_parameter("quanto", t)
			if z.fiamme != null:
				(z.fiamme as Node3D).scale.y = 1.0
				(z.fiamme as MultiMeshInstance3D).transparency = 0.0
		else:
			if float(z.colpito) == 0.0:
				z.colpito = ora()
				_colpo(z.m)
				if z.fiamme != null:
					(z.fiamme as Node3D).visible = false
			var d := (ora() - float(z.colpito)) / 420.0
			mat.set_shader_parameter("quanto", 1.0)
			mat.set_shader_parameter("lampo", maxf(0.0, 1.0 - d * 2.4))
			mat.set_shader_parameter("spento", clampf(d, 0.0, 1.0))
			if d >= 1.0:
				(z.nodo as Node3D).queue_free()
				_zone.erase(k)


## Il colpo: il pavimento salta dove la forma ardeva.
func _colpo(m: Dictionary) -> void:
	var st := String(m.get("st", id))
	if st == "parola":
		return
	var posti := []
	var r: Array = gioco.cripta.pianta.stanze[0].r
	for k in range(260):
		if posti.size() >= 34:
			break
		var x := randf_range(float(r[0]), float(r[2]))
		var z := randf_range(float(r[1]), float(r[3]))
		if m.has("r") and String(m.f) != "salvo":
			var g := randf() * TAU
			var q := sqrt(randf()) * float(m.r)
			x = float(m.x) + sin(g) * q
			z = float(m.z) + cos(g) * q
		if dentro(m, x, z) and _nel_pavimento(x, z):
			posti.append(Vector2(x, z))
	if posti.is_empty():
		return
	var fi := _fiamme(posti, _colore_fiamma(st), 2.7, self)
	_scoppi.append([fi, posti, ora(), 460.0, 2.7])
	for i in range(mini(posti.size(), 22 if _scoppi.size() < 4 else 5)):          # quando cade tutto insieme (le mille mani) bastano pochi sassi a colpo: erano mille disegni
		var p: Vector2 = posti[i]
		_pezzi.append([Vector3(p.x, 0.2, p.y), Vector3(randf_range(-2.5, 2.5), randf_range(5.0, 11.0), randf_range(-2.5, 2.5)), randf() * TAU, Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized(), randf_range(0.18, 0.62), 1.3])
	var mezzo := Vector2.ZERO
	for p in posti:
		mezzo += p
	mezzo /= posti.size()
	var lontano := 0.0
	if gioco.me != null:
		lontano = Vector2(gioco.me.x - position.x - mezzo.x, gioco.me.z - position.z - mezzo.y).length()
	gioco.fx.scuoti(clampf(0.95 - lontano * 0.025, 0.15, 0.95))
	Suoni.qui("forgia" if false else "esattore_rintocco", global_position + Vector3(mezzo.x, 1, mezzo.y), -9.0, 1.9, 2)


func _su_pozza(m: Dictionary) -> void:
	var q := {"f": "cerchio", "x": m.x, "z": m.z, "r": m.r}
	var mi := MeshInstance3D.new()
	mi.mesh = _piano
	var mat := _materiale(q, String(m.get("st", id)))
	mat.set_shader_parameter("chiazza", 1.0)
	mi.material_override = mat
	mi.position.y = 0.028
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_pozze.append([mi, mat, ora(), float(m.ms)])


func _su_bordo(m: Dictionary) -> void:
	if _bordo != null:
		_bordo.queue_free()
	_bordo = Node3D.new()
	add_child(_bordo)
	var posti := []
	if m.has("r"):                                    # il margine di Nanashi: un anello d'inchiostro che arde fino all'orlo dell'isola
		var r := float(m.r)
		var mi := MeshInstance3D.new()
		mi.mesh = _piano
		var mat := _materiale({"f": "anello", "x": 0.0, "z": 0.0, "da": r, "r": 27.5}, id)
		mat.set_shader_parameter("chiazza", 1.0)
		mi.material_override = mat
		mi.position.y = 0.026
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_bordo.add_child(mi)
		for k: float in [0.4, 4.4]:                    # una fila sul margine, bassa e rada: la vista resta libera
			var n := int(TAU * (r + k) / (2.0 if k < 1.0 else 3.6))
			for i in range(n):
				posti.append(Vector2(sin(TAU * i / n), cos(TAU * i / n)) * (r + k))
		_fiamme(posti, Color(_tinta()[0], 1.0), 0.95, _bordo)
		return
	var bx := float(m.x)
	var bz := float(m.z)
	for i in range(26):
		for s: float in [-1.0, 1.0]:
			for k: float in [0.5, 2.4]:
				posti.append(Vector2(s * (bx + k), -18.0 + i * 1.45))
	for i in range(24):
		for k: float in [0.6, 2.4]:
			posti.append(Vector2(-16.0 + i * 1.4, bz - k))
	_fiamme(posti, Color(1, 0.7, 0.4, 0.0), 1.9, _bordo)


# ------------------------------------------------------------------ chi c'è
func _chi(quale: int) -> Entita:
	if gioco.me != null and gioco.me.id == quale:
		return gioco.me
	return gioco.ents.get(quale)


func _cerca_colosso() -> void:
	if not is_instance_valid(colosso):          # se n'è andata (`esci` si toglie da sé): chi la chiede trova niente, non un fantasma
		colosso = null
	if _corpo != null and is_instance_valid(_corpo):
		return
	colosso = null
	for e: Entita in gioco.ents.values():
		if e.tipo == "m" and String(e.info.get("ty", "")) == String(dati.boss) and e.corpo != null and e.corpo.has_meta("esattore"):
			_corpo = e
			colosso = e.corpo.get_meta("esattore")
			_prima = colosso.transform
			colosso.comparsa = 0.02
			colosso.entra(3.2)
			Suoni.suona("esattore_" + id, -1.0)
			gioco.fx.scuoti(0.8)


# ------------------------------------------------------------------ gesti
func _su_gesto(m: Dictionary) -> void:
	var ms := float(m.get("ms", 2000))
	match String(m.g):
		"mani":
			for q in m.a:
				_mano_cala(float(q[0]), 12.0, ms, "striscia", 3.3)
		"mano":
			for q in m.a:
				_mano_cala(float(q[0]), float(q[1]), ms, "tonfo", 4.6)
		"pennello":
			_pennello(float(m.d), ms)
		"inchino":
			_pende = {"da": ora(), "ms": ms, "d": float(m.d), "quanto": 0.42}
		"barcolla":
			_pende = {"da": ora(), "ms": ms, "d": 0.0, "quanto": -0.16, "trema": true}
			gioco.fx.scuoti(1.2)
			Suoni.suona("esattore_faccia", 0.0, 0.5)
		"vento":
			scritta("IL GRAN VENTO", "corri sotto di lui", int(ms), Color(0.92, 0.86, 0.74))
			_vento(ms)
		"ventaglio":
			if colosso != null:
				colosso.parla(1.2)
		"furia":
			scritta("LA SCADENZA", "non aspetta più", 3500, FERITO)
			gioco.fx.scuoti(1.4)
		"litania":
			_bianco = 0.5
			Suoni.suona("esattore_voce", 0.0, 0.5)
		"vittoria":
			scritta("IL CONTO RESTA APERTO", "potete riprovare", 5000, _tinta()[0])
			if colosso != null:
				colosso.parla(4.0)


## Una mano grande quanto una casa che cala dal buio. «striscia»: tocca terra vicino a lui e graffia la corsia fino in fondo; «tonfo»: resta dov'è caduta.
func _mano_cala(x: float, z: float, ms: float, tipo: String, misura: float) -> void:
	var n := Node3D.new()
	add_child(n)
	var mat := SaleEsattori.materia_esa("esa_materia", {"tipo": 1, "colore": Color(0.50, 0.45, 0.38), "oro": Color(0.17, 0.15, 0.145), "acceso": Color(1.0, 0.36, 0.08), "forza": 1.0, "bordo_col": Color(1.0, 0.5, 0.35), "bordo": 0.7, "misura": 1.9, "chiaro": 0.30}) if id == "omote" \
			else SaleEsattori.materia_esa("esa_materia", {"tipo": 4, "chiaro": 0.20, "colore": Color(0.165, 0.148, 0.138), "colore_b": Color(0.270, 0.240, 0.212), "oro": Color(0.42, 0.27, 0.10), "acceso": Color(1.0, 0.56, 0.2), "forza": 1.0, "bordo_col": Color(0.70, 0.62, 0.62), "bordo": 0.45, "misura": 4.0, "grana": 0.8})
	var mi := MeshInstance3D.new()
	mi.mesh = Esattori.forma("mano_aperta")
	mi.material_override = mat
	var dita := Vector3(0, -0.10, -1).normalized()
	var su := (Vector3.DOWN - dita * Vector3.DOWN.dot(dita)).normalized()          # il palmo guarda giù
	mi.basis = Basis(su.cross(dita), su, dita).scaled(Vector3(misura if x > 0.0 else -misura, misura, misura))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)
	n.position = Vector3(x, 26.0, z)
	_mani.append([n, ora(), ms, x, z, tipo, false])


func _muovi_mani() -> void:
	for i in range(_mani.size() - 1, -1, -1):
		var q: Array = _mani[i]
		var n: Node3D = q[0]
		var t: float = ora() - float(q[1]) - float(q[2])          # ms dal momento del colpo (negativi: prima)
		if t < -1000.0:
			n.position.y = lerpf(26.0, 13.0, clampf(1.0 + (t + 1000.0) / 900.0, 0.0, 1.0))
		elif t < 0.0:
			n.position.y = 13.0 + 1.6 * sin((t + 1000.0) / 1000.0 * PI * 0.5) if t < -170.0 else lerpf(1.3, 14.4, pow(-t / 170.0, 1.6))
		elif String(q[5]) == "striscia" and t < 430.0:
			n.position = Vector3(q[3], 1.2, lerpf(float(q[4]), -17.0, pow(t / 430.0, 0.8)))
			gioco.fx.tremore = maxf(gioco.fx.tremore, 0.25)
		elif t < 900.0:
			n.position.y = 1.2
		else:
			n.position.y = 1.2 + pow((t - 900.0) / 700.0, 2.0) * 26.0
			if t > 1600.0:
				n.queue_free()
				_mani.remove_at(i)


func _pennello(d: float, ms: float) -> void:
	var n := Node3D.new()
	add_child(n)
	var mi := MeshInstance3D.new()
	mi.mesh = Esattori.forma("pennello")
	mi.material_override = SaleEsattori.materia_esa("esa_materia", {"tipo": 0, "colore": Color(0.235, 0.155, 0.075), "colore_b": Color(0.110, 0.070, 0.038), "oro": Esattori.OTTONE, "terzo": Color(0.012, 0.012, 0.012), "acceso": _tinta()[0], "bordo_col": Color(0.45, 0.85, 0.60), "bordo": 0.6, "chiaro": 0.10})
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var alto := mi.mesh.get_aabb()
	var k := 20.0 / maxf(alto.size.y, 0.1)
	mi.scale = Vector3.ONE * k
	mi.rotation_degrees = Vector3(82, 0, 0)          # sdraiato, con la punta verso fuori
	mi.position = Vector3(0, 2.6, 8.0 - alto.position.y * k * 0.99)
	n.add_child(mi)
	n.rotation.y = d - 1.6
	var tw := create_tween()
	tw.tween_interval(maxf(0.05, ms / 1000.0 - 0.36))
	tw.tween_property(n, "rotation:y", d + 1.6, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(n, "position:y", 30.0, 0.6).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(n.queue_free)


## Il vento: strisce d'aria e brandelli di carta che corrono verso il fondo del palco, prima piano, poi tutti insieme.
func _vento(ms: float) -> void:
	var g := GPUParticles3D.new()
	g.amount = 220
	g.lifetime = 1.1
	g.local_coords = false
	g.visibility_aabb = AABB(Vector3(-40, -5, -50), Vector3(80, 40, 100))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(20, 3.5, 12)
	pm.direction = Vector3(0, 0, -1)
	pm.spread = 6.0
	pm.initial_velocity_min = 26.0
	pm.initial_velocity_max = 46.0
	pm.gravity = Vector3.ZERO
	pm.scale_min = 0.5
	pm.scale_max = 1.4
	pm.color = Color(0.92, 0.84, 0.70)
	g.process_material = pm
	var b := BoxMesh.new()
	b.size = Vector3(0.05, 0.05, 1.7)
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.albedo_color = Color(0.86, 0.78, 0.66)
	b.material = mt
	g.draw_pass_1 = b
	g.position = Vector3(0, 3.0, 12.0)
	g.amount_ratio = 0.25
	add_child(g)
	Suoni.suona("vento", 0.0, 1.2)
	var tw := create_tween()
	tw.tween_property(g, "amount_ratio", 1.0, ms / 1000.0)
	tw.tween_interval(0.7)
	tw.tween_callback(func() -> void: g.emitting = false)
	tw.tween_interval(1.4)
	tw.tween_callback(g.queue_free)


func _su_faccia(m: Dictionary) -> void:
	_riga = String(m.nome)
	_riga_col = _tinta()[1]
	if colosso == null:
		return
	Suoni.suona("esattore_faccia", -3.0, randf_range(0.92, 1.08))
	if int(m.v) == 9:
		var asp: Dictionary = m.asp if m.get("asp") is Dictionary else {}
		colosso.metti_volto("base_donna" if String(m.get("sx", "m")) == "f" else "base_uomo", asp)
		colosso.cambia_faccia(0)
		var mio: bool = gioco.me != null and int(m.get("s", 0)) == gioco.me.id
		scritta(String(m.nome).to_upper(), "non puoi fargli niente: rompi lo specchio" if mio else "rompete lo specchio", 3600, _tinta()[0])
	else:
		colosso.cambia_faccia(int(m.v) + 1)
		if int(m.get("muta", 0)) == 1:
			_riga = ""                      # nel canovaccio lo dice la fila delle maschere (_disegna)
		elif _riga != "":
			scritta(_riga.split(",")[0].to_upper(), "", 1700, _tinta()[1])


# ------------------------------------------------------------------ i registri che girano
func _su_raggi(m: Dictionary) -> void:
	_via_raggi()
	var perno := Node3D.new()
	add_child(perno)
	var r0 := float(m.r0)
	var r1 := float(m.r1)
	var punti := []
	var larghi := []
	for i in range(41):
		var t := i / 40.0
		punti.append(Vector3(0.35 * sin(t * 9.0), 1.55 + 0.25 * sin(t * 6.0), lerpf(r0, r1, t)))
		larghi.append(Vector3(0.25 * cos(t * 7.0), 1, 0).normalized() * 2.7)
	var mesh := Esattori._striscia(punti, larghi, true)
	var mat := SaleEsattori.materia_esa("esa_rotolo", {"acceso": _tinta()[0], "forza": 2.0, "largo": 2.7, "corre": 1.4})
	for k in range(int(m.n)):
		var b := Node3D.new()
		b.rotation.y = TAU * k / float(m.n)
		perno.add_child(b)
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.add_child(mi)
		var posti := []
		for i in range(16):
			posti.append(Vector2(0, lerpf(r0, r1, (i + 0.5) / 16.0)))
		_fiamme(posti, Color(_tinta()[0], 1.0), 1.5, b)
		# per terra, la striscia che arde: da lontano è quella che si vede
		var terra := MeshInstance3D.new()
		terra.mesh = _piano
		var mt := _materiale({"f": "striscia", "x": 0.0, "z": (r0 + r1) * 0.5, "l": (r1 - r0) * 0.5, "w": float(m.largo) + 0.1, "a": 0.0}, id)
		mt.set_shader_parameter("quanto", 0.8)
		terra.material_override = mt
		terra.position.y = 0.05 + 3.2
		terra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.add_child(terra)
		b.set_meta("terra", terra)
	perno.rotation.y = float(m.a)
	perno.position.y = -3.2
	_raggi = {"nodo": perno, "a": float(m.a), "w": float(m.w), "da": ora() + float(m.ms), "fino": ora() + float(m.ms) + float(m.dura), "inv": ora() + float(m.ms) + float(m.inverti) if float(m.inverti) > 0.0 else 0.0, "ms": float(m.ms)}
	scritta("I ROTOLI", "cammina con loro", 2200, _tinta()[1])


func _muovi_raggi() -> void:
	if _raggi.is_empty():
		return
	var n: Node3D = _raggi.nodo
	var t := ora()
	if t > float(_raggi.fino) + 500.0:
		return _via_raggi()
	for b in n.get_children():                    # la striscia resta per terra mentre il registro sale
		(b.get_meta("terra") as Node3D).position.y = 0.05 - n.position.y
	n.position.y = lerpf(-3.2, 0.0, clampf(1.0 - (float(_raggi.da) - t) / float(_raggi.ms), 0.0, 1.0)) if t < float(_raggi.fino) else lerpf(0.0, -3.4, (t - float(_raggi.fino)) / 500.0)
	var a: float = _raggi.a
	if t > float(_raggi.da):
		var s := (minf(t, float(_raggi.fino)) - float(_raggi.da)) / 1000.0
		if float(_raggi.inv) == 0.0 or t < float(_raggi.inv):
			a += float(_raggi.w) * s
		else:
			var s1 := (float(_raggi.inv) - float(_raggi.da)) / 1000.0
			a += float(_raggi.w) * s1 - float(_raggi.w) * (s - s1)
	n.rotation.y = a


func _via_raggi() -> void:
	if not _raggi.is_empty():
		(_raggi.nodo as Node3D).queue_free()
	_raggi = {}


# ------------------------------------------------------------------ la candela nel buio
func _su_luce(m: Dictionary) -> void:
	_via_luce()
	var n := Node3D.new()
	add_child(n)
	var b := Mattoni.new()
	b.posa(Vector3.ZERO)
	b.prisma(Vector3.ZERO, 0.42, 0.34, 0.0, 1.9, SaleAntiche.OSSO, 8, 0.0, SaleAntiche.OSSO)
	b.prisma(Vector3.ZERO, 0.75, 0.70, 0.0, 0.16, SaleAntiche.ORO, 8, 0.0, SaleAntiche.ORO)
	b.nodo(n, Antico.materia(true))
	FigureEsattori.fiamma(n, 1.8, 1.9, Color(1, 0.7, 0.4, 0.0))
	var l := OmniLight3D.new()
	l.position = Vector3(0, 3.4, 0)
	l.light_color = Color(1.0, 0.80, 0.54)
	l.light_energy = 5.5
	l.omni_range = float(m.r) + 4.5
	l.omni_attenuation = 0.8
	n.add_child(l)
	var mi := MeshInstance3D.new()
	mi.mesh = _piano
	var mat := _materiale({"f": "salvo", "punti": [[m.pt[0][0], m.pt[0][1], m.r]]}, id)
	mat.set_shader_parameter("fondo", Color(0.004, 0.003, 0.003))
	mat.set_shader_parameter("colore", Color(0.16, 0.05, 0.012))
	mat.set_shader_parameter("cuore", Color(0.42, 0.18, 0.05))
	mi.material_override = mat
	mi.position.y = 0.03
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_luce = {"nodo": n, "piano": mi, "mat": mat, "pt": m.pt, "q": m.q, "da": ora() + float(m.ms), "fino": ora() + float(m.ms) + float(m.dura), "ms": float(m.ms), "r": float(m.r)}
	scritta("L'ECLISSI", "segui la candela", 2600, _tinta()[1])
	Suoni.suona("esattore_buio", -1.0)


func _muovi_luce() -> void:
	if _luce.is_empty():
		return
	var t := ora()
	if t > float(_luce.fino):
		return _via_luce()
	var s := maxf(0.0, (t - float(_luce.da)) / 1000.0)
	var pt: Array = _luce.pt
	var q: Array = _luce.q
	var p := Vector2(float(pt[-1][0]), float(pt[-1][1]))
	for i in range(1, pt.size()):
		if s <= float(q[i]):
			p = Vector2(float(pt[i - 1][0]), float(pt[i - 1][1])).lerp(Vector2(float(pt[i][0]), float(pt[i][1])), (s - float(q[i - 1])) / maxf(0.01, float(q[i]) - float(q[i - 1])))
			break
	(_luce.nodo as Node3D).position = Vector3(p.x, 0, p.y)
	var arriva := clampf(1.0 - (float(_luce.da) - t) / float(_luce.ms), 0.0, 1.0)
	(_luce.mat as ShaderMaterial).set_shader_parameter("punti", PackedVector4Array([Vector4(p.x, p.y, float(_luce.r), 1.0), Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]))
	(_luce.mat as ShaderMaterial).set_shader_parameter("quanto", 0.25 + 0.45 * arriva)
	_buio(arriva)


## Le luci dell'arena si abbassano (0 = come sempre, 1 = eclissi piena).
var _buio_ora := 0.0
func _buio(quanto: float) -> void:
	if is_equal_approx(quanto, _buio_ora):
		return
	_buio_ora = quanto
	for l in SaleEsattori.luci_di_scena:
		if is_instance_valid(l):
			(l as Node3D).visible = quanto < 0.55
	var we: WorldEnvironment = get_tree().current_scene.get_node_or_null("Ambiente")
	if we != null and we.environment != null:
		we.environment.ambient_light_energy = lerpf(float(SaleEsattori.ARIE[id][4]), 0.05, quanto)


func _via_luce() -> void:
	if _luce.is_empty():
		return
	(_luce.nodo as Node3D).queue_free()
	(_luce.piano as Node3D).queue_free()
	_luce = {}
	_buio(0.0)


# ------------------------------------------------------------------ parole e fili
func _su_parola(m: Dictionary) -> void:
	if String(m.ordine) == "":
		_ordine = {}
		if int(m.get("resta", 0)) == 1:            # «due ordini»: il secondo non lo ripete
			scritta("E POI?", "", 1700, Color(1.0, 0.82, 0.42))
		return
	_ordine = {"ordine": String(m.ordine), "dice": String(m.dice), "bugia": int(m.bugia) == 1, "da": ora(), "ms": float(m.ms)}
	if m.get("punto") is Array:
		_su_zona({"id": 900000 + randi() % 9000, "f": "cerchio", "x": m.punto[0], "z": m.punto[1], "r": m.punto[2], "ms": m.ms, "st": "parola", "chi": 0})
	Suoni.suona("esattore_voce", -2.0, 0.62)
	if colosso != null:
		colosso.parla(float(m.ms) / 1000.0)


func _su_filo(m: Dictionary) -> void:
	var s := int(m.s)
	if _fili.has(s):
		(_fili[s][0] as Node3D).queue_free()
		_fili.erase(s)
	if int(m.d) == 0:
		return
	var ci := CylinderMesh.new()
	ci.top_radius = 0.035
	ci.bottom_radius = 0.035
	ci.height = 1.0
	ci.radial_segments = 6
	var mi := MeshInstance3D.new()
	mi.mesh = ci
	mi.material_override = SaleEsattori.materia_esa("esa_filo", {"colore": Color(1.0, 0.03, 0.02), "forza": 1.6})
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.top_level = true
	add_child(mi)
	_fili[s] = [mi, int(m.d)]


func _muovi_fili() -> void:
	for s in _fili.keys():
		var a := _chi(s)
		var b := _chi(int(_fili[s][1]))
		var mi: MeshInstance3D = _fili[s][0]
		mi.visible = a != null and b != null and not b.morto
		if not mi.visible:
			continue
		var p := a.global_position + Vector3(0, 1.2, 0)
		var v := b.global_position + Vector3(0, 1.2, 0) - p
		var l := maxf(v.length(), 0.05)
		var y := v / l
		var x := y.cross(Vector3(0.21, 0.13, 0.97)).normalized()
		mi.global_transform = Transform3D(Basis(x, y * l, x.cross(y)), p + v * 0.5)


# ------------------------------------------------------------------ la fine
func _su_vinta(m: Dictionary) -> void:
	_finita = true
	_riga = ""
	var s := int(m.sec)
	scritta("IL CONTO È CHIUSO", ("col sangue, in %d:%02d" if sangue else "in %d:%02d") % [s / 60, s % 60], 9000, _tinta()[1])
	if _pioggia != null:
		_pioggia.emitting = false
	Suoni.momento("momento_vittoria")
	gioco.fx.scuoti(1.6)
	_bianco = 0.9
	if colosso != null:
		colosso.esci(5.0)
	for k in range(9):
		get_tree().create_timer(0.25 + k * 0.42).timeout.connect(func() -> void:
			if is_inside_tree():
				_colpo({"f": "cerchio", "x": randf_range(-14, 14), "z": randf_range(-4, 15), "r": 4.0, "st": id}))
	_esci = Stile.pulsante("Torna al villaggio", "Grande", func() -> void: Rete.manda({"t": "tleave"}))
	_esci.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_esci.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_esci.offset_top = -210
	_esci.offset_bottom = -154
	_esci.theme = Stile.tema()
	_strato.add_child(_esci)


## Il conto è chiuso: resta solo da tornare al villaggio.
func finita() -> bool:
	return _finita


# ------------------------------------------------------------------ a ogni fotogramma
func _process(dt: float) -> void:
	if gioco == null or gioco.me == null:
		return
	_t += dt
	if _pioggia != null:
		_pioggia.global_position = gioco.me.global_position + Vector3(0, 13, 0)
	_cerca_colosso()
	if colosso != null and is_instance_valid(colosso):
		colosso.guarda = gioco.me.global_position + Vector3(0, 1.6, 0)
		_piega_colosso()
	_muovi_zone()
	_muovi_mani()
	_muovi_raggi()
	_muovi_luce()
	_muovi_fili()
	for i in range(_pozze.size() - 1, -1, -1):
		var q: Array = _pozze[i]
		var resta := float(q[3]) - (ora() - float(q[2]))
		(q[1] as ShaderMaterial).set_shader_parameter("spento", 1.0 - clampf(resta / 1500.0, 0.0, 1.0))
		if resta <= 0.0:
			(q[0] as Node3D).queue_free()
			_pozze.remove_at(i)
	for i in range(_scoppi.size() - 1, -1, -1):
		var q: Array = _scoppi[i]
		var t := (ora() - float(q[2])) / float(q[3])
		if t >= 1.0:
			(q[0] as Node3D).queue_free()
			_scoppi.remove_at(i)
			continue
		var mm := (q[0] as MultiMeshInstance3D).multimesh
		var su := sin(minf(1.0, t * 1.25) * PI)
		for k in range(mm.instance_count):
			var p: Vector2 = q[1][k]
			mm.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * maxf(0.02, float(q[4]) * su * (0.6 + 0.8 * fposmod(k * 0.618, 1.0)))), Vector3(p.x, 0.0, p.y)))
	_muovi_schegge(dt)
	if _spinta.size() == 4:
		var t := clampf((ora() - float(_spinta[2])) / float(_spinta[3]), 0.0, 1.0)
		var p := (_spinta[0] as Vector2).lerp(_spinta[1], 1.0 - pow(1.0 - t, 2.0))
		gioco.me.x = p.x
		gioco.me.z = p.y
		gioco.inviata = Vector3(p.x, gioco.me.r, p.y)
		if t >= 1.0:
			_spinta = []
	_bianco = maxf(0.0, _bianco - dt * 1.4)
	if not _occhi.is_empty() and ora() - float(_occhi.da) > float(_occhi.ms) and not _occhi.has("aperti"):
		_occhi["aperti"] = true
		_bianco = 0.85
		Suoni.suona("esattore_faccia", 0.0, 1.7)
	if not _occhi.is_empty() and ora() - float(_occhi.da) > float(_occhi.ms) + 700.0:
		_occhi = {}
	_tela.queue_redraw()


func _muovi_schegge(dt: float) -> void:
	var mm := _schegge.multimesh
	for i in range(_pezzi.size() - 1, -1, -1):
		var q: Array = _pezzi[i]
		q[1] = (q[1] as Vector3) + Vector3(0, -22.0, 0) * dt
		q[0] = (q[0] as Vector3) + (q[1] as Vector3) * dt
		q[2] = float(q[2]) + dt * 9.0
		q[5] = float(q[5]) - dt
		if float(q[5]) <= 0.0 or (q[0] as Vector3).y < -1.0:
			_pezzi.remove_at(i)
	while _pezzi.size() > mm.instance_count:
		_pezzi.pop_front()
	mm.visible_instance_count = _pezzi.size()
	for i in range(_pezzi.size()):
		var q: Array = _pezzi[i]
		mm.set_instance_transform(i, Transform3D(Basis(q[3], q[2]).scaled(Vector3.ONE * float(q[4])), q[0]))


func _blocco() -> Mesh:
	var m := Mattoni.new()
	m.posa(Vector3.ZERO)
	m.scatola(Vector3.ZERO, Vector3(1.2, 0.8, 1.0), {"omote": SaleAntiche.ASSITO, "nanashi": SaleAntiche.LASTRE, "kotoba": SaleAntiche.ALTO, "tegata": SaleAntiche.OSSO}[id], "")
	return m.mesh()


func _piega_colosso() -> void:
	if _pende.is_empty():
		colosso.transform = colosso.transform.interpolate_with(_prima, 0.08)
		return
	var t := ora() - float(_pende.da)
	var ms := float(_pende.ms)
	if t > ms + (0.0 if _pende.has("trema") else 700.0):
		_pende = {}
		return
	var q := 0.0
	if _pende.has("trema"):
		q = smoothstep(0.0, 400.0, t) * (1.0 - smoothstep(ms - 700.0, ms, t))
		var tr := 0.02 * sin(t * 0.05) * q
		colosso.transform = Transform3D(Basis(Vector3.RIGHT, float(_pende.quanto) * q) * Basis(Vector3.BACK, tr) * _prima.basis, _prima.origin + Vector3(0, -2.2 * q, 0))
		return
	# s'inchina verso `d` proprio mentre colpisce
	q = smoothstep(ms - 520.0, ms, t) * (1.0 - smoothstep(ms + 120.0, ms + 700.0, t))
	var v := global_basis.inverse() * Vector3.ZERO
	var verso := Vector3(sin(float(_pende.d)), 0, cos(float(_pende.d)))
	var asse := (colosso.get_parent() as Node3D).global_basis.inverse() * Vector3.UP.cross(verso)
	colosso.transform = Transform3D(Basis(asse.normalized(), float(_pende.quanto) * q) * _prima.basis, _prima.origin + v)


# ------------------------------------------------------------------ sopra la scena
func _disegna() -> void:
	var s := _tela.size
	var u := s.y / 900.0
	if _bianco > 0.0:
		_tela.draw_rect(Rect2(Vector2.ZERO, s), Color(1.0, 0.95, 0.88, _bianco * 0.8))
	if not _occhi.is_empty():
		# le palpebre: si stringono finché gli occhi si aprono
		var t := clampf((ora() - float(_occhi.da)) / float(_occhi.ms), 0.0, 1.0)
		var h := s.y * 0.17 * smoothstep(0.0, 1.0, t) * (0.0 if _occhi.has("aperti") else 1.0)
		for i in range(24):
			var x := s.x * i / 24.0
			var c := pow(absf((i + 0.5) / 12.0 - 1.0), 2.0) * s.y * 0.10
			_tela.draw_rect(Rect2(x, 0, s.x / 24.0 + 1.0, h + c * t), Color(0.03, 0.004, 0.006, 0.92))
			_tela.draw_rect(Rect2(x, s.y - (h + c * t) * 0.5, s.x / 24.0 + 1.0, h + c * t), Color(0.03, 0.004, 0.006, 0.92))
	var f := Stile.titoli()
	var m := s.x * 0.5
	if not _grande.is_empty():
		var t := ora() - float(_grande.da)
		if t > float(_grande.ms):
			_grande = {}
		else:
			var a := smoothstep(0.0, 180.0, t) * (1.0 - smoothstep(float(_grande.ms) - 450.0, float(_grande.ms), t))
			var mis := int((74.0 + 26.0 * (1.0 - smoothstep(0.0, 220.0, t))) * u)
			_parola(m, s.y * 0.30, String(_grande.t), mis, Color(_grande.col, a), f)
			if String(_grande.sotto) != "":
				_parola(m, s.y * 0.30 + 40.0 * u, String(_grande.sotto), int(25.0 * u), Color(Stile.TESTO, a), f)
	if not _ordine.is_empty():
		var t := ora() - float(_ordine.da)
		var resta := clampf(1.0 - t / float(_ordine.ms), 0.0, 1.0)
		var bugia: bool = _ordine.bugia
		var col := Color(1.0, 0.16, 0.10) if bugia else Color(1.0, 0.82, 0.42)
		var tr := Vector2(randf_range(-3, 3), randf_range(-3, 3)) * u if bugia else Vector2.ZERO
		_parola(m, s.y * 0.215, "«%s»" % String(_ordine.dice), int(25.0 * u), Color(Stile.TESTO, 0.92), f)
		_parola(m + tr.x, s.y * 0.33 + tr.y, String(_ordine.ordine), int((104.0 * (0.66 if String(_ordine.ordine).contains(",") else 1.0) + 14.0 * (1.0 - smoothstep(0.0, 200.0, t))) * u), col, f)
		if bugia:
			_parola(m, s.y * 0.33 + 38.0 * u, "mente: fai il contrario", int(23.0 * u), Color(1.0, 0.62, 0.52), f)
		if float(_ordine.ms) > 0.0:
			var l := 190.0 * u
			_tela.draw_rect(Rect2(m - l, s.y * 0.33 + 52.0 * u, l * 2.0, 7.0 * u), Color(0.03, 0.02, 0.015, 0.85))
			_tela.draw_rect(Rect2(m - l * resta, s.y * 0.33 + 53.5 * u, l * 2.0 * resta, 4.0 * u), col)
	if not _copione.is_empty():
		# le tre maschere del canovaccio, una dopo l'altra: chi le ricorda sa già dove mettersi
		var fila: Array = _copione[1]
		var quante := mini(fila.size(), int((ora() - float(_copione[2])) / float(_copione[3])) + 1)
		_parola(m, s.y * 0.215, "Il canovaccio: ricordate l'ordine", int(25.0 * u), Color(Stile.TESTO, 0.95), f)
		for i in range(fila.size()):
			var cx := m + (i - (fila.size() - 1) * 0.5) * 330.0 * u
			var r := Rect2(cx - 150.0 * u, s.y * 0.245, 300.0 * u, 62.0 * u)
			_tela.draw_rect(r, Color(0.05, 0.006, 0.006, 0.86))
			_tela.draw_rect(r, Color(Stile.ORO, 0.9 if i < quante else 0.35), false, 2.0 * u)
			_parola(cx, r.position.y + 42.0 * u, "%d. %s" % [i + 1, fila[i]] if i < quante else "%d." % (i + 1), int(29.0 * u), Color(1.0, 0.84, 0.62) if i < quante else Color(0.6, 0.5, 0.44, 0.7), f)
	if not _conto.is_empty():
		var fatto := (ora() - float(_conto.da)) / float(_conto.ms)
		if fatto >= 1.0:
			_conto = {}
		else:
			var l := 230.0 * u
			var y := s.y * 0.150
			_tela.draw_rect(Rect2(m - l - 3.0 * u, y - 3.0 * u, (l + 3.0 * u) * 2.0, 25.0 * u), Color(0.03, 0.02, 0.015, 0.92))
			_tela.draw_rect(Rect2(m - l, y, l * 2.0 * fatto, 19.0 * u), Color(_tinta()[0].darkened(0.25), 1.0))
			_tela.draw_rect(Rect2(m - l - 3.0 * u, y - 3.0 * u, (l + 3.0 * u) * 2.0, 25.0 * u), Color(Stile.ORO, 0.8), false, 1.6 * u)
			_parola(m, y + 16.0 * u, "%s   %.0f" % [_conto.t, ceilf(float(_conto.ms) * (1.0 - fatto) / 1000.0)], int(18.0 * u), Stile.TESTO, f)
	if _riga != "" and _grande.is_empty() and _ordine.is_empty():
		_parola(m, s.y * 0.205, _riga, int(23.0 * u), Color(_riga_col, 0.95), f)
	_quadri(s, u)


func _parola(x: float, y: float, t: String, mis: int, c: Color, f: Font) -> void:
	var l := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, mis).x
	var p := Vector2(x - l * 0.5, y)
	_tela.draw_string_outline(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, mis, maxi(5, mis / 7), Color(0.02, 0.01, 0.008, c.a * 0.95))
	_tela.draw_string(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, mis, c)


## Chi ha firmato con noi e non è già nel nostro gruppo, e quante volte il re può ancora rispondere.
func _quadri(s: Vector2, u: float) -> void:
	var f := Stile.titoli()
	if stato.is_empty() or _finita:
		return
	var gar := int(stato.get("gar", 0))
	var y := s.y * 0.30
	var x := 22.0 * u
	if sangue:
		_tela.draw_string_outline(f, Vector2(x, y), "Firma di Sangue", HORIZONTAL_ALIGNMENT_LEFT, -1, int(19 * u), int(5 * u), Color(0.02, 0.01, 0.008, 0.9))
		_tela.draw_string(f, Vector2(x, y), "Firma di Sangue", HORIZONTAL_ALIGNMENT_LEFT, -1, int(19 * u), Color(1.0, 0.24, 0.18))
		y += 16.0 * u
	elif String(stato.get("st", "")) != "attesa" or gar > 0:
		var chi := "Il re risponde ancora" if id != "tegata" else "Chi ha detto di no ti rialza"
		_tela.draw_string_outline(f, Vector2(x, y), chi, HORIZONTAL_ALIGNMENT_LEFT, -1, int(17 * u), int(5 * u), Color(0.02, 0.01, 0.008, 0.9))
		_tela.draw_string(f, Vector2(x, y), chi, HORIZONTAL_ALIGNMENT_LEFT, -1, int(17 * u), Stile.TESTO_2)
		var l := f.get_string_size(chi, HORIZONTAL_ALIGNMENT_LEFT, -1, int(17 * u)).x
		for i in range(maxi(gar, 0)):
			Stile.d_borchia(_tela.get_canvas_item(), Vector2(x + l + (16.0 + i * 18.0) * u, y - 6.0 * u), 5.5 * u, Stile.ORO)
		if gar == 0:
			_tela.draw_string(f, Vector2(x + l + 9.0 * u, y), "mai più", HORIZONTAL_ALIGNMENT_LEFT, -1, int(17 * u), FERITO)
		y += 16.0 * u
	var mie := {}
	for q in (gioco.gruppo as Dictionary).get("members", []):
		mie[int(q.id)] = true
	for q in stato.get("chi", []):
		if mie.has(int(q.id)) or (gioco.me != null and int(q.id) == gioco.me.id):
			continue
		var nome := String(q.n) if not gioco.hud.targhette.senza_nomi else "———"
		var giu := int(q.dead) == 1
		_tela.draw_rect(Rect2(x, y, 178.0 * u, 25.0 * u), Color(0.05, 0.036, 0.028, 0.86))
		_tela.draw_rect(Rect2(x + 2.0 * u, y + 2.0 * u, 174.0 * u * clampf(float(q.hp) / maxf(1.0, float(q.mhp)), 0.0, 1.0), 21.0 * u), Color(0.46, 0.09, 0.07) if not giu else Color(0.2, 0.2, 0.2))
		_tela.draw_rect(Rect2(x, y, 178.0 * u, 25.0 * u), Color(Stile.ORO, 0.55), false, 1.4 * u)
		_tela.draw_string_outline(f, Vector2(x + 8.0 * u, y + 18.0 * u), nome + ("  a terra" if giu else ""), HORIZONTAL_ALIGNMENT_LEFT, 166.0 * u, int(16 * u), int(4 * u), Color(0.02, 0.01, 0.008))
		_tela.draw_string(f, Vector2(x + 8.0 * u, y + 18.0 * u), nome + ("  a terra" if giu else ""), HORIZONTAL_ALIGNMENT_LEFT, 166.0 * u, int(16 * u), Stile.classe(String(q.cls)).lightened(0.35) if not giu else FERITO)
		y += 29.0 * u
