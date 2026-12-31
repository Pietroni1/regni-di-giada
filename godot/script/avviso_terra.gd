class_name AvvisoTerra
extends Node3D
## Gli avvisi a terra dei colpi grossi: la terra si apre. L'orlo è una spaccatura accesa e un giro di denti di pietra che spuntano: c'è tutto subito, e dice fin dove. Dentro il fuoco corre nelle
## crepe dal centro e arriva all'orlo nell'istante del colpo: quanto manca si legge da lì, senza numeri e senza cerchi disegnati. Poi salta tutto in aria e si raffredda.
## Tre modi: PERICOLO (togliersi), RIPARO (dentro si è al sicuro: denti di giada, e il fuoco arriva da fuori), POZZA (crosta che arde e resta). Il rosso è sempre quello, ovunque: è una regola da
## imparare una volta; del posto è la pietra.
## Due disegni ad avviso (la pelle stesa sul terreno e le pietre). I movimenti li fanno gli shader (avviso_terra, avviso_sassi), qui si tiene solo il tempo. Sul piano (le Prove, dove le trappole
## scattano di continuo) pelle e pietre sono le stesse per tutti gli avvisi larghi uguale.

enum { PERICOLO, RIPARO, POZZA }

const DOPO := 1.5                      # quanto resta dopo il colpo: le pietre ricadono, le crepe si raffreddano
const TOLLERA := 0.35                  # se il colpo non arriva entro questo tempo (chi lo caricava è morto) si spegne e basta
const FUORI := 18.0                    # quanto si vede bruciare fuori da un riparo
const ROSSO := Color(1.0, 0.20, 0.04)
const GIADA := Color(0.14, 0.95, 0.44)

static var vivi: Array[AvvisoTerra] = []
static var _pelli := {}
static var _giri := {}
static var _mat_pelle: ShaderMaterial
static var _mat_sassi := {}
static var _sasso: ArrayMesh

var raggio := 4.0
var tipo := PERICOLO
var trappola := false
var _dura := 2.0
var _t := 0.0
var _dopo := -1.0                      # secondi dal colpo (< 0: non è ancora arrivato)
var _spento := -1.0                    # secondi da quando si è spento senza colpo
var _nasce := 0.0                      # solo per gli schianti senza avviso: le pietre vengono su di colpo
var _seme := 0.0
var _quote := PackedFloat32Array()     # le altezze del terreno attorno, a griglia: chiederle una per vertice costerebbe qualche millesimo ad avviso
var _lato := 0
var _passo := 1.0
var _da := Vector2.ZERO
var _pelle: MeshInstance3D
var _pietre: MultiMeshInstance3D
var _lume: OmniLight3D
var _fuoco: CPUParticles3D


## Apre un avviso sul terreno in `punto`: il colpo arriva fra `ms` millesimi (per una pozza: quanto dura). `trappola`: quelli delle Prove, più leggeri.
static func apri(dove: Node, punto: Vector3, largo: float, ms: float, che := PERICOLO, da_trappola := false) -> AvvisoTerra:
	var a := AvvisoTerra.new()
	a.raggio = maxf(largo, 0.5)
	a.tipo = che
	a.trappola = da_trappola
	a._dura = maxf(ms / 1000.0, 0.15)
	a.position = Vector3(punto.x, Dati.altezza(punto.x, punto.z), punto.z)
	a._fai()
	dove.add_child(a)
	vivi.append(a)
	return a


## Il colpo arriva: se il suo avviso è aperto scoppia quello, sennò la terra si spacca di colpo. `dentro` > 0: era un riparo largo così.
static func colpo(dove: Node, punto: Vector3, largo: float, dentro := 0.0, da_trappola := false) -> AvvisoTerra:
	var meglio: AvvisoTerra = null
	for a in vivi:
		if not is_instance_valid(a) or a.tipo == POZZA or a._dopo >= 0.0 or a._spento >= 0.0:
			continue
		if (a.tipo == RIPARO) != (dentro > 0.0) or absf(a.raggio - (dentro if dentro > 0.0 else largo)) > 0.6 or Vector2(a.position.x - punto.x, a.position.z - punto.z).length() > 1.5:
			continue
		if meglio == null or a._t > meglio._t:
			meglio = a
	if meglio == null:
		meglio = apri(dove, punto, dentro if dentro > 0.0 else largo, 1000.0, RIPARO if dentro > 0.0 else PERICOLO, da_trappola)
		meglio._nasce = 1.0
	meglio.scoppia()
	return meglio


func scoppia() -> void:
	if _dopo < 0.0 and _spento < 0.0:
		_dopo = 0.0
		_mostra()


## Quanta parte dell'attesa è passata (0-1); 2 se il colpo è già arrivato o se è spento.
func quanto() -> float:
	return clampf(_t / _dura, 0.0, 1.0) if _dopo < 0.0 and _spento < 0.0 else 2.0


## Interrotto: le pietre rientrano, le crepe si spengono, nessun colpo.
func smetti() -> void:
	if _dopo < 0.0 and _spento < 0.0:
		_spento = 0.0
		if _fuoco != null:
			_fuoco.emitting = false


func _exit_tree() -> void:
	vivi.erase(self)


func _process(dt: float) -> void:
	_t += dt / maxf(Engine.time_scale, 0.05)          # il fermo-immagine dei colpi pesanti rallenta quello che si vede, non il server: contato col tempo rallentato, l'avviso si chiudeva in ritardo
	if _dopo >= 0.0:
		_dopo += dt
		_nasce = maxf(0.0, _nasce - dt * 12.0)
		if _dopo > DOPO:
			queue_free()
	elif _spento >= 0.0:
		_spento += dt
		if _spento > 0.5:
			queue_free()
	elif tipo == POZZA:
		if _t > _dura:
			queue_free()
		elif _fuoco != null and _t > _dura - 0.7:
			_fuoco.emitting = false
	elif _t > _dura + TOLLERA + Rete.giro / 1000.0:          # (il colpo arriva un giro dopo che l'avviso si è chiuso: Rete.in_tempo)
		smetti()
	_mostra()


func _mostra() -> void:
	var prima := clampf(_t / _dura, 0.0, 1.0)
	if tipo == POZZA:                           # brucia uguale finché dura: si accende in un quarto di secondo e si spegne solo nell'ultimo mezzo
		prima = minf(0.5, _t * 0.4) if _t < _dura - 0.5 else lerpf(0.86, 1.0, clampf(1.0 - (_dura - _t) * 2.0, 0.0, 1.0))
	var fase := prima if _dopo < 0.0 else 1.0
	var via := clampf(_spento / 0.45, 0.0, 1.0) if _spento >= 0.0 else 0.0
	var tinta := GIADA if tipo == RIPARO else ROSSO
	_pelle.set_instance_shader_parameter(&"stato", Vector4(minf(prima, 0.999) if _dopo < 0.0 else 1.0 + _dopo / DOPO, raggio, tipo, _seme))
	_pelle.set_instance_shader_parameter(&"colore", Color(tinta, 1.0 - via))
	if _pietre != null:
		var giu := maxf(via, _nasce)
		if tipo == POZZA:                       # attorno a una pozza spuntano subito e restano
			fase = clampf(_t / 0.5, 0.0, 1.0) * 0.7
			giu = maxf(giu, clampf((_t - _dura + 0.6) / 0.6, 0.0, 1.0))
		_pietre.set_instance_shader_parameter(&"stato", Vector4(fase, maxf(_dopo, 0.0), tipo, giu))
	if _lume != null:
		var forza := 0.25 + 0.9 * prima * prima
		if _dopo >= 0.0:
			forza = 3.4 * exp(-_dopo * 7.0)
		elif tipo == POZZA:
			forza = (0.8 + 0.14 * sin(_t * 9.0) + 0.1 * sin(_t * 23.0)) * clampf(_t * 4.0, 0.0, 1.0) * clampf((_dura - _t) * 1.6, 0.0, 1.0)
		_lume.light_energy = forza * (1.0 - via)


func _fai() -> void:
	_seme = randf()
	var piano := _in_piano()
	if _mat_pelle == null:
		_mat_pelle = ShaderMaterial.new()
		_mat_pelle.shader = load("res://shader/avviso_terra.gdshader")
		_mat_pelle.render_priority = -4          # dopo l'acqua (-10) e prima di tutto il resto: fiamme e fumi le stanno sopra
	_pelle = MeshInstance3D.new()
	_pelle.mesh = _stendi(piano)
	_pelle.material_override = _mat_pelle
	_pelle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pelle.scale = Vector3(raggio, 1.0, raggio)
	_pelle.rotation.y = 0.0
	add_child(_pelle)
	_pietre = MultiMeshInstance3D.new()
	_pietre.multimesh = _spunta(piano)
	_pietre.material_override = _pietra_di(position)
	_pietre.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pietre.set_instance_shader_parameter(&"colore", GIADA if tipo == RIPARO else ROSSO)
	add_child(_pietre)
	if not trappola:
		_lume = OmniLight3D.new()
		_lume.light_color = Color(0.55, 1.0, 0.72) if tipo == RIPARO else Color(1.0, 0.62, 0.36)
		_lume.omni_range = 3.0 + raggio * 1.3
		_lume.position.y = 0.7 + raggio * 0.10
		_lume.light_energy = 0.0
		add_child(_lume)
	if tipo == POZZA:
		_fuoco = Equip.particelle(self, clampi(int(raggio * raggio * 1.5), 8, 26), 0.6, 0.85, ROSSO, ROSSO, 1.0, false)
		Equip.a_lingue(_fuoco, Vector2(0.52, 0.95), Color(1.0, 0.42, 0.10))
		_fuoco.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		_fuoco.emission_ring_axis = Vector3.UP
		_fuoco.emission_ring_radius = raggio * 0.82
		_fuoco.emission_ring_inner_radius = 0.0
		_fuoco.emission_ring_height = 0.05
		_fuoco.direction = Vector3.UP
		_fuoco.spread = 9.0
		_fuoco.initial_velocity_min = 0.25
		_fuoco.initial_velocity_max = 0.8
		_fuoco.gravity = Vector3(0, 0.7, 0)
		_fuoco.scale_amount_min = 0.45
		_fuoco.scale_amount_max = 1.15
		_fuoco.emitting = true
	_mostra()


## Pavimento o pianura: pelle e pietre si possono riusare.
func _in_piano() -> bool:
	var giro := raggio + (FUORI if tipo == RIPARO else 0.5)
	for i in range(8):
		var a := TAU * i / 8.0
		for q in [0.5, 1.0]:
			if absf(Dati.altezza(position.x + cos(a) * giro * q, position.z + sin(a) * giro * q) - position.y) > 0.012:
				_misura(giro)
				return false
	return true


## Le altezze nei nodi della griglia del terreno (gli stessi vertici di `Mondo._pezzi_terreno` e `TerraLontana`).
func _misura(giro: float) -> void:
	var passo := Dati.passo_h
	var via := Vector2(-Dati.meta, -Dati.meta)
	var id := Mappe.mappa_a(position.x, position.z)
	if id != "":
		var g: Dictionary = Mappe.definizioni()[id].griglia
		passo = float(g.passo)
		via = Vector2(float(g.x0), float(g.z0))
	_passo = passo
	_da = Vector2(floorf((position.x - giro - via.x) / passo) * passo + via.x, floorf((position.z - giro - via.y) / passo) * passo + via.y)
	_lato = ceili((giro * 2.0) / passo) + 2
	_quote.resize(_lato * _lato)
	for j in range(_lato):
		for i in range(_lato):
			_quote[j * _lato + i] = Dati.altezza(_da.x + i * passo, _da.y + j * passo) - position.y


## Quanto sta più in alto (o più in basso) del centro il terreno in un punto lì attorno.
func _su(x: float, z: float) -> float:
	var gx := clampf((position.x + x - _da.x) / _passo, 0.0, _lato - 1.001)
	var gz := clampf((position.z + z - _da.y) / _passo, 0.0, _lato - 1.001)
	var i := int(gx) + int(gz) * _lato
	var u := gx - int(gx)
	var v := gz - int(gz)
	var b := _quote[i + 1]                       # il terreno disegnato è fatto di triangoli, tagliati da qui…
	var c := _quote[i + _lato]                   # …a qui
	if u + v <= 1.0:
		return _quote[i] + (b - _quote[i]) * u + (c - _quote[i]) * v
	var d := _quote[i + _lato + 1]
	return d + (c - d) * (1.0 - u) + (b - d) * (1.0 - v)


## La pelle (x e z in frazioni di raggio, l'altezza in metri). In piano un disco, che si riusa. Sul pendio gli stessi triangoli del terreno un dito più su, e il tondo lo fa lo shader: un disco a giri
## suoi, dove il terreno fa una piega, ci finiva sotto a chiazze.
func _stendi(piano: bool) -> ArrayMesh:
	if not piano:
		return _combacia()
	var k := "%d|%.1f" % [tipo, raggio if tipo == RIPARO else (4.0 if raggio < 6.0 else 9.0)]
	if _pelli.has(k):
		return _pelli[k]
	var giri: Array[float] = [0.0, 0.14, 0.28, 0.42, 0.55, 0.67, 0.78, 0.88, 0.95, 1.0, 1.0 + 0.45 / raggio]
	if tipo == RIPARO:
		giri = [0.0, 0.3, 0.6, 0.85, 1.0]
		for m: float in [0.6, 1.4, 2.6, 4.2, 6.4, 9.0, 12.0, 15.0, FUORI]:
			giri.append(1.0 + m / raggio)
	var spicchi := 40 if raggio < 5.0 else 56
	var st := PackedVector3Array()
	var ind := PackedInt32Array()
	for g in range(giri.size()):
		for s in range(spicchi):
			var a := TAU * (s + 0.5 * (g % 2)) / spicchi
			var x := cos(a) * giri[g]
			var z := sin(a) * giri[g]
			st.append(Vector3(x, 0.03, z))
	for g in range(giri.size() - 1):
		for s in range(spicchi):
			var s1 := (s + 1) % spicchi
			var a := g * spicchi + s
			var b := g * spicchi + s1
			var c := (g + 1) * spicchi + s
			var d := (g + 1) * spicchi + s1
			if g % 2 == 0:
				ind.append_array(PackedInt32Array([a, b, c, b, d, c]))
			else:
				ind.append_array(PackedInt32Array([a, d, c, a, b, d]))
	_pelli[k] = _mesh(st, ind)
	return _pelli[k]


func _combacia() -> ArrayMesh:
	var giro := raggio + (FUORI if tipo == RIPARO else 0.5) + _passo * 0.75
	var st := PackedVector3Array()
	var ind := PackedInt32Array()
	var x0 := _da.x - position.x
	var z0 := _da.y - position.z
	for j in range(_lato):
		for i in range(_lato):
			st.append(Vector3((x0 + i * _passo) / raggio, _quote[j * _lato + i] + 0.03, (z0 + j * _passo) / raggio))
	for j in range(_lato - 1):
		for i in range(_lato - 1):
			if Vector2(x0 + (i + 0.5) * _passo, z0 + (j + 0.5) * _passo).length_squared() < giro * giro:
				var a := j * _lato + i
				ind.append_array(PackedInt32Array([a, a + 1, a + _lato, a + 1, a + _lato + 1, a + _lato]))
	return _mesh(st, ind)


static func _mesh(st: PackedVector3Array, ind: PackedInt32Array) -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = st
	arr[Mesh.ARRAY_INDEX] = ind
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


## Le pietre: denti lungo l'orlo (z = verso fuori) e sassi dentro. In `custom`: seme, dente o sasso, misura, quando si muove.
func _spunta(piano: bool) -> MultiMesh:
	var k := "%d|%.1f|%s|%d" % [tipo, raggio, trappola, randi() % 3]
	if piano and _giri.has(k):
		return _giri[k]
	if _sasso == null:
		_sasso = SegnoTerra._scheggia(41, 13, 7)
	var rng := RandomNumberGenerator.new()
	rng.seed = randi()
	var ogni := (1.15 if trappola else 0.60 + raggio * 0.035) * (0.8 if tipo == RIPARO else 1.0) * (0.9 if tipo == POZZA else 1.0)
	var denti := maxi(6, int(TAU * raggio / ogni))
	var sassi := 0 if trappola or tipo != PERICOLO else mini(int(raggio * raggio * 0.8), 36)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _sasso
	mm.instance_count = denti + sassi
	var grande := 0.85 + raggio * 0.035
	var alto := 0.0
	for i in range(denti + sassi):
		var dente := i < denti
		var a := TAU * (i + rng.randf_range(-0.36, 0.36)) / denti if dente else rng.randf() * TAU
		var d := raggio + rng.randf_range(-0.10, 0.16) if dente else raggio * sqrt(rng.randf_range(0.02, 0.86))
		var misura := rng.randf_range(0.17, 0.33) * grande if dente else rng.randf_range(0.07, 0.19)
		if dente and i % 5 == 0:
			misura *= 1.5                          # ogni tanto uno più grosso
		if dente and tipo == POZZA:
			misura *= 0.62
		if trappola:
			misura *= 0.85
		var x := cos(a) * d
		var z := sin(a) * d
		var y := 0.0 if piano else _su(x, z)
		alto = maxf(alto, absf(y))
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, atan2(x, z)), Vector3(x, y, z)))
		mm.set_instance_custom_data(i, Color(rng.randf(), 1.0 if dente else 0.0, misura, rng.randf()))
	mm.custom_aabb = AABB(Vector3(-raggio - 2.5, -alto - 1.0, -raggio - 2.5), Vector3(raggio * 2.0 + 5.0, alto * 2.0 + 4.0, raggio * 2.0 + 5.0))
	if piano:
		_giri[k] = mm
	return mm


## La pietra è quella del posto.
static func _pietra_di(p: Vector3) -> ShaderMaterial:
	var c := Color(0.46, 0.41, 0.36)
	match Mappe.mappa_a(p.x, p.z):
		"selva":
			c = Color(0.38, 0.43, 0.34)
		"distesa":
			c = Color(0.60, 0.35, 0.23)
		"vestigia":
			c = Color(0.44, 0.46, 0.52)
		"lago":
			c = Color(0.54, 0.58, 0.64)
		"arena":
			c = Color(0.47, 0.44, 0.45)
		_:
			if p.x > float(Dati.costanti.get("DUNGEON_X", 1e9)):
				c = Color(0.36, 0.36, 0.40)
	var k := c.to_html(false)
	if not _mat_sassi.has(k):
		var m := ShaderMaterial.new()
		m.shader = load("res://shader/avviso_sassi.gdshader")
		m.set_shader_parameter("pietra", c)
		_mat_sassi[k] = m
	return _mat_sassi[k]
