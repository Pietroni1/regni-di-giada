class_name SogliaLuogo
extends Node3D
## Il posto della soglia dei Regni (vedi soglia.gd per le coordinate): la terrazza sul lago, l'anello di luna, i monti, le
## tre pagode dei regni, le luci, l'acqua coi riflessi, la nebbia. È la scena che sta dietro l'accesso, la scelta e la
## creazione del personaggio.
##
## Da fuori si usano: `ambiente()` l'aria da dare alla visuale, `regno(id)` accende la pagoda di un regno, `soffio(pos,
## colore)` sbuffo di petali, `varco(t)` la visuale entra nell'anello (0-1), `segui(cam)` a ogni fotogramma dopo che la
## visuale si è mossa.
##
## Strati di visibilità: 1 le figure e le luci vere; RIFLESSA ciò che si specchia nel lago (disegnato due volte: shader
## senza luci vere, la luna la calcolano da sé); VICINA il resto della scena. La visuale del riflesso vede solo RIFLESSA.
## Sotto il pelo dell'acqua non deve stare niente di RIFLESSA: la visuale capovolta lo vedrebbe.

const PELO := -0.55                      # quota dell'acqua
const RAGGIO := 7.5                      # terrazza
const RIFLESSA := 2
const VICINA := 4
const RAMO := 8                          # il ciliegio: come VICINA, ma i bracieri non lo toccano (i petali vicini diventavano rossi)
const POSTI := [32, 64, 128, 256]        # le figure della schiera, un livello per posto: ognuna ha la sua luce calda
const SCHIERA := 32 | 64 | 128 | 256
const TELO := 16                         # lo sfondo sfocato dietro al volto: lo vede solo la visuale vera
const LUNA := Vector3(0.0, 0.150, -0.9887)          # dove si vede la luna: dentro l'anello, a tutte le inquadrature
const LUCE_LUNA := Vector3(0.0, 0.36, -0.933)       # da dove viene la sua luce (più alta: scende su capelli e spalle)

const R_INT := 8.5                       # anello: raggio interno
## Sezione dell'anello: (distanza dal bordo interno, sporgenza verso la visuale), girando dal dietro interno al dietro esterno.
const PROFILO := [Vector2(0.10, -0.75), Vector2(0.0, -0.55), Vector2(0.0, 0.34), Vector2(0.05, 0.54), Vector2(0.14, 0.63), Vector2(0.23, 0.57), Vector2(0.255, 0.45),
	Vector2(0.295, 0.45), Vector2(0.33, 0.53), Vector2(0.48, 0.57), Vector2(0.62, 0.53), Vector2(0.66, 0.45), Vector2(0.705, 0.45), Vector2(0.74, 0.60), Vector2(1.16, 0.62),
	Vector2(1.59, 0.60), Vector2(1.63, 0.45), Vector2(1.68, 0.45), Vector2(1.72, 0.61), Vector2(1.86, 0.70), Vector2(2.0, 0.61), Vector2(2.10, 0.42), Vector2(2.10, -0.55), Vector2(2.0, -0.75)]
const ROTTURA := Vector2(98.0, 127.0)    # gradi (0 = destra, 90 = in cima): il tratto spezzato

## I pinnacoli del lago: [gradi dall'anello (positivo a destra), distanza, raggio, altezza, seme, cima piatta].
const PICCHI := [
	[-9.4, 150.0, 8.0, 9.5, 1.0, true], [6.6, 200.0, 7.5, 17.5, 2.0, true], [10.9, 132.0, 8.5, 3.6, 3.0, true],          # i tre con le pagode
	[-21.5, 120.0, 12.0, 45.0, 4.0, false], [-28.5, 88.0, 8.5, 25.0, 5.0, false], [-34.0, 128.0, 15.0, 52.0, 6.0, false], [-16.8, 215.0, 13.0, 34.0, 7.0, false],
	[21.0, 175.0, 12.0, 40.0, 8.0, false], [27.0, 104.0, 10.5, 37.0, 9.0, false], [34.5, 92.0, 11.0, 26.0, 10.0, false], [40.0, 150.0, 17.0, 60.0, 11.0, false],
	[-43.0, 84.0, 10.0, 30.0, 12.0, false], [16.6, 245.0, 14.0, 27.0, 13.0, false]]
## Le pagode: quale pinnacolo, quanti piani, lato, colori (pareti, tetti) e la luce che fanno quando il regno è scelto.
const PAGODE := {
	"fenice": {"picco": 0, "piani": 5, "lato": 3.6, "corpo": Color(0.52, 0.13, 0.09), "tetto": Color(0.24, 0.07, 0.07), "luce": Color(1.0, 0.36, 0.16), "segno": 1.0, "stoffa": Color(0.42, 0.045, 0.035), "filo": Color(1.0, 0.72, 0.32)},
	"tigre": {"picco": 1, "piani": 6, "lato": 4.0, "corpo": Color(0.72, 0.75, 0.82), "tetto": Color(0.13, 0.16, 0.24), "luce": Color(0.74, 0.88, 1.0), "segno": 2.0, "stoffa": Color(0.50, 0.55, 0.66), "filo": Color(0.96, 0.97, 1.0)},
	"drago": {"picco": 2, "piani": 4, "lato": 3.8, "corpo": Color(0.34, 0.30, 0.20), "tetto": Color(0.06, 0.24, 0.19), "luce": Color(0.24, 1.0, 0.66), "segno": 3.0, "stoffa": Color(0.025, 0.22, 0.155), "filo": Color(0.92, 0.80, 0.42)},
}
const NEUTRO := {"luce": Color(0.42, 0.66, 1.0), "stoffa": Color(0.045, 0.065, 0.165), "filo": Color(0.80, 0.66, 0.40)}

var _env: Environment
var _env_rif: Environment
var _rumore: ImageTexture
var _onde: ImageTexture
var _caso := RandomNumberGenerator.new()
var _forme := FastNoiseLite.new()        # rumore per piegare le mesh
var _mat := {}                           # materiali della scena, per nome
var _cupola: MeshInstance3D
var _rv: SubViewport
var _rc: Camera3D
var _luna_luce: DirectionalLight3D
var _calda: OmniLight3D
var _qualita := -1
var _varco := 0.0
var _regno := ""
var _accesi := {}                        # regno → quanto è accesa la sua pagoda (0-1)
var _fasci := {}                         # regno → posto del suo fascio nel MultiMesh delle luci lontane (l'alone è il posto dopo)
var _luci_lontane: MultiMeshInstance3D
var _quanto_regno := 0.0                 # 0 nessuno scelto, 1 tinte del regno piene
var _luce_regno: OmniLight3D
var _orlo: OmniLight3D
var _riempie: OmniLight3D                # nei primi piani, da destra: un filo di fresco sul lato in ombra
var _fari: Array[OmniLight3D] = []       # le luci calde della schiera, una per figura
var _in_fila := 0
var _scelta := -1
var piedi := Vector3.ZERO                # dove sta chi è scelto (lo dice Soglia): lì il pavimento ha una pozza di luce
var _pozza := Vector3.ZERO
var _pozza_forza := 0.0
var _scura := 0.0                        # 0 pelle chiara … 1 la più scura: da vicino vuole più luce e più di fronte
var _scura_voluta := 0.0
var _bracieri: Array = []                # le due luci dei bracieri
var _frammenti: Array = []               # [nodo, centro del pezzo, posto, giro (Euler), fase]: i pezzi staccati dell'anello
var _soffi: Array = []                   # sbuffi in corso: [materiale, nodo, quanto è passato (secondi)]
var _tinta := NEUTRO.duplicate()
var _segno := 0.0                        # il segno ricamato adesso sugli stendardi, e quello che arriva
var _segno_forza := 1.0
var _segno_nuovo := 0.0
var _lampo: ColorRect
var _sv: SubViewport                     # lo sfondo ridisegnato in piccolo, da sfocare dietro al volto
var _sc: Camera3D
var _telo: MeshInstance3D
var _maschera := 0                       # che cosa vedeva la visuale prima della sfocatura
var _tempo := 0.0
var _prima_volta := true
var _da_tingere := true
var _petalo_mesh: ArrayMesh


func _ready() -> void:
	_caso.seed = 4181
	_forme.seed = 77
	_forme.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_forme.frequency = 1.0
	_fai_rumore()
	_fai_ambiente()
	_fai_riflesso()
	_fai_cielo()
	_fai_luci()
	_fai_lago()
	_fai_terrazza()
	_fai_anello()
	_fai_monti()
	_fai_pagode()
	_fai_passerella()
	_fai_bracieri()
	_fai_stendardi()
	_fai_lanterne()
	_fai_aloni()
	_fai_nebbie()
	_fai_ramo()
	_fai_aria()
	_fai_passata()
	_fai_sfocatura()
	_applica_qualita()


# ------------------------------------------------------------------ da fuori
## L'ambiente della visuale (la soglia non tocca quello del gioco).
func ambiente() -> Environment:
	return _env


## Il regno scelto: la sua pagoda si accende, gli stendardi e la luce prendono il suo colore. "" = nessuno.
func regno(id: String) -> void:
	_regno = id if PAGODE.has(id) else ""
	_segno_nuovo = float(PAGODE[_regno].segno) if _regno != "" else 0.0
	if _prima_volta:          # appena costruita la scena: niente dissolvenza
		_prima_volta = false
		_segno = _segno_nuovo
		_colori(99.0)


## Le figure della schiera e quella scelta: lei ha la luce calda piena, le altre restano quasi solo alla luna.
func schiera(quante: int, quale: int, subito := false) -> void:
	_in_fila = mini(quante, POSTI.size())
	_scelta = quale
	while _fari.size() < _in_fila:
		var l := _luce_posa("LuceFigura%d" % _fari.size(), Color(1.0, 0.85, 0.70), 0.6)
		l.light_cull_mask = POSTI[_fari.size()]
		l.light_energy = 0.0
		_fari.append(l)
	if subito:
		for i in range(_in_fila):
			_fari[i].light_energy = _faro(i)


func _faro(i: int) -> float:
	return 0.0 if i >= _in_fila else (1.05 if i == _scelta else 0.20)


## La carnagione della figura della creazione (cambia le luci dei primi piani).
func carnagione(c: Color) -> void:
	_scura_voluta = clampf((0.47 - sqrt(c.srgb_to_linear().get_luminance())) / 0.31, 0.0, 1.0)


## Uno sbuffo di petali e un'onda di luce sul pavimento quando la figura cambia.
func soffio(pos: Vector3, colore: Color) -> void:
	var c := colore.lerp(Color(1.0, 0.86, 0.90), 0.16)
	var m := _shader("petali", {"modo": 1.0, "parte": 0.0, "colore": c, "luce": 0.70})
	var posti: Array = []
	var dati: Array = []
	for i in range(110):
		posti.append(Transform3D())
		dati.append(Color(_caso.randf(), _caso.randf(), _caso.randf(), _caso.randf_range(0.060, 0.115)))
	var mi := _sciame(_petalo_mesh, m, VICINA, posti, [], dati, 4.0)
	mi.position = pos
	_soffi.append([m, mi, 0.0])
	_mat.lastre.set_shader_parameter("soffio_col", c)


## La visuale sta attraversando l'anello (0-1): l'anello si accende, la luce riempie lo schermo.
func varco(t: float) -> void:
	_varco = t
	for nome in ["cielo", "anello", "specchio", "foschia"]:
		_mat[nome].set_shader_parameter("varco", t)
	for nome in ["cielo", "specchio", "monte", "pini", "cascata", "torre_fenice", "torre_tigre", "torre_drago"]:
		_mat[nome].set_shader_parameter("varco_aria", t)
	_mat.luce.set_shader_parameter("forza", 1.0 - smoothstep(0.5, 0.9, t))
	_lampo.color.a = 0.80 * smoothstep(0.68, 1.0, t)
	_lampo.visible = _lampo.color.a > 0.0


## A ogni fotogramma, dopo che la visuale si è mossa (riflessi, cupola del cielo, colori che cambiano, luci).
func segui(cam: Camera3D) -> void:
	var dt := get_process_delta_time()
	_tempo += dt
	_cupola.global_position = cam.global_position
	if _qualita != Impostazioni.qualita:
		_applica_qualita()
	_colori(dt)
	_luci_vive(cam)
	for f in _frammenti:
		var b := Basis.from_euler((f[3] as Vector3) + Vector3(sin(_tempo * 0.23 + f[4]), sin(_tempo * 0.19 + f[4] * 2.0), sin(_tempo * 0.27 + f[4] * 3.0)) * 0.035)
		(f[0] as Node3D).transform = Transform3D(b, (f[2] as Vector3) + Vector3(0, sin(_tempo * 0.42 + f[4]) * 0.14, 0) - b * (f[1] as Vector3))
	var i := 0
	while i < _soffi.size():
		var s: Array = _soffi[i]
		s[2] += dt
		(s[0] as ShaderMaterial).set_shader_parameter("parte", minf(1.0, s[2] / 1.9))
		_mat.lastre.set_shader_parameter("soffio_r", s[2] * 4.6 if s[2] < 1.5 else 0.0)
		if s[2] >= 1.9:
			(s[1] as Node).queue_free()
			_soffi.remove_at(i)
		else:
			i += 1
	_sfoca(cam)
	_specchia(cam)


## Tinte del regno: si inseguono in circa un secondo.
func _colori(dt: float) -> void:
	var k := 1.0 - exp(-dt * 2.6)
	var fermo := true
	for id in PAGODE:
		var voluto := 1.0 if id == _regno else 0.0
		if absf(_accesi[id] - voluto) > 0.002:
			fermo = false
			_accesi[id] = lerpf(_accesi[id], voluto, k)
		else:
			_accesi[id] = voluto
	if fermo and _segno == _segno_nuovo and _segno_forza >= 1.0 and not _da_tingere:
		return
	_da_tingere = not fermo          # un'ultima passata coi valori d'arrivo
	_quanto_regno = lerpf(_quanto_regno, 1.0 if _regno != "" else 0.0, k) if not fermo else (1.0 if _regno != "" else 0.0)
	var t: Dictionary = PAGODE[_regno] if _regno != "" else NEUTRO
	for c in ["luce", "stoffa", "filo"]:
		_tinta[c] = (_tinta[c] as Color).lerp(t[c], k) if not fermo else t[c]
	if _segno != _segno_nuovo:
		_segno_forza -= dt * 3.0
		if _segno_forza <= 0.0:
			_segno = _segno_nuovo
			_segno_forza = 0.0
	else:
		_segno_forza = minf(1.0, _segno_forza + dt * 2.0)
	_mat.stendardo.set_shader_parameter("stoffa", _tinta.stoffa)
	_mat.stendardo.set_shader_parameter("filo_col", _tinta.filo)
	_mat.stendardo.set_shader_parameter("segno", _segno)
	_mat.stendardo.set_shader_parameter("segno_forza", _segno_forza)
	for nome in ["cielo", "anello", "specchio", "foschia"]:
		_mat[nome].set_shader_parameter("regno", _tinta.luce)
		_mat[nome].set_shader_parameter("regno_forza", _quanto_regno)
	_mat.lastre.set_shader_parameter("vivo", Color(0.98, 0.72, 0.34).lerp(_tinta.luce, 0.62 * _quanto_regno))
	_luce_regno.light_color = Color(0.86, 0.93, 1.0).lerp(_tinta.luce, 0.62)          # un filo sui capelli e sulle spalle: più carica faceva brillare le stoffe del regno
	for id in PAGODE:
		var acceso: float = _accesi[id]
		_mat["torre_" + id].set_shader_parameter("acceso", acceso)
		_mat["torre_" + id].set_shader_parameter("smorza", _quanto_regno * (1.0 - acceso))
		var primo: int = _fasci[id]
		_luci_lontane.multimesh.set_instance_color(primo, Color(PAGODE[id].luce, 0.42 * acceso))
		_luci_lontane.multimesh.set_instance_color(primo + 1, Color(PAGODE[id].luce, 0.10 + 0.40 * acceso))


## Le luci che cambiano con l'inquadratura: di spalle davanti all'anello la figura è quasi una sagoma, da vicino la luce
## calda modella il volto di tre quarti. E le fiamme tremano.
func _luci_vive(cam: Camera3D) -> void:
	var sagoma := smoothstep(34.0, 45.0, cam.fov) * (1.0 - _varco)
	var volto := 1.0 - smoothstep(20.5, 27.5, cam.fov)
	var qui := to_local(cam.global_position)
	var az := atan2(qui.x, qui.z)
	var giro := Basis(Vector3.UP, az)
	var dt := get_process_delta_time()
	_scura = lerpf(_scura, _scura_voluta, 1.0 - exp(-dt * 6.0))
	_calda.position = giro * Vector3(-5.6 + 2.2 * _scura * volto, 4.6 - 0.8 * volto, 5.4)
	_calda.light_energy = lerpf(0.95 - 0.16 * volto, 0.16, sagoma) * (1.0 + (0.35 + 0.50 * volto) * _scura)
	_calda.light_color = Color(1.0, 0.85, 0.70).lerp(Color(1.0, 0.93, 0.87), volto)          # da vicino più bianca: la pelle è già calda
	_mat.passata.set_shader_parameter("colore", 1.10 - 0.14 * volto)
	# queste luci non fanno ombra e attraversano la testa: da vicino l'orlo va quasi dietro (di lato meno di un terzo di quanto
	# sta in fondo) e luccica meno, sennò fa una riga bagnata sul fianco del naso
	_orlo.position = giro * Vector3(5.4 - 3.4 * volto, 3.9 + 0.5 * volto, -4.6 - 2.9 * volto)
	_orlo.light_energy = lerpf(1.30 - 0.45 * volto, 2.0, sagoma)
	_orlo.light_specular = 1.2 - 0.8 * volto
	_riempie.position = giro * Vector3(4.4, 2.2, 5.0)
	_riempie.light_energy = volto * (0.10 + 0.45 * _scura)
	_riempie.visible = volto > 0.01
	for i in range(_fari.size()):
		_fari[i].position = _calda.position
		_fari[i].light_energy = lerpf(_fari[i].light_energy, _faro(i), 1.0 - exp(-dt * 4.5))
		_fari[i].visible = _fari[i].light_energy > 0.005
	_pozza_forza = lerpf(_pozza_forza, 1.0 if _in_fila > 0 else 0.0, 1.0 - exp(-dt * 3.0))
	_pozza = _pozza.lerp(piedi, 1.0 - exp(-dt * 5.0)) if _pozza_forza > 0.02 else piedi
	_mat.lastre.set_shader_parameter("lume", Vector3(_pozza.x, _pozza.z, _pozza_forza))
	_env.background_energy_multiplier = lerpf(0.74, 0.40, sagoma)          # con la luce d'ambiente dal cielo vale questo, non ambient_light_energy
	_luce_regno.position = giro * Vector3(-5.6, 2.9, -4.2)
	_luce_regno.light_energy = 0.66 + 0.24 * _quanto_regno
	for i in range(_bracieri.size()):
		var t := _tempo * 1.0 + i * 31.7
		# nei primi piani il fuoco resta un orlo d'ambra: a piena forza arrossava mezzo volto
		(_bracieri[i] as OmniLight3D).light_energy = 1.55 * lerpf(1.0, 0.26, volto) * (0.88 + 0.12 * sin(t * 7.1) * sin(t * 3.3) + 0.08 * sin(t * 13.7))
		(_bracieri[i] as OmniLight3D).light_color = Color(1.0, 0.56, 0.24).lerp(Color(1.0, 0.70, 0.44), volto)


## Dietro al volto lo sfondo si scioglie (solo da vicino, e non in qualità Bassa): un telo largo quanto lo schermo, un paio
## di metri dietro la figura, con il posto ridisegnato in piccolo e sfocato (shader soglia_sfocato).
func _sfoca(cam: Camera3D) -> void:
	var q := (1.0 - smoothstep(20.5, 26.5, cam.fov)) if _qualita >= 1 and _varco <= 0.0 else 0.0
	if _maschera == 0:
		_maschera = cam.cull_mask
	_telo.visible = q > 0.01
	_sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS if q > 0.01 else SubViewport.UPDATE_DISABLED
	cam.cull_mask = _maschera & ~RIFLESSA if q > 0.40 else _maschera          # coperto dal telo: inutile disegnarlo due volte
	if q <= 0.01:
		return
	var lontano := cam.global_position.distance_to(global_position + Vector3(0, 2.1, 0)) + 1.9
	var schermo := Vector2(get_viewport().get_texture().get_size())
	var meta := Vector2i(schermo * 0.25).max(Vector2i(64, 36))
	if _sv.size != meta:
		_sv.size = meta
	_sc.global_transform = cam.global_transform
	_sc.fov = cam.fov
	_sc.near = lontano - 0.1          # quello che sta davanti al telo resta nitido, e non deve comparire anche dietro
	var alta := 2.0 * lontano * tan(deg_to_rad(cam.fov * 0.5)) * 1.03
	var b := cam.global_transform.basis.orthonormalized()
	_telo.global_transform = Transform3D(Basis(b.x * alta * schermo.x / schermo.y, b.y * alta, b.z), cam.global_position - b.z * lontano)
	_mat.telo.set_shader_parameter("quanto", smoothstep(0.02, 0.34, q))
	_mat.telo.set_shader_parameter("raggio", 0.0225 * q)


# ------------------------------------------------------------------ attrezzi
func _shader(nome: String, valori := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shader/soglia_%s.gdshader" % nome)
	m.set_shader_parameter("rumore", _rumore)
	for k in valori:
		m.set_shader_parameter(k, valori[k])
	return m


static func _mesh(v: PackedVector3Array, n: PackedVector3Array, idx: PackedInt32Array, col := PackedColorArray(), uv := PackedVector2Array()) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_INDEX] = idx
	if not col.is_empty():
		a[Mesh.ARRAY_COLOR] = col
	if not uv.is_empty():
		a[Mesh.ARRAY_TEX_UV] = uv
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


func _nodo(mesh: Mesh, m: Material, strato: int, pos := Vector3.ZERO, ombra := false, padre: Node = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.layers = strato
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if ombra else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(padre if padre != null else self).add_child(mi)
	return mi


## Una sezione (raggio, quota) fatta girare attorno all'asse verticale fra due angoli (radianti, 0 = verso −Z, positivo a destra).
static func _tornio(sezione: Array, lati: int, da := 0.0, a := TAU) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var idx := PackedInt32Array()
	for k in range(sezione.size() - 1):
		var p: Vector2 = sezione[k]
		var q: Vector2 = sezione[k + 1]
		var t := q - p
		if t.length() < 0.0001:
			continue
		var nn := Vector2(-t.y, t.x).normalized()          # verso l'esterno se la sezione sale girando da dentro in alto a fuori in basso
		var base := v.size()
		for i in range(lati + 1):
			var ang := lerpf(da, a, float(i) / lati)
			var e := Vector3(sin(ang), 0, -cos(ang))
			v.append(e * p.x + Vector3(0, p.y, 0))
			v.append(e * q.x + Vector3(0, q.y, 0))
			var no := (e * nn.x + Vector3(0, nn.y, 0)).normalized()
			n.append(no)
			n.append(no)
		for i in range(lati):
			var b := base + i * 2
			idx.append_array([b, b + 1, b + 2, b + 1, b + 3, b + 2])
	return _mesh(v, n, idx)


func _fai_rumore() -> void:
	var f := FastNoiseLite.new()
	f.seed = 2207
	f.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	f.frequency = 0.011
	f.fractal_octaves = 5
	var im := f.get_seamless_image(512, 512)
	im.generate_mipmaps()
	_rumore = ImageTexture.create_from_image(im)
	f.seed = 911
	f.frequency = 0.017
	f.fractal_octaves = 4
	var o := f.get_seamless_image(512, 512)
	o.convert(Image.FORMAT_RGBA8)
	o.bump_map_to_normal_map(9.0)
	o.generate_mipmaps(true)
	_onde = ImageTexture.create_from_image(o)


## Tante copie di una mesh in un disegno solo: `posti` trasformazioni, `colori` e `dati` (INSTANCE_CUSTOM) uno per copia.
func _sciame(mesh: Mesh, m: Material, strato: int, posti: Array, colori: Array, dati: Array, margine := 0.0) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not colori.is_empty()
	mm.use_custom_data = not dati.is_empty()
	mm.mesh = mesh
	mm.instance_count = posti.size()
	for i in range(posti.size()):
		mm.set_instance_transform(i, posti[i])
		if mm.use_colors:
			mm.set_instance_color(i, colori[i])
		if mm.use_custom_data:
			mm.set_instance_custom_data(i, dati[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = m
	mi.layers = strato
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = margine
	add_child(mi)
	return mi


## Aggiunge un tubo lungo una fila di punti (rami, funi, aste): raggi uno per punto.
static func _tubo(v: PackedVector3Array, n: PackedVector3Array, idx: PackedInt32Array, punti: PackedVector3Array, raggi: PackedFloat32Array, lati: int) -> void:
	var base := v.size()
	var su := Vector3.UP
	for i in range(punti.size()):
		var t := (punti[mini(i + 1, punti.size() - 1)] - punti[maxi(i - 1, 0)]).normalized()
		var x := su.cross(t)
		x = x.normalized() if x.length() > 0.05 else Vector3.RIGHT
		var y := t.cross(x).normalized()
		su = y
		for k in range(lati):
			var a := TAU * k / lati
			var e := x * cos(a) + y * sin(a)
			v.append(punti[i] + e * raggi[i])
			n.append(e)
	for i in range(punti.size() - 1):
		for k in range(lati):
			var a := base + i * lati + k
			var b := base + i * lati + (k + 1) % lati
			idx.append_array([a, b, a + lati, b, b + lati, a + lati])


## Una curva liscia che passa per i punti dati, con `passi` campioni per tratto.
static func _curva(punti: Array, passi: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in range(punti.size() - 1):
		var a: Vector3 = punti[maxi(i - 1, 0)]
		var b: Vector3 = punti[i]
		var c: Vector3 = punti[i + 1]
		var d: Vector3 = punti[mini(i + 2, punti.size() - 1)]
		for k in range(passi):
			out.append(b.cubic_interpolate(c, a, d, float(k) / passi))
	out.append(punti[-1])
	return out


# ------------------------------------------------------------------ aria e luci
func _fai_ambiente() -> void:
	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = Color(0.01, 0.015, 0.06)
	var cielo := Sky.new()
	cielo.sky_material = _shader("ambiente")
	cielo.radiance_size = Sky.RADIANCE_SIZE_128
	cielo.process_mode = Sky.PROCESS_MODE_QUALITY
	_env.sky = cielo
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	_env.ambient_light_energy = 1.0
	_env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	_env.tonemap_mode = Environment.TONE_MAPPER_ACES
	_env.tonemap_white = 6.0
	_env.glow_enabled = true
	_env.glow_intensity = 0.55
	_env.glow_bloom = 0.02
	_env.glow_hdr_threshold = 0.85
	_env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	_env_rif = Environment.new()
	_env_rif.background_mode = Environment.BG_COLOR
	_env_rif.background_color = Color(0.02, 0.03, 0.1)
	_env_rif.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env_rif.ambient_light_color = Color(0.4, 0.55, 1.0)
	_env_rif.ambient_light_energy = 0.35
	_env_rif.tonemap_mode = Environment.TONE_MAPPER_LINEAR


func _fai_luci() -> void:
	_luna_luce = DirectionalLight3D.new()
	_luna_luce.name = "LuceLuna"
	_luna_luce.light_color = Color(0.70, 0.83, 1.0)
	_luna_luce.light_energy = 2.3
	_luna_luce.shadow_enabled = true
	_luna_luce.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_luna_luce.directional_shadow_max_distance = 24.0
	_luna_luce.shadow_blur = 1.0
	_luna_luce.layers = 1
	_luna_luce.light_cull_mask = 1 | SCHIERA | VICINA | RAMO
	add_child(_luna_luce)
	_luna_luce.look_at_from_position(global_position, global_position - LUCE_LUNA)
	# le luci di posa: toccano solo le figure e non calano con la distanza (posizioni e forza: _luci_vive)
	_calda = _luce_posa("LuceVolti", Color(1.0, 0.85, 0.70), 0.6)
	_orlo = _luce_posa("LuceOrlo", Color(0.52, 0.74, 1.0), 1.2)
	_luce_regno = _luce_posa("LuceRegno", NEUTRO.luce, 1.0)
	for l in [_orlo, _luce_regno]:
		l.light_cull_mask = 1 | SCHIERA
	_riempie = _luce_posa("LuceRiempie", Color(0.78, 0.84, 1.0), 0.5)
	_riempie.visible = false


func _luce_posa(nome: String, colore: Color, lucido: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.name = nome
	l.light_color = colore
	l.omni_range = 40.0
	l.omni_attenuation = 0.0
	l.light_specular = lucido
	l.layers = 1
	l.light_cull_mask = 1
	add_child(l)
	return l


func _fai_cielo() -> void:
	_mat.cielo = _shader("cielo", {"luna_dir": LUNA.normalized(), "luna_raggio": 0.2})
	var sf := SphereMesh.new()
	sf.radius = 1.0
	sf.height = 2.0
	sf.radial_segments = 48
	sf.rings = 24
	_cupola = _nodo(sf, _mat.cielo, RIFLESSA)
	_cupola.scale = Vector3.ONE * 780.0
	_cupola.extra_cull_margin = 16384.0


func _fai_passata() -> void:
	var strato := CanvasLayer.new()
	strato.layer = -1
	add_child(strato)
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := _shader("passata", {"ombra": Color(0.012, 0.018, 0.075), "mezzo": Color(0.24, 0.36, 0.74), "luce": Color(0.92, 0.96, 1.0), "forza": 0.12, "contrasto": 1.08,
			"scuro": 0.97, "fondo": 0.30, "soglia": 0.30, "colore": 1.10, "nitidezza": 0.20, "bordi": 0.42})
	r.material = m
	strato.add_child(r)
	_mat.passata = m
	_lampo = ColorRect.new()          # la luce dell'anello che riempie lo schermo (varco)
	_lampo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_lampo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lampo.color = Color(0.50, 0.63, 0.96, 0.0)
	_lampo.visible = false
	strato.add_child(_lampo)


# ------------------------------------------------------------------ il lago e il suo riflesso
func _fai_riflesso() -> void:
	_rv = SubViewport.new()
	_rv.name = "Riflesso"
	_rv.size = Vector2i(480, 270)
	_rv.handle_input_locally = false
	_rv.gui_disable_input = true
	_rv.positional_shadow_atlas_size = 0
	_rv.use_hdr_2d = true
	_rv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_rv)
	_rc = Camera3D.new()
	_rc.cull_mask = RIFLESSA
	_rc.near = 0.1
	_rc.far = 900.0
	_rc.environment = _env_rif
	_rv.add_child(_rc)
	_rc.current = true


func _fai_sfocatura() -> void:
	_sv = SubViewport.new()
	_sv.name = "Sfondo"
	_sv.size = Vector2i(240, 135)
	_sv.handle_input_locally = false
	_sv.gui_disable_input = true
	_sv.positional_shadow_atlas_size = 0
	_sv.use_hdr_2d = true
	_sv.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_sv)
	_sc = Camera3D.new()
	_sc.cull_mask = RIFLESSA | VICINA | RAMO
	_sc.far = 900.0
	_sc.environment = _env_rif
	_sv.add_child(_sc)
	_sc.current = true
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	_mat.telo = _shader("sfocato", {"sfondo": _sv.get_texture()})
	_telo = _nodo(q, _mat.telo, TELO)
	_telo.extra_cull_margin = 100.0
	_telo.visible = false


## La visuale del riflesso: quella vera ribaltata sotto il pelo dell'acqua. La base resta destrorsa (le facce non si
## rovesciano) e l'immagine esce capovolta: gli shader la leggono a (x, 1 − y).
func _specchia(cam: Camera3D) -> void:
	if _rv.render_target_update_mode == SubViewport.UPDATE_DISABLED:
		return
	var intero := get_viewport().get_texture().get_size()
	var meta := Vector2i(maxi(16, int(intero.x * 0.5)), maxi(16, int(intero.y * 0.5)))
	if _rv.size != meta:
		_rv.size = meta
	var t := cam.global_transform
	var b := t.basis
	var pelo := global_position.y + PELO
	_rc.fov = cam.fov
	_rc.global_transform = Transform3D(Basis(Vector3(b.x.x, -b.x.y, b.x.z), Vector3(-b.y.x, b.y.y, -b.y.z), Vector3(b.z.x, -b.z.y, b.z.z)),
			Vector3(t.origin.x, 2.0 * pelo - t.origin.y, t.origin.z))


func _applica_qualita() -> void:
	_qualita = Impostazioni.qualita
	var vero := _qualita >= 1
	_rv.render_target_update_mode = SubViewport.UPDATE_ALWAYS if vero else SubViewport.UPDATE_DISABLED
	for nome in ["specchio", "lastre"]:
		_mat[nome].set_shader_parameter("specchio", 1.0 if vero else 0.0)
	_mat.passata.set_shader_parameter("liscia", 1.0 if vero else 0.0)


func _fai_lago() -> void:
	_mat.specchio = _shader("specchio", {"riflesso": _rv.get_texture(), "onde": _onde})
	var q := PlaneMesh.new()
	q.size = Vector2(1600, 1600)
	_nodo(q, _mat.specchio, VICINA, Vector3(0, PELO, 0))


# ------------------------------------------------------------------ terrazza
func _fai_terrazza() -> void:
	_mat.lastre = _shader("lastre", {"riflesso": _rv.get_texture(), "onde": _onde})
	var v := PackedVector3Array([Vector3.ZERO])
	var n := PackedVector3Array([Vector3.UP])
	var idx := PackedInt32Array()
	for i in range(97):
		var a := TAU * i / 96.0
		v.append(Vector3(sin(a), 0, -cos(a)) * 7.2)
		n.append(Vector3.UP)
		if i > 0:
			idx.append_array([0, i, i + 1])
	_nodo(_mesh(v, n, idx), _mat.lastre, VICINA)
	# cordolo e due gradini verso l'acqua, con un varco dalla parte dell'anello
	_mat.cordolo = _shader("pietra", {"colore": Color(0.40, 0.43, 0.52), "conci": 44.0})
	var varco_a := asin(1.55 / RAGGIO)
	_nodo(_tornio([Vector2(7.13, -0.02), Vector2(7.13, 0.13), Vector2(7.17, 0.17), Vector2(7.47, 0.17), Vector2(7.52, 0.12), Vector2(7.52, -0.18)], 88, varco_a, TAU - varco_a), _mat.cordolo, VICINA)
	_nodo(_tornio([Vector2(7.15, -0.01), Vector2(7.52, -0.01), Vector2(7.54, -0.04), Vector2(7.54, -0.18), Vector2(8.05, -0.18), Vector2(8.08, -0.21), Vector2(8.08, -0.36), Vector2(8.55, -0.36),
			Vector2(8.58, -0.39), Vector2(8.58, PELO - 0.02)], 88), _mat.cordolo, VICINA)


# ------------------------------------------------------------------ anello di luna
func _fai_anello() -> void:
	_mat.anello = _shader("anello")
	var a0 := deg_to_rad(ROTTURA.x)
	var a1 := deg_to_rad(ROTTURA.y)
	_nodo(_arco(NAN, a0, 150, 1.0), _mat.anello, RIFLESSA, Soglia.ANELLO)
	_nodo(_arco(a1, NAN, 110, 2.0), _mat.anello, RIFLESSA, Soglia.ANELLO)
	# i pezzi staccati restano sospesi dov'erano, un poco in fuori: [da, a (gradi), scostamento, giro]
	var k := 0
	for f in [[100.6, 106.4, Vector3(-0.10, 0.75, 0.30), Vector3(0.10, -0.16, 0.10)], [108.0, 114.6, Vector3(-0.35, 1.35, -0.25), Vector3(-0.14, 0.12, -0.17)], [116.6, 124.0, Vector3(-0.75, 0.70, 0.35), Vector3(0.08, 0.20, 0.13)]]:
		var medio := deg_to_rad((float(f[0]) + float(f[1])) * 0.5)
		var centro := Vector3(cos(medio), sin(medio), 0) * (R_INT + 1.05)
		var n := _nodo(_arco(deg_to_rad(f[0]), deg_to_rad(f[1]), 14, 6.0 + k), _mat.anello, RIFLESSA)
		_frammenti.append([n, centro, Soglia.ANELLO + centro + (f[2] as Vector3), f[3], k * 2.1])
		k += 1
	# e le schegge attorno
	var posti: Array = []
	for i in range(34):
		var ang := deg_to_rad(_caso.randf_range(97.0, 128.0))
		var r := R_INT + 1.05 + _caso.randf_range(-1.9, 2.6)
		var g := _caso.randf_range(0.07, 0.26) * (1.0 if _caso.randf() < 0.8 else 1.7)
		posti.append(Transform3D(Basis.from_euler(Vector3(_caso.randf(), _caso.randf(), _caso.randf()) * TAU) * Basis().scaled(Vector3(g, g * _caso.randf_range(0.5, 1.0), g * _caso.randf_range(0.6, 1.2))),
				Vector3(cos(ang) * r, sin(ang) * r, _caso.randf_range(-0.9, 1.3))))
	var schegge := _sciame(_sasso(), _mat.anello, RIFLESSA, posti, [], [])
	schegge.position = Soglia.ANELLO
	_frammenti.append([schegge, Vector3.ZERO, Soglia.ANELLO, Vector3.ZERO, 5.0])


## Un sasso spigoloso, largo circa 1 (COLOR.g = 1: pietra viva, vedi soglia_anello).
func _sasso() -> ArrayMesh:
	var st := {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "i": PackedInt32Array()}
	var punto := func(i: int, j: int) -> Vector3:
		var a := TAU * (i % 7) / 7.0
		var b := PI * j / 4.0
		var e := Vector3(sin(b) * sin(a), cos(b), sin(b) * cos(a))
		return e * (0.42 + 0.30 * _forme.get_noise_3dv(e * 1.7 + Vector3(4, 0, 0)))
	for j in range(4):
		for i in range(7):
			var q := [punto.call(i, j), punto.call(i + 1, j), punto.call(i + 1, j + 1), punto.call(i, j + 1)]
			if j == 0:
				q = [q[0], q[2], q[3]]
			elif j == 3:
				q = [q[0], q[1], q[2]]
			q.reverse()
			_faccia(st, q, Color(0.7, 1, 0))
	return _mesh(st.v, st.n, st.i, st.c)


## Un tratto dell'anello fra due angoli (radianti; NAN = giù fino al pelo dell'acqua, tagliato in orizzontale: sotto
## l'acqua non deve esserci niente). I capi che non toccano l'acqua sono spezzati.
func _arco(da: float, a: float, passi: int, seme: float) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var idx := PackedInt32Array()
	var np := PROFILO.size()
	var inizio := PackedFloat32Array()
	var fine := PackedFloat32Array()
	var sotto := PELO - Soglia.ANELLO.y
	for j in range(np):
		var r := R_INT + (PROFILO[j] as Vector2).x
		var q: Vector2 = PROFILO[j]
		var morso0 := _forme.get_noise_3d(q.x * 1.9, q.y * 1.9, seme * 9.0) * 0.075 + _forme.get_noise_3d(q.x * 5.0, q.y * 5.0, seme * 9.0 + 4.0) * 0.022
		var morso1 := _forme.get_noise_3d(q.x * 1.9, q.y * 1.9, seme * 9.0 + 50.0) * 0.075 + _forme.get_noise_3d(q.x * 5.0, q.y * 5.0, seme * 9.0 + 54.0) * 0.022
		inizio.append(asin(sotto / r) if is_nan(da) else da + morso0)
		fine.append(PI - asin(sotto / r) if is_nan(a) else a + morso1)
	var punto := func(j: int, ang: float) -> Vector3:
		var q: Vector2 = PROFILO[j]
		var r := R_INT + q.x
		# spigoli smangiati: qualche morso sul bordo interno e su quello esterno
		if j >= 18:
			r -= maxf(0.0, _forme.get_noise_2d(ang * 9.0, 3.0 + q.y) - 0.28) * 0.55
		elif j <= 5:
			r += maxf(0.0, _forme.get_noise_2d(ang * 8.0, 13.0 + q.y) - 0.34) * 0.42
		return Vector3(cos(ang) * r, sin(ang) * r, q.y)
	var rotto := func(ang: float) -> float:
		var m := 0.0
		if not is_nan(a):
			m = maxf(m, exp(-(a - ang) * 9.5 / 1.5))
		if not is_nan(da):
			m = maxf(m, exp(-(ang - da) * 9.5 / 1.5))
		return clampf(m, 0.0, 1.0)
	for j in range(np):
		var k := (j + 1) % np
		var t: Vector2 = (PROFILO[k] as Vector2) - (PROFILO[j] as Vector2)
		var nn := Vector2(-t.y, t.x).normalized()
		var base := v.size()
		for i in range(passi + 1):
			var f := float(i) / passi
			for e in [j, k]:
				var ang := lerpf(inizio[e], fine[e], f)
				v.append(punto.call(e, ang))
				n.append(Vector3(cos(ang) * nn.x, sin(ang) * nn.x, nn.y))
				c.append(Color(rotto.call(ang), 0, 0))
		for i in range(passi):
			var b := base + i * 2
			idx.append_array([b, b + 2, b + 1, b + 1, b + 2, b + 3])
	if not is_nan(da):
		_spezza(v, n, c, idx, inizio, punto, -1.0, seme)
	if not is_nan(a):
		_spezza(v, n, c, idx, fine, punto, 1.0, seme + 5.0)
	return _mesh(v, n, idx, c)


## La faccia ruvida di una rottura: due giri di punti mossi fra il contorno e il cuore della pietra.
func _spezza(v: PackedVector3Array, n: PackedVector3Array, c: PackedColorArray, idx: PackedInt32Array, angoli: PackedFloat32Array, punto: Callable, verso: float, seme: float) -> void:
	var np := PROFILO.size()
	var giri: Array = []
	var medio := 0.0
	for x in angoli:
		medio += x / np
	var cuore := Vector2(1.05, 0.0)
	for g in range(4):
		var f: float = [0.0, 0.34, 0.68, 1.0][g]
		var giro := PackedVector3Array()
		for j in range(np):
			if g == 0:
				giro.append(punto.call(j, angoli[j]))
				continue
			var q: Vector2 = (PROFILO[j] as Vector2).lerp(cuore, f)
			var ang := lerpf(angoli[j], medio, f) + verso * _forme.get_noise_3d(q.x * 3.1, q.y * 3.1, seme * 3.0 + 20.0) * 0.05
			giro.append(Vector3(cos(ang) * (R_INT + q.x), sin(ang) * (R_INT + q.x), q.y))
		giri.append(giro)
	for g in range(3):
		for j in range(np):
			var k := (j + 1) % np
			for tri in [[giri[g][j], giri[g][k], giri[g + 1][j]], [giri[g][k], giri[g + 1][k], giri[g + 1][j]]]:
				var a: Vector3 = tri[0]
				var b: Vector3 = tri[1]
				var d: Vector3 = tri[2]
				var nn := (d - a).cross(b - a)
				if nn.length() < 0.000001:
					continue
				nn = nn.normalized()
				var fuori := Vector3(-sin(medio), cos(medio), 0) * verso
				var base := v.size()
				v.append_array([a, b, d])
				if nn.dot(fuori) < 0.0:
					nn = -nn
					idx.append_array([base, base + 2, base + 1])
				else:
					idx.append_array([base, base + 1, base + 2])
				for q in range(3):
					n.append(nn)
					c.append(Color(1, 1, 0))


# ------------------------------------------------------------------ monti
static func _verso(gradi: float, distanza: float) -> Vector3:
	var a := deg_to_rad(gradi)
	return Vector3(sin(a) * distanza, PELO, -cos(a) * distanza)


## Il punto della pelle di un pinnacolo all'angolo `a` e alla quota relativa `h` (0-1): forma grande storta, colature
## verticali, terrazze, cima tonda (o piatta dove sta una pagoda).
func _pelle(p: Array, a: float, h: float) -> Vector3:
	var r := float(p[2])
	var alto := float(p[3])
	var seme := float(p[4])
	var rr := 1.0 - 0.26 * pow(h, 0.8) + 0.42 * exp(-h * alto / r * 2.4)
	var cima := 0.86 if p[5] else 0.66
	if h > cima:
		var q := (h - cima) / (1.0 - cima)
		rr *= pow(maxf(0.0, 1.0 - pow(q, 4.0 if p[5] else 1.9)), 0.5)
	var e := Vector3(sin(a), 0, cos(a))
	var y := h * alto / r
	var n1 := _forme.get_noise_3d(e.x * 0.75 + seme * 13.0, y * 0.42, e.z * 0.75)
	var n2 := _forme.get_noise_3d(e.x * 2.9 + seme * 7.0, y * 0.30, e.z * 2.9)
	var n3 := _forme.get_noise_3d(e.x * 1.4, y * 2.6 + seme, e.z * 1.4)
	var storto := Vector3(_forme.get_noise_2d(seme * 5.0, y * 0.35), 0, _forme.get_noise_2d(seme * 9.0, y * 0.35)) * r * 0.30 * h
	return e * r * rr * (1.0 + n1 * 0.55 + n2 * 0.20 + n3 * 0.10) + storto + Vector3(0, h * alto, 0)


func _fai_monti() -> void:
	_mat.monte = _shader("monte", {"origine": Soglia.ORIGINE})
	_mat.pini = _shader("monte", {"origine": Soglia.ORIGINE, "pianta": 1.0})
	var giri := 36
	var lati := 44
	var pini: Array = []
	for p in PICCHI:
		var v := PackedVector3Array()
		var idx := PackedInt32Array()
		for j in range(giri + 1):
			var h := 1.0 - pow(1.0 - float(j) / giri, 1.3)
			for i in range(lati):
				v.append(_pelle(p, TAU * i / lati, h))
		for j in range(giri):
			for i in range(lati):
				var a := j * lati + i
				var b := j * lati + (i + 1) % lati
				idx.append_array([a, a + lati, b, b, a + lati, b + lati])
		var dati := []
		dati.resize(Mesh.ARRAY_MAX)
		dati[Mesh.ARRAY_VERTEX] = v
		dati[Mesh.ARRAY_INDEX] = idx
		var st := SurfaceTool.new()
		st.create_from_arrays(dati)
		st.generate_normals()
		var dove := _verso(p[0], p[1])
		var mesh := st.commit()
		_nodo(mesh, _mat.monte, RIFLESSA, dove)
		# pini sulle cime e sulle terrazze
		var arr := mesh.surface_get_arrays(0)
		var vv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var nn: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var voluti := int(5 + float(p[2]) * 0.7)
		var prove := 0
		while voluti > 0 and prove < 400:
			prove += 1
			var k := _caso.randi_range(0, vv.size() - 1)
			var alta := vv[k].y / float(p[3])
			if nn[k].y < 0.42 or alta < 0.30 or (p[5] and alta > 0.9 and Vector2(vv[k].x, vv[k].z).length() < 4.4):
				continue
			voluti -= 1
			var s := _caso.randf_range(1.6, 3.3)
			pini.append(Transform3D(Basis(Vector3.UP, _caso.randf() * TAU) * Basis(Vector3.RIGHT, _caso.randf_range(-0.14, 0.14)) * Basis().scaled(Vector3(s, s * _caso.randf_range(0.85, 1.25), s)), dove + vv[k] - Vector3(0, 0.2, 0)))
	_sciame(_pino(), _mat.pini, RIFLESSA, pini, [], [])
	# cascate sottili: seguono la parete del pinnacolo dal lato che guarda la terrazza
	_mat.cascata = _shader("cascata")
	for c in [[3, 0.30, 0.80, 1.7], [8, -0.42, 0.74, 1.5], [5, 0.62, 0.70, 2.4]]:
		_cascata(PICCHI[c[0]], c[1], c[2], c[3])


## Un pino storto dei monti: tronco inclinato e palchi piatti, alto circa 2 unità.
func _pino() -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var idx := PackedInt32Array()
	_tubo(v, n, idx, PackedVector3Array([Vector3(0, 0, 0), Vector3(0.10, 0.6, 0), Vector3(0.02, 1.2, 0.05), Vector3(0.16, 1.8, 0)]), PackedFloat32Array([0.10, 0.07, 0.05, 0.02]), 3)
	for palco in [[Vector3(0.45, 0.85, 0.1), 0.50], [Vector3(-0.38, 1.12, -0.12), 0.46], [Vector3(0.30, 1.42, 0.05), 0.42], [Vector3(-0.08, 1.70, 0.1), 0.36], [Vector3(0.18, 1.95, 0), 0.24]]:
		var base := v.size()
		var r: float = palco[1]
		for j in range(3):          # si vedono da lontano e due volte (il riflesso): pochi lati
			var f := float(j) / 2.0
			for i in range(7):
				var a := TAU * i / 7.0
				var rr := r * sin(PI * (0.12 + 0.76 * f)) * (1.0 + 0.28 * _forme.get_noise_3d(cos(a) * 1.7 + base, f * 2.0, sin(a) * 1.7))
				var q := Vector3(cos(a) * rr, (f - 0.5) * r * 0.42, sin(a) * rr)
				v.append(palco[0] + q)
				n.append((q * Vector3(1, 4.0, 1)).normalized())
		for j in range(2):
			for i in range(7):
				var a := base + j * 7 + i
				var b := base + j * 7 + (i + 1) % 7
				idx.append_array([a, a + 7, b, b, a + 7, b + 7])
		for i in range(5):
			idx.append_array([base + 14, base + 14 + i + 2, base + 14 + i + 1])
	return _mesh(v, n, idx)


func _cascata(p: Array, scarto: float, da: float, largo: float) -> void:
	var dove := _verso(p[0], p[1])
	var verso := -Vector3(dove.x, 0, dove.z).normalized()
	var a := atan2(verso.x, verso.z) + scarto
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var fuori := Vector3(sin(a), 0, cos(a))
	var lato := Vector3(cos(a), 0, -sin(a))
	var sporge := 0.0
	for j in range(19):
		var f := float(j) / 18.0
		var h := lerpf(da, 0.02, f)
		var q := _pelle(p, a, h)
		sporge = maxf(sporge, Vector2(q.x, q.z).dot(Vector2(fuori.x, fuori.z)))          # l'acqua cade a piombo dalla sporgenza più larga
		var c := fuori * (sporge + 0.35) + lato * q.dot(lato) + Vector3(0, q.y, 0)
		var w := largo * (0.75 + 0.7 * f)
		for x in [-1.0, 1.0]:
			v.append(c + lato * w * x)
			n.append(fuori)
			uv.append(Vector2(x * 0.5 + 0.5, f))
		if j > 0:
			var b := (j - 1) * 2
			idx.append_array([b, b + 1, b + 2, b + 1, b + 3, b + 2])
	_nodo(_mesh(v, n, idx, PackedColorArray(), uv), _mat.cascata, RIFLESSA, dove)


# ------------------------------------------------------------------ le tre pagode
func _fai_pagode() -> void:
	for id in PAGODE:
		var g: Dictionary = PAGODE[id]
		var p: Array = PICCHI[g.picco]
		_accesi[id] = 0.0
		_mat["torre_" + id] = _shader("torre", {"corpo": g.corpo, "tetto": g.tetto, "luce": g.luce, "origine": Soglia.ORIGINE})
		var t := _nodo(_torre(g.piani, g.lato), _mat["torre_" + id], RIFLESSA, _verso(p[0], p[1]) + _pelle(p, 0.0, 1.0) - Vector3(0, 0.6, 0))
		t.rotation.y = deg_to_rad(-float(p[0])) + 0.35


## Una faccia piana col colore che dice la parte (vedi soglia_torre): punti in senso orario visti da fuori.
static func _faccia(st: Dictionary, q: Array, c: Color) -> void:
	var nn: Vector3 = ((q[2] as Vector3) - q[0]).cross((q[1] as Vector3) - q[0]).normalized()
	var b: int = st.v.size()
	for x in q:
		st.v.append(x)
		st.n.append(nn)
		st.c.append(c)
	st.i.append_array([b, b + 1, b + 2])
	if q.size() > 3:
		st.i.append_array([b, b + 2, b + 3])


## Pagoda a pianta quadrata: ogni piano ha pareti con le finestre, balcone, tetto concavo con gli angoli all'insù; in cima
## un puntale ad anelli.
func _torre(piani: int, lato: float) -> ArrayMesh:
	var st := {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "i": PackedInt32Array()}
	var muro := Color(0, 0, 0)
	var tegola := Color(1, 0, 0)
	var oro := Color(0, 0, 1)
	var y := 0.0
	_scatola4(st, lato * 0.95, lato * 0.90, 0.0, 0.9, Color(0.4, 0, 0))
	y = 0.9
	for k in range(piani):
		var w := lato * 0.5 * (1.0 - 0.115 * k)
		var h := lato * 0.50 * (1.0 - 0.05 * k)
		_scatola4(st, w * 1.18, w * 1.18, y, 0.12, Color(0, 0, 0.6))
		_scatola4(st, w, w, y, h, muro)
		for s in range(4):
			var b := Basis(Vector3.UP, s * PI * 0.5)
			for x in [-0.62, 0.0, 0.62]:
				var m := w * (0.24 if x == 0.0 else 0.20)
				var c := Vector3(x * w, y + h * 0.48, w + 0.03)
				var a := h * (0.36 if x == 0.0 else 0.28)
				_faccia(st, [b * (c + Vector3(-m, a, 0)), b * (c + Vector3(m, a, 0)), b * (c + Vector3(m, -a, 0)), b * (c + Vector3(-m, -a, 0))], Color(0, 1, 0))
			# lanterna appesa a ogni angolo della gronda
			var g := b * Vector3(w * 1.62, y + h * 0.98, w * 1.62)
			for q in range(4):
				var bb := Basis(Vector3.UP, q * PI * 0.5)
				_faccia(st, [g + bb * Vector3(-0.10, 0.0, 0.10), g + bb * Vector3(0.10, 0.0, 0.10), g + bb * Vector3(0.10, -0.30, 0.10), g + bb * Vector3(-0.10, -0.30, 0.10)], Color(0, 0.8, 0))
		y += h
		_tetto4(st, w * 0.72, w * 1.72, y, lato * (0.26 if k < piani - 1 else 0.52), lato * 0.085, tegola, oro)
		y += lato * 0.17
	y += lato * 0.33
	# puntale
	for a in [[0.16, 0.0, 0.5], [0.30, 0.5, 0.10], [0.10, 0.6, 0.35], [0.26, 0.95, 0.10], [0.08, 1.05, 0.35], [0.20, 1.40, 0.10], [0.05, 1.5, 0.9]]:
		_scatola4(st, a[0], a[0] * 0.8, y + a[1], a[2], oro)
	return _mesh(st.v, st.n, st.i, st.c)


static func _scatola4(st: Dictionary, sotto: float, sopra: float, y: float, h: float, c: Color) -> void:
	for s in range(4):
		var b := Basis(Vector3.UP, s * PI * 0.5)
		_faccia(st, [b * Vector3(-sopra, y + h, sopra), b * Vector3(sopra, y + h, sopra), b * Vector3(sotto, y, sotto), b * Vector3(-sotto, y, sotto)], c)
	_faccia(st, [Vector3(-sopra, y + h, -sopra), Vector3(sopra, y + h, -sopra), Vector3(sopra, y + h, sopra), Vector3(-sopra, y + h, sopra)], c)


static func _tetto4(st: Dictionary, dentro: float, fuori: float, y: float, h: float, su: float, c: Color, orlo: Color) -> void:
	var punto := func(b: Basis, u: float, t: float) -> Vector3:
		var m := lerpf(dentro, fuori, t) * (1.0 + 0.05 * pow(absf(u), 4.0) * t)
		return b * Vector3(u * m, y + h * pow(1.0 - t, 1.7) + su * pow(absf(u), 3.2) * t * t * 2.2 - su * 0.4, m)
	for s in range(4):
		var b := Basis(Vector3.UP, s * PI * 0.5)
		for i in range(8):
			var u0 := -1.0 + i * 0.25
			var u1 := u0 + 0.25
			for j in range(3):
				var t0 := j / 3.0
				var t1 := (j + 1) / 3.0
				_faccia(st, [punto.call(b, u0, t0), punto.call(b, u1, t0), punto.call(b, u1, t1), punto.call(b, u0, t1)], c)
			var p0: Vector3 = punto.call(b, u0, 1.0)
			var p1: Vector3 = punto.call(b, u1, 1.0)
			var giu := Vector3(0, -0.10, 0)
			_faccia(st, [p0, p1, p1 + giu, p0 + giu], orlo)
			# sotto la gronda
			var q0 := b * Vector3(u0 * dentro * 1.3, y - su * 0.5, dentro * 1.3)
			var q1 := b * Vector3(u1 * dentro * 1.3, y - su * 0.5, dentro * 1.3)
			_faccia(st, [p0 + giu, p1 + giu, q1, q0], Color(0.45, 0, 0))


# ------------------------------------------------------------------ passerella e lanterne di pietra
func _fai_passerella() -> void:
	_mat.pietra = _shader("pietra", {"colore": Color(0.42, 0.45, 0.55)})
	var lastre: Array = []
	var z := -9.35
	var k := 0
	while z > -31.0:
		var storta := Vector3(_caso.randf_range(-0.012, 0.012), _caso.randf_range(-0.035, 0.035), _caso.randf_range(-0.014, 0.014))
		lastre.append(Transform3D(Basis.from_euler(storta), Vector3(_caso.randf_range(-0.07, 0.07), PELO + 0.20 + _caso.randf_range(-0.03, 0.03), z)))
		z -= 1.62
		k += 1
	_mat.passerella = _shader("pietra", {"colore": Color(0.38, 0.40, 0.47), "lucida": 0.35, "lumi": 9.0, "muschio": 0.4})
	_sciame(_lastrone(Vector3(2.7, 0.40, 1.46), 0.05), _mat.passerella, VICINA, lastre, [], [])
	var pali: Array = []
	for zz in [-10.2, -14.2, -18.2, -22.2]:
		for x in [-1.95, 1.95]:
			pali.append(Transform3D(Basis(Vector3.UP, _caso.randf() * 0.2), Vector3(x, PELO, zz)))
	var corpo := _tornio([Vector2(0.0, 0.0), Vector2(0.34, 0.0), Vector2(0.34, 0.16), Vector2(0.24, 0.24), Vector2(0.13, 0.34), Vector2(0.12, 0.92), Vector2(0.20, 1.02), Vector2(0.27, 1.08), Vector2(0.27, 1.14), Vector2(0.17, 1.15),
			Vector2(0.17, 1.17), Vector2(0.10, 1.17), Vector2(0.10, 1.46), Vector2(0.17, 1.46), Vector2(0.17, 1.48), Vector2(0.36, 1.47), Vector2(0.37, 1.51), Vector2(0.20, 1.63), Vector2(0.09, 1.71), Vector2(0.06, 1.76), Vector2(0.075, 1.82), Vector2(0.0, 1.92)], 6)
	_gira_fuori(corpo)
	_sciame(corpo, _mat.pietra, RIFLESSA | VICINA, pali, [], [])
	_mat.lume = _carta(Color(1.0, 0.60, 0.26), 2.1)
	var luce := _tornio([Vector2(0.155, 1.17), Vector2(0.155, 1.46)], 6)
	_sciame(luce, _mat.lume, RIFLESSA | VICINA, pali, [], [])
	for p in pali:
		_bagliori_lontani.append([p.origin + Vector3(0, 1.32, 0), 1.9, Color(1.0, 0.55, 0.22, 0.42)])


## Materiale che fa luce senza riceverne (carta di lanterne): vale anche nel riflesso.
static func _carta(c: Color, forza: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(c.r * forza, c.g * forza, c.b * forza)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_fog = true
	return m


## Lastra di pietra con gli spigoli smussati.
static func _lastrone(dim: Vector3, sm: float) -> ArrayMesh:
	var st := {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "i": PackedInt32Array()}
	var x := dim.x * 0.5
	var z := dim.z * 0.5
	var y := dim.y * 0.5
	_faccia(st, [Vector3(-x + sm, y, -z + sm), Vector3(x - sm, y, -z + sm), Vector3(x - sm, y, z - sm), Vector3(-x + sm, y, z - sm)], Color.WHITE)
	for s in range(4):
		var b := Basis(Vector3.UP, s * PI * 0.5)
		var l := x if s % 2 == 0 else z
		var d := z if s % 2 == 0 else x
		_faccia(st, [b * Vector3(-l + sm, y, d - sm), b * Vector3(l - sm, y, d - sm), b * Vector3(l, y - sm, d), b * Vector3(-l, y - sm, d)], Color.WHITE)
		_faccia(st, [b * Vector3(-l, y - sm, d), b * Vector3(l, y - sm, d), b * Vector3(l, -y, d), b * Vector3(-l, -y, d)], Color.WHITE)
	return _mesh(st.v, st.n, st.i, st.c)


## Le sezioni disegnate dal basso in alto escono dal tornio con le normali in dentro: le rovescia.
static func _gira_fuori(m: ArrayMesh) -> void:
	var a := m.surface_get_arrays(0)
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	for i in range(n.size()):
		n[i] = -n[i]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for i in range(0, idx.size(), 3):
		var t := idx[i + 1]
		idx[i + 1] = idx[i + 2]
		idx[i + 2] = t
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_INDEX] = idx
	m.clear_surfaces()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)


# ------------------------------------------------------------------ bracieri
var _bagliori_lontani: Array = []        # [posizione, larghezza, colore]: aloni che stanno anche nel riflesso
var _bagliori_vicini: Array = []


func _fai_bracieri() -> void:
	_mat.bronzo = Edifici.mat(Color(0.44, 0.31, 0.17), 0.34, 0.85)
	var conca := _tornio([Vector2(0.0, 0.0), Vector2(0.46, 0.0), Vector2(0.47, 0.07), Vector2(0.38, 0.11), Vector2(0.24, 0.16), Vector2(0.15, 0.30), Vector2(0.135, 0.52), Vector2(0.20, 0.58), Vector2(0.20, 0.62), Vector2(0.14, 0.66),
			Vector2(0.20, 0.72), Vector2(0.38, 0.79), Vector2(0.52, 0.90), Vector2(0.585, 1.03), Vector2(0.62, 1.05), Vector2(0.62, 1.09), Vector2(0.56, 1.10), Vector2(0.50, 1.02), Vector2(0.0, 0.97)], 28)
	_gira_fuori(conca)
	for x in [-1.0, 1.0]:
		var dove := Vector3(x * 4.25, 0.0, -2.7)
		_nodo(conca, _mat.bronzo, VICINA, dove, true)
		var q := QuadMesh.new()
		q.size = Vector2(1, 1)
		var fiamma := _nodo(q, _shader("fiamma", {"fase": 0.31 + 0.44 * x, "forza": 1.0}), VICINA, dove + Vector3(0, 1.0 + 0.74, 0))
		fiamma.scale = Vector3(1.45, 1.60, 1.0)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.56, 0.24)
		l.omni_range = 10.0
		l.omni_attenuation = 1.15
		l.layers = 1
		l.light_cull_mask = 1 | SCHIERA | VICINA
		l.position = dove + Vector3(0, 1.75, 0.15)
		add_child(l)
		_bracieri.append(l)
		_bagliori_vicini.append([dove + Vector3(0, 1.50, 0), 3.6, Color(1.0, 0.40, 0.12, 0.26)])
	# brace nella conca
	var brace := CylinderMesh.new()
	brace.top_radius = 0.50
	brace.bottom_radius = 0.50
	brace.height = 0.02
	brace.radial_segments = 20
	for x in [-1.0, 1.0]:
		_nodo(brace, _carta(Color(1.0, 0.30, 0.06), 0.75), VICINA, Vector3(x * 4.25, 1.035, -2.7))


# ------------------------------------------------------------------ stendardi
func _fai_stendardi() -> void:
	_mat.stendardo = _shader("stendardo", {"lati": 0.72 / 3.3})
	_mat.legno = _shader("pietra", {"colore": Color(0.13, 0.075, 0.06), "muschio": 0.0})
	var telo := PlaneMesh.new()
	telo.orientation = PlaneMesh.FACE_Z
	telo.size = Vector2(0.72, 3.3)
	telo.subdivide_width = 3
	telo.subdivide_depth = 26
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var idx := PackedInt32Array()
	_tubo(v, n, idx, PackedVector3Array([Vector3(0, 0, 0), Vector3(0, 2.5, 0), Vector3(0, 5.0, 0)]), PackedFloat32Array([0.062, 0.052, 0.040]), 10)
	_tubo(v, n, idx, PackedVector3Array([Vector3(-0.06, 4.62, 0), Vector3(0.5, 4.64, 0), Vector3(1.02, 4.70, 0)]), PackedFloat32Array([0.026, 0.024, 0.020]), 8)
	var asta := _mesh(v, n, idx)
	var base := _tornio([Vector2(0.0, 0.0), Vector2(0.30, 0.0), Vector2(0.30, 0.16), Vector2(0.24, 0.22), Vector2(0.17, 0.26), Vector2(0.13, 0.42), Vector2(0.0, 0.42)], 8)
	_gira_fuori(base)
	var punta := _tornio([Vector2(0.0, 4.96), Vector2(0.05, 4.98), Vector2(0.09, 5.05), Vector2(0.05, 5.13), Vector2(0.035, 5.18), Vector2(0.06, 5.24), Vector2(0.0, 5.46)], 10)
	_gira_fuori(punta)
	for x in [-1.0, 1.0]:
		for k in range(2):
			var dove := Vector3(x * (5.55 if k == 0 else 6.75), 0, -4.35 if k == 0 else -1.7)
			var giro := Basis(Vector3.UP, 0.0 if x > 0.0 else PI)
			for m in [[asta, _mat.legno], [base, _mat.pietra], [punta, _mat.bronzo]]:
				_nodo(m[0], m[1], VICINA, dove, true).basis = giro
			_nodo(telo, _mat.stendardo, VICINA, dove + Vector3(x * 0.54, 4.60 - 1.65, 0.0), true)


# ------------------------------------------------------------------ lanterne
func _fai_lanterne() -> void:
	# quelle che salgono nel cielo
	_mat.lanterne = _shader("lanterna", {"moto": 1.0, "origine": Soglia.ORIGINE})
	var carta := _tornio([Vector2(0.30, 0.0), Vector2(0.35, 0.22), Vector2(0.41, 0.50), Vector2(0.415, 0.74), Vector2(0.36, 0.94), Vector2(0.22, 1.06), Vector2(0.0, 1.10)], 14)
	_gira_fuori(carta)
	var posti: Array = []
	var colori: Array = []
	var dati: Array = []
	for i in range(34):
		var lontano := pow(float(i) / 34.0, 1.4)
		var d := lerpf(24.0, 150.0, lontano)
		var az := _caso.randf_range(-40.0, 40.0)
		if absf(az) < 9.0 and d < 60.0:
			az += signf(az) * 11.0          # davanti alla luna solo quelle lontane
		var q := _verso(az, d) + Vector3(0, _caso.randf_range(0.6, 2.5), 0)
		posti.append(Transform3D(Basis().scaled(Vector3.ONE * _caso.randf_range(0.85, 1.35) * (1.0 + 0.9 * lontano)), q))
		colori.append([Color(1.0, 0.72, 0.42), Color(1.0, 0.60, 0.50), Color(1.0, 0.82, 0.55)][i % 3])
		dati.append(Color(_caso.randf(), _caso.randf_range(16.0, 30.0) + d * 0.36, _caso.randf_range(120.0, 230.0), 0.0))
	_sciame(carta, _mat.lanterne, RIFLESSA, posti, colori, dati, 80.0)
	# i lumini a fiore di loto sull'acqua
	_mat.lumini = _shader("lanterna", {"moto": 2.0, "origine": Soglia.ORIGINE})
	posti = []
	colori = []
	dati = []
	var tinte := [Color(1.0, 0.42, 0.40, 1.0), Color(1.0, 0.58, 0.30, 1.0), Color(1.0, 0.36, 0.52, 1.0), Color(1.0, 0.70, 0.44, 1.0)]
	for i in range(30):
		var az := _caso.randf_range(-46.0, 46.0)
		var d := lerpf(11.5, 62.0, pow(_caso.randf(), 1.7))
		var q := Vector3(sin(deg_to_rad(az)) * d, PELO + 0.03, -cos(deg_to_rad(az)) * d)
		if absf(q.x) < 2.7 and q.z > -33.0 or q.length() < 9.8:
			q.x += signf(q.x) * 3.6
			q.z -= 1.5
		var s := _caso.randf_range(1.05, 1.6)
		posti.append(Transform3D(Basis(Vector3.UP, _caso.randf() * TAU).scaled(Vector3.ONE * s), q))
		colori.append(tinte[i % 4])
		dati.append(Color(_caso.randf(), 0, 0, 0))
		_bagliori_lontani.append([q + Vector3(0, 0.22, 0), 1.7 * s, Color(1.0, 0.44, 0.20, 0.34)])
	_sciame(_lumino(), _mat.lumini, RIFLESSA, posti, colori, dati)


## Lumino a fiore di loto: due giri di petali incurvati attorno alla fiamma, largo circa 70 cm.
static func _lumino() -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var idx := PackedInt32Array()
	for giro in range(2):
		var quanti := 8
		for k in range(quanti):
			var a := TAU * (k + 0.5 * giro) / quanti
			var e := Vector3(sin(a), 0, cos(a))
			var lato := Vector3(cos(a), 0, -sin(a))
			var base := v.size()
			var lung := 0.34 if giro == 0 else 0.24
			var su := 0.10 if giro == 0 else 0.22
			for j in range(4):
				var t := j / 3.0
				var w: float = [0.035, 0.085, 0.075, 0.0][j]
				var c := e * (0.05 + lung * t) + Vector3(0, 0.01 + su * t * t + 0.03 * t, 0)
				for x in [-1.0, 0.0, 1.0]:
					v.append(c + lato * w * x + Vector3(0, 0.03 * absf(x) * t, 0))
					n.append(Vector3.UP)
			for j in range(3):
				for x in range(2):
					var q := base + j * 3 + x
					idx.append_array([q, q + 1, q + 3, q + 1, q + 4, q + 3])
	return _mesh(v, n, idx)


# ------------------------------------------------------------------ luce nell'aria
func _fai_aloni() -> void:
	_mat.luce = _shader("luce")
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	var posti: Array = []
	var colori: Array = []
	var dati: Array = []
	for b in _bagliori_lontani:
		posti.append(Transform3D(Basis().scaled(Vector3(b[1], b[1], 1)), b[0]))
		colori.append(b[2])
		dati.append(Color(0, _caso.randf(), 0, 0))
	# per ogni pagoda: il fascio che sale nel cielo e l'alone attorno (spenti finché il regno non è scelto)
	for id in PAGODE:
		var g: Dictionary = PAGODE[id]
		var p: Array = PICCHI[g.picco]
		var piede := _verso(p[0], p[1]) + _pelle(p, 0.0, 1.0)
		var alta := float(g.lato) * float(g.piani) * 0.66
		_fasci[id] = posti.size()
		posti.append(Transform3D(Basis().scaled(Vector3(15.0, 120.0, 1)), piede + Vector3(0, 60.0 + alta * 0.75, 0)))
		colori.append(Color(g.luce, 0.0))
		dati.append(Color(1, _caso.randf(), 0, 0))
		posti.append(Transform3D(Basis().scaled(Vector3(alta * 3.6, alta * 3.2, 1)), piede + Vector3(0, alta * 0.55, 0)))
		colori.append(Color(g.luce, 0.0))
		dati.append(Color(0, _caso.randf(), 0, 0))
	_luci_lontane = _sciame(q, _mat.luce, RIFLESSA, posti, colori, dati, 60.0)
	# da questa parte: gli aloni dei bracieri e i raggi della luna che passano dall'anello
	posti = []
	colori = []
	dati = []
	for b in _bagliori_vicini:
		posti.append(Transform3D(Basis().scaled(Vector3(b[1], b[1], 1)), b[0]))
		colori.append(b[2])
		dati.append(Color(0, _caso.randf(), 0, 0))
	_sciame(q, _mat.luce, VICINA, posti, colori, dati, 4.0)


func _fai_nebbie() -> void:
	_mat.foschia = _shader("foschia", {"origine": Soglia.ORIGINE})
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	var posti: Array = []
	var dati: Array = []
	for t in [[-11.8, 46.0, 1.5, 0.34, 13.0], [-16.2, 60.0, 2.1, 0.42, 17.0], [-28.6, 86.0, 3.0, 0.62, 22.0], [-40.0, 120.0, 4.2, 0.70, 30.0], [-64.0, 190.0, 6.5, 0.72, 42.0], [-98.0, 280.0, 9.0, 0.72, 60.0], [-165.0, 460.0, 15.0, 0.70, 95.0]]:
		posti.append(Transform3D(Basis().scaled(Vector3(t[1], t[2], 1)), Vector3(0, PELO + float(t[2]) * 0.5 - 0.02, t[0])))
		dati.append(Color(_caso.randf(), t[3], t[4], 0))
	_sciame(q, _mat.foschia, VICINA, posti, [], dati, 2.0)


# ------------------------------------------------------------------ il ramo fiorito e i petali
func _fai_ramo() -> void:
	_mat.corteccia = _shader("pietra", {"colore": Color(0.20, 0.135, 0.125), "muschio": 0.5, "bagna": -3.0})
	_mat.fiori = _shader("fiore")
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var idx := PackedInt32Array()
	var fiori: Array = []
	# un ciliegio piangente nato sulla riva, a destra: il tronco resta fuori campo, i rami passano sopra la terrazza
	var rami := [
		[[Vector3(8.6, -0.6, -0.9), Vector3(8.2, 1.2, -0.7), Vector3(7.7, 2.9, -0.6), Vector3(6.6, 4.5, -0.7), Vector3(5.2, 5.5, -1.0), Vector3(3.9, 5.75, -1.5), Vector3(2.7, 5.45, -2.1)], 0.34, 0.022],
		[[Vector3(6.6, 4.5, -0.7), Vector3(5.7, 5.2, 0.3), Vector3(4.5, 5.45, 1.2), Vector3(3.4, 5.25, 2.0), Vector3(2.55, 4.85, 2.5)], 0.11, 0.014],
		[[Vector3(7.2, 3.7, -0.6), Vector3(6.6, 4.7, -2.1), Vector3(5.6, 5.1, -3.5), Vector3(4.5, 4.9, -4.7), Vector3(3.8, 4.5, -5.5)], 0.13, 0.014],
		[[Vector3(5.2, 5.5, -1.0), Vector3(4.6, 6.1, -0.4), Vector3(3.7, 6.35, 0.3), Vector3(2.9, 6.15, 0.8)], 0.06, 0.012]]
	for r in rami:
		var linea := _curva(r[0], 7)
		var raggi := PackedFloat32Array()
		for i in range(linea.size()):
			var f := float(i) / (linea.size() - 1)
			raggi.append(lerpf(r[1], r[2], pow(f, 0.6)))
			if i > 0 and i < linea.size() - 1:          # nodi e storture
				linea[i] += Vector3(_forme.get_noise_2d(i * 0.7, r[1] * 90.0), _forme.get_noise_2d(i * 0.7, r[1] * 90.0 + 30.0), _forme.get_noise_2d(i * 0.7, r[1] * 90.0 + 60.0)) * 0.13
		_tubo(v, n, idx, linea, raggi, 9 if r[1] > 0.2 else 7)
		# i rametti che pendono, con i fiori lungo tutto il filo
		var da := int(linea.size() * (0.42 if r[1] > 0.2 else 0.22))
		for i in range(da, linea.size()):
			var quanti := 2 if _caso.randf() < 0.45 else 1
			for q in range(quanti):
				_pendente(v, n, idx, fiori, linea[i], raggi[i])
			if raggi[i] < 0.12:          # mazzetti sul legno
				for q in range(5):
					_fiorisce(fiori, linea[i] + Vector3(_caso.randf_range(-0.13, 0.13), _caso.randf_range(-0.07, 0.12), _caso.randf_range(-0.13, 0.13)))
	_nodo(_mesh(v, n, idx), _mat.corteccia, RAMO)
	_sciame(_fiore(), _mat.fiori, RAMO, fiori, [], [])
	# lo scoglio su cui è nato
	var sc := SphereMesh.new()
	sc.radius = 1.9
	sc.height = 2.2
	sc.radial_segments = 24
	sc.rings = 12
	_nodo(sc, _shader("pietra", {"colore": Color(0.22, 0.24, 0.30)}), VICINA, Vector3(9.3, PELO - 0.2, -0.9))


func _pendente(v: PackedVector3Array, n: PackedVector3Array, idx: PackedInt32Array, fiori: Array, da: Vector3, grosso: float) -> void:
	var lung := _caso.randf_range(0.5, 1.25) + (0.8 if _caso.randf() < 0.32 else 0.0)
	# mai addosso alle figure: sopra il centro della terrazza i fili restano alti
	var minimo := 3.55 if Vector2(da.x, da.z).length() < 3.6 else 2.95
	lung = minf(lung, da.y - minimo)
	if lung < 0.25:
		return
	var a := _caso.randf() * TAU
	var fuori := Vector3(cos(a), 0.25, sin(a)) * _caso.randf_range(0.18, 0.55)
	var linea := PackedVector3Array()
	var raggi := PackedFloat32Array()
	var passi := maxi(5, int(lung / 0.095))
	for i in range(passi + 1):
		var f := float(i) / passi
		var q := da + fuori * (1.0 - exp(-f * 3.0)) + Vector3(0, -lung * pow(f, 1.45) + fuori.y * 0.3 * sin(f * PI), 0)
		q += Vector3(_forme.get_noise_2d(f * 2.0, da.x * 31.0), 0, _forme.get_noise_2d(f * 2.0, da.z * 31.0 + 9.0)) * 0.10 * f
		linea.append(q)
		raggi.append(lerpf(minf(0.014, grosso * 0.6), 0.003, f))
		if f > 0.08:
			for k in range(1 + int(_caso.randf() < 0.50 * (1.2 - f))):
				_fiorisce(fiori, q + Vector3(_caso.randf_range(-0.035, 0.035), _caso.randf_range(-0.03, 0.03), _caso.randf_range(-0.035, 0.035)))
	_tubo(v, n, idx, linea, raggi, 4)


func _fiorisce(fiori: Array, q: Vector3) -> void:
	# i fiori guardano in fuori e un po' in giù, dalla parte della visuale più spesso che no
	var su := Vector3(_caso.randf_range(-1, 1), _caso.randf_range(-0.8, 0.5), _caso.randf_range(-0.5, 1.2)).normalized()
	var x := su.cross(Vector3(0.3, 0.2, 1.0)).normalized()
	var b := Basis(x, su, x.cross(su)).rotated(su, _caso.randf() * TAU)
	fiori.append(Transform3D(b.scaled(Vector3.ONE * _caso.randf_range(0.080, 0.118)), q))


## Un fiore di ciliegio: cinque petali incavati con la tacca in punta e un ciuffo di stami. Largo 1, guarda verso +Y.
static func _fiore() -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var idx := PackedInt32Array()
	for k in range(5):
		var a := TAU * k / 5.0
		var e := Vector3(sin(a), 0, cos(a))
		var lato := Vector3(cos(a), 0, -sin(a))
		var base := v.size()
		# (lungo, largo, quota, tinta)
		for q in [[0.03, 0.0, 0.0, 0.0], [0.27, -0.175, 0.080, 0.45], [0.27, 0.175, 0.080, 0.45], [0.475, -0.125, 0.150, 0.95], [0.415, 0.0, 0.105, 0.85], [0.475, 0.125, 0.150, 0.95]]:
			v.append(e * q[0] + lato * q[1] + Vector3(0, q[2], 0))
			n.append((Vector3(0, 1, 0) - e * 0.35 - lato * q[1] * 1.6).normalized())
			c.append(Color(q[3], 0, 0))
		idx.append_array([base, base + 1, base + 2, base + 1, base + 3, base + 4, base + 1, base + 4, base + 2, base + 4, base + 5, base + 2])
	for k in range(5):
		var a := TAU * (k + 0.5) / 5.0
		var e := Vector3(sin(a), 0, cos(a))
		var lato := Vector3(cos(a), 0, -sin(a)) * 0.022
		var base := v.size()
		for q in [Vector3(0, 0.02, 0), e * 0.14 + Vector3(0, 0.16, 0) + lato * 2.0, e * 0.14 + Vector3(0, 0.16, 0) - lato * 2.0]:
			v.append(q)
			n.append(Vector3.UP)
			c.append(Color(0, 1, 0))
		idx.append_array([base, base + 1, base + 2])
	return _mesh(v, n, idx, c)


## Un petalo sciolto: lungo 1, incavato come un cucchiaio, tondo, con la tacca in punta. Passa anche a un metro dalla
## visuale (il volto), perciò ha il contorno liscio.
static func _petalo() -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var idx := PackedInt32Array()
	for i in range(7):
		var u := i / 6.0
		var mezzo := 0.36 * pow(sin(PI * (0.03 + 0.78 * u)), 0.85)
		for j in range(5):
			var w := j / 2.0 - 1.0
			var lungo := u * (1.0 - 0.17 * w * w * u) - 0.11 * pow(u, 5.0) * (1.0 - absf(w))
			v.append(Vector3(w * mezzo, 0.20 * w * w * sin(PI * minf(u * 1.1, 1.0)) + 0.20 * u * u, lungo - 0.5))
			n.append(Vector3(-w * 0.62 * sin(PI * minf(u * 1.1, 1.0)), 1.0, -0.40 * u).normalized())
			c.append(Color(u, 0, 0))
			if i > 0 and j > 0:
				var q := i * 5 + j
				idx.append_array([q - 6, q - 5, q - 1, q - 5, q, q - 1])
	return _mesh(v, n, idx, c)


func _fai_aria() -> void:
	_petalo_mesh = _petalo()
	_mat.petali = _shader("petali")
	var posti: Array = []
	var dati: Array = []
	for i in range(80):
		posti.append(Transform3D(Basis(), Vector3(0.8, 2.75, -0.6)))
		dati.append(Color(_caso.randf(), _caso.randf(), _caso.randf(), _caso.randf_range(0.055, 0.095)))
	_sciame(_petalo_mesh, _mat.petali, VICINA, posti, [], dati, 12.0)
	# lucciole sull'acqua e attorno alla terrazza, e pulviscolo di luna
	_mat.lucciole = _shader("lucciole")
	posti = []
	dati = []
	var colori: Array = []
	for i in range(74):
		var fredda := i >= 34
		var a := _caso.randf() * TAU
		var r := _caso.randf_range(5.0, 17.0) if not fredda else _caso.randf_range(0.8, 8.5)
		posti.append(Transform3D(Basis(), Vector3(sin(a) * r, _caso.randf_range(-0.1, 2.4) if not fredda else _caso.randf_range(0.2, 3.8), -cos(a) * r - (3.0 if not fredda else 0.5))))
		colori.append(Color(0.62, 0.95, 0.25, 1.0) if not fredda else Color(0.16, 0.24, 0.42, 0.0))
		dati.append(Color(_caso.randf(), _caso.randf_range(0.35, 1.1), _caso.randf_range(0.35, 0.8) if not fredda else 0.22, _caso.randf_range(0.07, 0.11) if not fredda else _caso.randf_range(0.025, 0.045)))
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	_sciame(q, _mat.lucciole, VICINA, posti, colori, dati, 4.0)
	# le faville dei bracieri
	posti = []
	colori = []
	dati = []
	for x in [-1.0, 1.0]:
		for i in range(16):
			posti.append(Transform3D(Basis(), Vector3(x * 4.25 + _caso.randf_range(-0.25, 0.25), 1.2, -2.7 + _caso.randf_range(-0.25, 0.25))))
			colori.append(Color(1.0, 0.46, 0.14, 0.0))
			dati.append(Color(_caso.randf(), _caso.randf_range(1.6, 3.4), _caso.randf_range(0.28, 0.55), _caso.randf_range(0.030, 0.055)))
	_mat.faville = _shader("lucciole", {"salgono": 1.0})
	_sciame(q, _mat.faville, VICINA, posti, colori, dati, 5.0)
